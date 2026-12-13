use std::collections::HashMap;
use std::ffi::{c_char, CStr};
use std::fmt::Write as _;
use std::fs::{self, File};
use std::io::{BufRead, Read, Write};
use std::os::unix::ffi::OsStrExt;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering::Relaxed};
use std::time::{Duration, Instant};

static IV: AtomicU64 = AtomicU64::new(5000);
static KICK: AtomicBool = AtomicBool::new(false);

macro_rules! w { ($($a:tt)*) => {{ let _ = write!($($a)*); }}; }

fn esc(o: &mut String, s: &str) {
    for c in s.chars() {
        match c {
            '"' => o.push_str("\\\""),
            '\\' => o.push_str("\\\\"),
            c if c < ' ' => w!(o, "\\u{:04x}", c as u32),
            c => o.push(c),
        }
    }
}

fn user(uid: u32) -> String {
    let (mut buf, mut pw, mut r) = (
        [0 as c_char; 4096],
        unsafe { std::mem::zeroed::<libc::passwd>() },
        std::ptr::null_mut(),
    );
    let mut o = String::new();
    if unsafe { libc::getpwuid_r(uid, &mut pw, buf.as_mut_ptr(), buf.len(), &mut r) } == 0
        && !r.is_null()
    {
        let n = unsafe { CStr::from_ptr(pw.pw_name) }.to_string_lossy();
        esc(&mut o, &n);
    } else {
        w!(o, "{uid}");
    }
    o
}

fn cmdline(pid: i32) -> String {
    let mut v = vec![];
    let _ =
        File::open(format!("/proc/{pid}/cmdline")).and_then(|f| f.take(4096).read_to_end(&mut v));
    let mut o = String::new();
    for a in v.split(|&c| c == 0).filter(|a| !a.is_empty()) {
        if !o.is_empty() {
            o.push(' ')
        }
        esc(&mut o, &String::from_utf8_lossy(a));
    }
    o
}

struct Info {
    start: u64,
    gen: u64,
    uid: u32,
    comm: String,
    cmd: String,
    prev: (u64, u64),
}

impl Info {
    fn new(pid: i32, start: u64, cpu: (u64, u64), comm: &str) -> Self {
        let uid = fs::read_to_string(format!("/proc/{pid}/status"))
            .ok()
            .and_then(|s| {
                s.lines().find_map(|l| {
                    l.strip_prefix("Uid:")?
                        .split_whitespace()
                        .next()?
                        .parse()
                        .ok()
                })
            })
            .unwrap_or(0);
        Info {
            start,
            gen: 0,
            uid,
            comm: comm.into(),
            cmd: cmdline(pid),
            prev: cpu,
        }
    }
}

struct Scanner {
    map: HashMap<i32, Info>,
    users: HashMap<u32, String>,
    gen: u64,
    t: Instant,
    path: String,
    hz: f64,
    page: u64,
    ncpu: f64,
}

impl Scanner {
    fn new() -> Self {
        Scanner {
            map: HashMap::new(),
            users: HashMap::new(),
            gen: 0,
            t: Instant::now(),
            path: String::new(),
            hz: unsafe { libc::sysconf(libc::_SC_CLK_TCK) } as f64,
            page: unsafe { libc::sysconf(libc::_SC_PAGESIZE) } as u64,
            ncpu: std::thread::available_parallelism().map_or(1, |n| n.get()) as f64,
        }
    }

    fn scan(&mut self, o: &mut String) {
        let ticks = (self.t.elapsed().as_secs_f64() * self.hz).max(0.001);
        self.t = Instant::now();
        self.gen += 1;
        o.push('[');
        let mut first = true;
        for e in fs::read_dir("/proc").into_iter().flatten().flatten() {
            let Some(pid) = std::str::from_utf8(e.file_name().as_bytes())
                .ok()
                .and_then(|s| s.parse::<i32>().ok())
                .filter(|&p| p > 0)
            else {
                continue;
            };
            self.path.clear();
            w!(self.path, "/proc/{pid}/stat");
            let mut b = [0u8; 1024];
            let Ok(n) = File::open(&self.path).and_then(|mut f| f.read(&mut b)) else {
                continue;
            };
            let s = String::from_utf8_lossy(&b[..n]);
            let (Some(l), Some(r)) = (s.find('('), s.rfind(')')) else {
                continue;
            };
            let (mut f, mut k) = ([""; 22], 0);
            for x in s[r + 1..].split_whitespace().take(22) {
                f[k] = x;
                k += 1
            }
            if k < 22 {
                continue;
            }
            let (ut, st, start) = (
                f[11].parse().unwrap_or(0),
                f[12].parse().unwrap_or(0),
                f[19].parse().unwrap_or(0),
            );
            let comm = &s[l + 1..r];
            let i = self
                .map
                .entry(pid)
                .and_modify(|i| {
                    if i.start != start {
                        *i = Info::new(pid, start, (ut, st), comm)
                    } else if i.comm != comm {
                        i.comm = comm.into();
                        i.cmd = cmdline(pid)
                    }
                })
                .or_insert_with(|| Info::new(pid, start, (ut, st), comm));
            let (du, ds) = (ut - i.prev.0.min(ut), st - i.prev.1.min(st));
            i.prev = (ut, st);
            i.gen = self.gen;
            let pct = (du + ds) as f64 / ticks * 100.0 / self.ncpu;
            let uid = i.uid;
            let u = self.users.entry(uid).or_insert_with(|| user(uid));
            if !first {
                o.push(',')
            }
            first = false;
            w!(
                o,
                r#"{{"pid":{pid},"ppid":{},"name":""#,
                f[1].parse::<i64>().unwrap_or(0)
            );
            esc(o, comm);
            o.push_str(r#"","command":""#);
            if i.cmd.is_empty() {
                esc(o, comm)
            } else {
                o.push_str(&i.cmd)
            }
            w!(
                o,
                r#"","state":"{}","cpuUsage":{pct:.1},"memoryUsage":{},"threads":{},"user":"{u}"}}"#,
                f[0],
                f[21].parse::<i64>().unwrap_or(0).max(0) as u64 * self.page,
                f[17].parse::<i64>().unwrap_or(0)
            );
        }
        o.push_str("]\n");
        let g = self.gen;
        self.map.retain(|_, i| i.gen == g);
    }
}

fn main() {
    for a in std::env::args().collect::<Vec<_>>().windows(2) {
        if a[0] == "--interval" {
            if let Ok(v) = a[1].parse::<u64>() {
                if v > 0 {
                    IV.store(v, Relaxed)
                }
            }
        }
    }
    let main = std::thread::current();
    std::thread::spawn(move || {
        for l in std::io::stdin().lock().lines().map_while(Result::ok) {
            let mut p = l.split_whitespace();
            match (p.next(), p.next(), p.next()) {
                (Some("interval"), Some(v), _) => {
                    if let Ok(v) = v.parse::<u64>() {
                        if v > 0 {
                            IV.store(v, Relaxed)
                        }
                    }
                }
                (Some("refresh"), _, _) => KICK.store(true, Relaxed),
                (Some("kill"), Some(pid), sig) => {
                    if let Ok(pid) = pid.parse::<i32>() {
                        if pid > 0 {
                            let _ = unsafe {
                                libc::kill(
                                    pid,
                                    sig.and_then(|s| s.parse().ok()).unwrap_or(libc::SIGKILL),
                                )
                            };
                        }
                    }
                }
                _ => {}
            }
            main.unpark();
        }
    });
    let mut sc = Scanner::new();
    let (mut o, mut out) = (String::with_capacity(1 << 16), std::io::stdout().lock());
    loop {
        o.clear();
        sc.scan(&mut o);
        if out.write_all(o.as_bytes()).is_err() {
            return;
        }
        let t = Instant::now();
        while !KICK.swap(false, Relaxed) {
            let r = Duration::from_millis(IV.load(Relaxed)).saturating_sub(t.elapsed());
            if r.is_zero() {
                break;
            }
            std::thread::park_timeout(r);
        }
    }
}
