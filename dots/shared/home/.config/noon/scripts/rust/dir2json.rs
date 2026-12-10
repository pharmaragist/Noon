use std::{
    env,
    fs::{self, File},
    io::{self, BufWriter, Read, Write},
    path::{Path, PathBuf},
    sync::atomic::{AtomicUsize, Ordering::Relaxed},
    thread,
    time::{SystemTime, UNIX_EPOCH},
};

const IGNORED: &[&str] = &[".git", "node_modules", "target"];
const MAGIC: &[(&[u8], &str)] = &[
    (b"\x89PNG\r\n\x1a\n", "png"),
    (b"\xFF\xD8\xFF", "jpeg"),
    (b"GIF87a", "gif"),
    (b"GIF89a", "gif"),
    (b"%PDF-", "pdf"),
    (b"PK\x03\x04", "zip"),
    (b"PK\x05\x06", "zip"),
    (b"\x1F\x8B", "gzip"),
    (b"\x7FELF", "elf"),
    (b"MZ", "pe"),
    (b"\0asm", "wasm"),
    (b"SQLite format 3\0", "sqlite"),
];
const HELP: &str = "Usage: dir2json [FOLDER] [OPTIONS]\n\nOptions:\n  --dir <PATH>           Folder to scan (same as positional FOLDER)\n  --ext <SPEC>           Extensions: * for all, or [*.txt,*.md] / txt,md (default: *)\n  --exclude <SPEC>       Names or suffix globs to skip: e.g. [*.log,dist]\n  --metadata-only        Skip reading file contents (alias: --no-content)\n  --show-dirs            Include directory objects with nested \"children\" arrays\n  --recursion-level <N>  Max subdirectory depth (0 = root only)\n  --max-bytes <N>        Skip content above N bytes, 0 = unlimited (default: 16777216)\n  --all                  Include .git, node_modules, and target\n  --pretty               Pretty-print JSON\n  -h, --help             Show this help";

enum J {
    S(String),
    N(u64),
    B(bool),
    Null,
    A(Vec<J>),
    O(Vec<(&'static str, J)>),
}
enum Node {
    File(usize),
    Dir(PathBuf, bool, Vec<Node>),
}
struct Cfg {
    root: PathBuf,
    exts: Option<Vec<String>>,
    excl: Vec<(bool, String)>,
    max: u64,
    all: bool,
    meta_only: bool,
    show_dirs: bool,
    depth: Option<usize>,
    pretty: bool,
}

fn nl<W: Write>(o: &mut W, p: bool, d: usize) -> io::Result<()> {
    if p {
        o.write_all(b"\n")?;
        for _ in 0..d {
            o.write_all(b"  ")?;
        }
    }
    Ok(())
}

impl J {
    fn write<W: Write>(&self, o: &mut W, p: bool, d: usize) -> io::Result<()> {
        match self {
            J::S(s) => {
                o.write_all(b"\"")?;
                let (b, mut st) = (s.as_bytes(), 0);
                for (i, &c) in b.iter().enumerate() {
                    let e;
                    let r: &[u8] = match c {
                        b'"' => b"\\\"",
                        b'\\' => b"\\\\",
                        b'\n' => b"\\n",
                        b'\r' => b"\\r",
                        b'\t' => b"\\t",
                        0..=0x1f => {
                            e = format!("\\u{:04x}", c);
                            e.as_bytes()
                        }
                        _ => continue,
                    };
                    o.write_all(&b[st..i])?;
                    o.write_all(r)?;
                    st = i + 1;
                }
                o.write_all(&b[st..])?;
                o.write_all(b"\"")
            }
            J::N(n) => write!(o, "{n}"),
            J::B(v) => write!(o, "{v}"),
            J::Null => o.write_all(b"null"),
            J::A(v) => {
                o.write_all(b"[")?;
                for (i, x) in v.iter().enumerate() {
                    if i > 0 {
                        o.write_all(b",")?;
                    }
                    nl(o, p, d + 1)?;
                    x.write(o, p, d + 1)?;
                }
                if !v.is_empty() {
                    nl(o, p, d)?;
                }
                o.write_all(b"]")
            }
            J::O(v) => {
                o.write_all(b"{")?;
                for (i, (k, x)) in v.iter().enumerate() {
                    if i > 0 {
                        o.write_all(b",")?;
                    }
                    nl(o, p, d + 1)?;
                    J::S(k.to_string()).write(o, p, d + 1)?;
                    o.write_all(if p { b": " } else { b":" })?;
                    x.write(o, p, d + 1)?;
                }
                if !v.is_empty() {
                    nl(o, p, d)?;
                }
                o.write_all(b"}")
            }
        }
    }
}

fn s(x: &str) -> J {
    J::S(x.into())
}
fn nm(p: &Path) -> &str {
    p.file_name().and_then(|n| n.to_str()).unwrap_or("")
}
fn list(raw: &str) -> Vec<String> {
    raw.trim()
        .trim_matches(&['[', ']'][..])
        .split(',')
        .map(|x| x.trim().to_ascii_lowercase())
        .filter(|x| !x.is_empty())
        .collect()
}
fn need(
    v: Option<String>,
    a: &mut impl Iterator<Item = String>,
    k: &str,
) -> Result<String, String> {
    v.or_else(|| a.next())
        .ok_or(format!("Missing value for {k}"))
}
fn num<T: std::str::FromStr>(v: String, k: &str) -> Result<T, String> {
    v.parse().map_err(|_| format!("Invalid {k}: {v}"))
}

fn parse_args() -> Result<Cfg, String> {
    let mut a = env::args().skip(1);
    let mut c = Cfg {
        root: ".".into(),
        exts: None,
        excl: vec![],
        max: 16 << 20,
        all: false,
        meta_only: false,
        show_dirs: false,
        depth: None,
        pretty: false,
    };
    let mut root = false;
    while let Some(arg) = a.next() {
        let (k, v) = match arg.split_once('=') {
            Some((k, v)) if k.starts_with("--") => (k.to_string(), Some(v.to_string())),
            _ => (arg.clone(), None),
        };
        match k.as_str() {
            "-h" | "--help" => {
                eprintln!("{HELP}");
                std::process::exit(0)
            }
            "--dir" => {
                c.root = need(v, &mut a, &k)?.into();
                root = true;
            }
            "--pretty" => c.pretty = true,
            "--all" => c.all = true,
            "--metadata-only" | "--no-content" => c.meta_only = true,
            "--show-dirs" => c.show_dirs = true,
            "--ext" => {
                let l: Vec<String> = need(v, &mut a, &k)?
                    .trim()
                    .trim_matches(&['[', ']'][..])
                    .split(',')
                    .map(|x| {
                        x.trim()
                            .trim_start_matches('*')
                            .trim_start_matches('.')
                            .to_ascii_lowercase()
                    })
                    .filter(|x| !x.is_empty())
                    .collect();
                c.exts = if l.is_empty() { None } else { Some(l) };
            }
            "--exclude" => c.excl.extend(
                list(&need(v, &mut a, &k)?)
                    .into_iter()
                    .filter(|x| x != "*")
                    .map(|x| match x.strip_prefix('*') {
                        Some(sf) => (true, sf.to_string()),
                        None => (false, x),
                    }),
            ),
            "--recursion-level" => c.depth = Some(num(need(v, &mut a, &k)?, &k)?),
            "--max-bytes" => c.max = num(need(v, &mut a, &k)?, &k)?,
            f if f.starts_with('-') => return Err(format!("Unknown flag: {f}")),
            p => {
                if root {
                    return Err(format!("Unexpected extra argument: {p}"));
                }
                root = true;
                c.root = p.into();
            }
        }
    }
    Ok(c)
}

fn walk(dir: &Path, depth: usize, c: &Cfg, fp: &mut Vec<PathBuf>) -> Vec<Node> {
    let rd = match fs::read_dir(dir) {
        Ok(r) => r,
        Err(e) => {
            eprintln!("Warning: skipping unreadable dir '{}': {e}", dir.display());
            return vec![];
        }
    };
    let (mut dirs, mut files) = (vec![], vec![]);
    for e in rd.flatten() {
        let Ok(ft) = e.file_type() else { continue };
        let p = e.path();
        let low = nm(&p).to_ascii_lowercase();
        if c.excl
            .iter()
            .any(|(sf, x)| if *sf { low.ends_with(x) } else { &low == x })
        {
            continue;
        }
        if ft.is_dir() {
            if c.all || !IGNORED.contains(&nm(&p)) {
                dirs.push(p);
            }
        } else if ft.is_file()
            && c.exts.as_ref().map_or(true, |l| {
                p.extension()
                    .and_then(|x| x.to_str())
                    .is_some_and(|x| l.contains(&x.to_ascii_lowercase()))
            })
        {
            files.push(p);
        }
    }
    dirs.sort();
    files.sort();
    let rec = c.depth.map_or(true, |m| depth < m);
    let mut out = vec![];
    for d in dirs {
        let ch = if rec {
            walk(&d, depth + 1, c, fp)
        } else {
            vec![]
        };
        if c.show_dirs {
            out.push(Node::Dir(d, !rec, ch));
        } else {
            out.extend(ch);
        }
    }
    for f in files {
        out.push(Node::File(fp.len()));
        fp.push(f);
    }
    out
}

fn utf16(b: &[u8]) -> Option<(&'static str, String)> {
    let (e, le) = match b.get(..2)? {
        [0xFF, 0xFE] => ("utf16le", true),
        [0xFE, 0xFF] => ("utf16be", false),
        _ => return None,
    };
    let r = &b[2..];
    if r.len() % 2 != 0 {
        return None;
    }
    let u: Vec<u16> = r
        .chunks_exact(2)
        .map(|c| {
            if le {
                u16::from_le_bytes([c[0], c[1]])
            } else {
                u16::from_be_bytes([c[0], c[1]])
            }
        })
        .collect();
    String::from_utf16(&u).ok().map(|t| (e, t))
}

fn ts(t: io::Result<SystemTime>) -> J {
    t.ok()
        .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
        .map_or(J::Null, |d| J::N(d.as_secs()))
}

fn head(root: &Path, p: &Path) -> Vec<(&'static str, J)> {
    let rel = p.strip_prefix(root).unwrap_or(p);
    vec![
        ("name", s(nm(p))),
        (
            "dir",
            J::S(
                rel.parent()
                    .map_or(String::new(), |x| x.to_string_lossy().into()),
            ),
        ),
        ("path", J::S(rel.to_string_lossy().into())),
    ]
}

fn meta(m: &Option<fs::Metadata>, size: bool) -> J {
    let mut o = vec![];
    if size {
        o.push(("size_bytes", J::N(m.as_ref().map_or(0, |m| m.len()))));
    }
    o.push((
        "readonly",
        J::B(m.as_ref().is_some_and(|m| m.permissions().readonly())),
    ));
    o.push((
        "modified_unix",
        m.as_ref().map_or(J::Null, |m| ts(m.modified())),
    ));
    o.push((
        "created_unix",
        m.as_ref().map_or(J::Null, |m| ts(m.created())),
    ));
    J::O(o)
}

fn is_bin(b: &[u8]) -> bool {
    b.contains(&0) && !b.starts_with(&[0xFF, 0xFE]) && !b.starts_with(&[0xFE, 0xFF])
}

fn file_json(c: &Cfg, p: &Path) -> J {
    let m = fs::metadata(p).ok();
    let big = !c.meta_only && c.max > 0 && m.as_ref().map_or(0, |m| m.len()) > c.max;
    let mut buf = vec![];
    let ok = !c.meta_only
        && File::open(p)
            .and_then(|mut f| {
                (&mut f).take(8192).read_to_end(&mut buf)?;
                if !big && !is_bin(&buf) {
                    f.read_to_end(&mut buf)?;
                }
                Ok(())
            })
            .is_ok();
    let hd = &buf[..buf.len().min(16)];
    let ext = p.extension().and_then(|e| e.to_str()).unwrap_or("");
    let ty = if !ext.is_empty() || c.meta_only {
        ext
    } else {
        MAGIC
            .iter()
            .find(|(m, _)| hd.starts_with(m))
            .map(|x| x.1)
            .or_else(|| {
                (hd.starts_with(b"RIFF") && hd.get(8..12) == Some(&b"WEBP"[..])).then_some("webp")
            })
            .unwrap_or("")
    };
    let (enc, text) = if c.meta_only {
        ("metadata_only", None)
    } else if big {
        ("skipped_too_large", None)
    } else if !ok {
        ("unreadable", None)
    } else if is_bin(&buf) {
        ("binary", None)
    } else {
        match String::from_utf8(buf) {
            Ok(t) => ("utf8", Some(t)),
            Err(e) => utf16(e.as_bytes()).map_or(("binary", None), |(en, t)| (en, Some(t))),
        }
    };
    let mut o = head(&c.root, p);
    o.extend([
        ("type", s(ty)),
        ("encoding", s(enc)),
        (
            "lines",
            text.as_ref()
                .map_or(J::Null, |t| J::N(t.lines().count() as u64)),
        ),
        ("metadata", meta(&m, true)),
        ("content", text.map_or(J::Null, J::S)),
    ]);
    J::O(o)
}

fn to_j(ns: Vec<Node>, root: &Path, f: &mut [Option<J>]) -> J {
    J::A(
        ns.into_iter()
            .map(|n| match n {
                Node::File(i) => f[i].take().unwrap(),
                Node::Dir(p, t, ch) => {
                    let mut o = head(root, &p);
                    o.extend([
                        ("type", s("dir")),
                        ("truncated", J::B(t)),
                        ("metadata", meta(&fs::metadata(&p).ok(), false)),
                        ("children", to_j(ch, root, f)),
                    ]);
                    J::O(o)
                }
            })
            .collect(),
    )
}

fn main() {
    let c = parse_args().unwrap_or_else(|m| {
        eprintln!("{m}");
        std::process::exit(2)
    });
    if !c.root.is_dir() {
        eprintln!("Error: '{}' is not a directory", c.root.display());
        std::process::exit(1);
    }
    let mut fp = vec![];
    let tree = walk(&c.root, 0, &c, &mut fp);
    let n = fp.len();
    let mut files: Vec<Option<J>> = (0..n).map(|_| None).collect();
    let next = AtomicUsize::new(0);
    thread::scope(|sc| {
        let hs: Vec<_> = (0..thread::available_parallelism()
            .map_or(4, |w| w.get())
            .min(n))
            .map(|_| {
                sc.spawn(|| {
                    let mut r = vec![];
                    loop {
                        let i = next.fetch_add(1, Relaxed);
                        if i >= n {
                            break r;
                        }
                        r.push((i, file_json(&c, &fp[i])));
                    }
                })
            })
            .collect();
        for h in hs {
            for (i, j) in h.join().unwrap() {
                files[i] = Some(j);
            }
        }
    });
    let mut o = BufWriter::with_capacity(1 << 16, io::stdout().lock());
    let _ = to_j(tree, &c.root, &mut files)
        .write(&mut o, c.pretty, 0)
        .and_then(|_| o.write_all(b"\n"));
}
