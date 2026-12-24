use anyhow::{bail, Context, Result};
use chrono::Local;
use clap::{Parser, ValueEnum};
use fd_lock::RwLock;
use serde_json::{json, Value};
use std::env;
use std::fs::{self, OpenOptions};
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::thread;
use std::time::Duration;
use url::Url;

#[derive(Parser)]
#[command(name = "wshot", about = "Universal Wayland screenshot helper")]
struct Cli {
    #[arg(short, long)]
    notify: bool,
    #[arg(short = 'o', long)]
    open_parent_dir: bool,
    #[arg(short, long, default_value_t = 3000)]
    expire_time: u64,
    #[arg(short, long)]
    cursor: bool,
    #[arg(short, long)]
    freeze: bool,
    #[arg(short, long)]
    wait: Option<f64>,
    #[arg(short, long)]
    scale: Option<f64>,
    #[arg(short = 't', long, value_enum, default_value_t = FileType::Png)]
    filetype: FileType,
    /// Explicit output name (e.g. DP-1, eDP-1)
    #[arg(long)]
    output_name: Option<String>,
    /// Explicit geometry "x,y wxh" (bypasses slurp)
    #[arg(short = 'g', long)]
    geom: Option<String>,
    /// Emit flushed newline-delimited JSON events on stdout
    #[arg(long)]
    json: bool,
    #[arg(value_enum)]
    action: Action,
    #[arg(value_enum, default_value_t = Target::Screen)]
    target: Target,
    /// Output file path, or "-" for raw image bytes on stdout
    file: Option<String>,
}

#[derive(Copy, Clone, ValueEnum)]
enum Action {
    Copy,
    Save,
    Copysave,
    Edit,
    Select,
    Rects,
    Check,
}

#[derive(Copy, Clone, ValueEnum)]
enum Target {
    Screen,
    Output,
    Area,
}

#[derive(Copy, Clone, ValueEnum, PartialEq)]
enum FileType {
    Png,
    Jpeg,
    Ppm,
}

impl FileType {
    fn as_str(self) -> &'static str {
        match self {
            Self::Png => "png",
            Self::Jpeg => "jpeg",
            Self::Ppm => "ppm",
        }
    }
}

struct Rect {
    x: i64,
    y: i64,
    w: i64,
    h: i64,
    label: String,
}

impl Rect {
    fn new(x: i64, y: i64, w: i64, h: i64, label: &str) -> Option<Self> {
        (w > 0 && h > 0).then(|| Self {
            x,
            y,
            w,
            h,
            label: label.into(),
        })
    }

    fn from_geom(geom: &str, label: &str) -> Option<Self> {
        let (pos, size) = geom.trim().split_once(' ')?;
        let (x, y) = pos.split_once(',')?;
        let (w, h) = size.split_once('x')?;
        Self::new(
            x.parse().ok()?,
            y.parse().ok()?,
            w.parse().ok()?,
            h.parse().ok()?,
            label,
        )
    }

    fn geom(&self) -> String {
        format!("{},{} {}x{}", self.x, self.y, self.w, self.h)
    }

    fn to_json(&self) -> Value {
        json!({ "geom": self.geom(), "x": self.x, "y": self.y, "w": self.w, "h": self.h, "label": self.label })
    }
}

struct CaptureSpec {
    rect: Option<Rect>,
    output: Option<String>,
    label: String,
}

struct Freeze(Child);

impl Freeze {
    fn start(include_cursor: bool) -> Result<Self> {
        let mut cmd = Command::new("wayfreeze");
        if !include_cursor {
            cmd.arg("--hide-cursor");
        }
        let child = cmd
            .spawn()
            .context("'-f/--freeze' requires `wayfreeze` in PATH")?;
        thread::sleep(Duration::from_millis(200));
        Ok(Self(child))
    }
}

impl Drop for Freeze {
    fn drop(&mut self) {
        let _ = self.0.kill();
        let _ = self.0.wait();
    }
}

fn write_stdout(bytes: &[u8]) -> std::io::Result<()> {
    let mut out = std::io::stdout().lock();
    out.write_all(bytes)?;
    out.flush()
}

fn emit_line(line: impl std::fmt::Display) {
    let _ = write_stdout(format!("{line}\n").as_bytes());
}

fn run_json(cmd: &str, args: &[&str]) -> Option<Value> {
    let out = Command::new(cmd).args(args).output().ok()?;
    out.status
        .success()
        .then(|| serde_json::from_slice(&out.stdout).ok())?
}

fn extract_rect(v: &Value, label: &str) -> Option<Rect> {
    let rect = |x: &Value, y: &Value, w: &Value, h: &Value| {
        Rect::new(x.as_i64()?, y.as_i64()?, w.as_i64()?, h.as_i64()?, label)
    };
    rect(&v["at"][0], &v["at"][1], &v["size"][0], &v["size"][1]).or_else(|| {
        [v, &v["rect"], &v["geometry"]].into_iter().find_map(|o| {
            let pick = |long: &str, short: &str| {
                if o[long].is_i64() {
                    &o[long]
                } else {
                    &o[short]
                }
            };
            rect(&o["x"], &o["y"], pick("width", "w"), pick("height", "h"))
        })
    })
}

fn list_rects(v: &Value, key: &str, keep: fn(&Value) -> bool) -> Vec<Rect> {
    v.as_array()
        .into_iter()
        .flatten()
        .filter(|w| keep(w))
        .filter_map(|w| {
            extract_rect(
                w,
                w[key]
                    .as_str()
                    .or_else(|| w["title"].as_str())
                    .unwrap_or(""),
            )
        })
        .collect()
}

fn collect_sway_rects(node: &Value, out: &mut Vec<Rect>) {
    if node["type"] == "con" && node["visible"] == true && node["pid"].is_number() {
        let label = node["app_id"]
            .as_str()
            .or_else(|| node["window_properties"]["class"].as_str());
        out.extend(extract_rect(node, label.unwrap_or("")));
    }
    for key in ["nodes", "floating_nodes"] {
        for child in node[key].as_array().into_iter().flatten() {
            collect_sway_rects(child, out);
        }
    }
}

fn collect_window_rects() -> Vec<Rect> {
    let has = |var: &str| env::var_os(var).is_some();
    if has("HYPRLAND_INSTANCE_SIGNATURE") {
        run_json("hyprctl", &["clients", "-j"])
            .map(|v| list_rects(&v, "class", |w| w["mapped"] == true))
            .unwrap_or_default()
    } else if has("SWAYSOCK") {
        let mut out = Vec::new();
        if let Some(tree) = run_json("swaymsg", &["-t", "get_tree"]) {
            collect_sway_rects(&tree, &mut out);
        }
        out
    } else if has("UMBRIEL_SOCKET") {
        run_json("umbriel", &["windows", "--json"])
            .filter(|v| !v["err"].is_string())
            .map(|v| {
                list_rects(v.get("ok").unwrap_or(&v), "app_id", |w| {
                    w["visible"].as_bool().unwrap_or(true)
                })
            })
            .unwrap_or_default()
    } else if has("MANGO_INSTANCE_SIGNATURE") {
        run_json("mmsg", &["get", "all-clients"])
            .map(|v| list_rects(&v, "app_id", |_| true))
            .unwrap_or_default()
    } else {
        Vec::new()
    }
}

fn default_path(ext: &str, tmp: bool) -> PathBuf {
    let dir = if tmp {
        env::temp_dir()
    } else {
        env::var("DEFAULT_TARGET_DIR")
            .map(PathBuf::from)
            .unwrap_or_else(|_| dirs::picture_dir().unwrap_or_else(env::temp_dir))
    };
    dir.join(format!("{}.{ext}", Local::now().format("%Y%m%d_%H%M%S")))
}

fn run_check() {
    for tool in [
        "grim",
        "slurp",
        "wl-copy",
        "wayfreeze",
        "notify-send",
        "gdbus",
    ] {
        let found = Command::new("which")
            .arg(tool)
            .output()
            .is_ok_and(|o| o.status.success());
        println!("  {tool}: {}", if found { "OK" } else { "NOT FOUND" });
    }
}

fn select_area() -> Result<Option<Rect>> {
    let rects = collect_window_rects();
    let mut cmd = Command::new("slurp");
    cmd.args(["-f", "%x,%y %wx%h|%l"])
        .stdin(Stdio::piped())
        .stdout(Stdio::piped());
    if !rects.is_empty() {
        cmd.arg("-o");
    }
    let mut child = cmd.spawn().context("Failed to spawn slurp")?;
    if let Some(mut stdin) = child.stdin.take() {
        let lines: Vec<String> = rects
            .iter()
            .map(|r| format!("{} {}", r.geom(), r.label))
            .collect();
        let _ = stdin.write_all(lines.join("\n").as_bytes());
    }
    let out = child.wait_with_output()?;
    if !out.status.success() {
        return Ok(None);
    }
    let raw = String::from_utf8_lossy(&out.stdout);
    let (geom, label) = raw.trim().split_once('|').unwrap_or((raw.trim(), ""));
    Ok(Rect::from_geom(
        geom,
        if label.is_empty() { "Area" } else { label },
    ))
}

fn resolve_spec(cli: &Cli, freeze: &mut Option<Freeze>) -> Result<Option<CaptureSpec>> {
    let spec = |rect, output, label: &str| {
        Ok(Some(CaptureSpec {
            rect,
            output,
            label: label.into(),
        }))
    };
    if let Some(g) = &cli.geom {
        let rect = Rect::from_geom(g, "Geometry")
            .with_context(|| format!("Invalid geometry '{g}', expected 'x,y wxh'"))?;
        return spec(Some(rect), cli.output_name.clone(), "Geometry");
    }
    match cli.target {
        Target::Screen => spec(None, None, "Screen"),
        Target::Output => {
            let name = cli
                .output_name
                .as_deref()
                .context("Target `output` requires --output-name <NAME>")?;
            spec(None, Some(name.into()), name)
        }
        Target::Area => {
            if cli.freeze {
                *freeze = Some(Freeze::start(cli.cursor)?);
            }
            let Some(rect) = select_area()? else {
                return Ok(None);
            };
            let label = rect.label.clone();
            spec(Some(rect), None, &label)
        }
    }
}

fn capture(cli: &Cli, spec: &CaptureSpec, frozen: bool) -> Result<Vec<u8>> {
    let mut cmd = Command::new("grim");
    if cli.cursor && !frozen {
        cmd.arg("-c");
    }
    if let Some(scale) = cli.scale {
        cmd.args(["-s", &scale.to_string()]);
    }
    cmd.args(["-t", cli.filetype.as_str()]);
    if let Some(output) = &spec.output {
        cmd.args(["-o", output]);
    }
    if let Some(rect) = &spec.rect {
        cmd.args(["-g", &rect.geom()]);
    }
    let out = cmd.arg("-").output().context("Failed to run grim")?;
    if !out.status.success() {
        bail!("grim failed: {}", String::from_utf8_lossy(&out.stderr));
    }
    Ok(out.stdout)
}

fn copy_to_clipboard(bytes: &[u8]) -> Result<()> {
    let mut child = Command::new("wl-copy")
        .args(["--type", "image/png"])
        .stdin(Stdio::piped())
        .spawn()
        .context("Failed to spawn wl-copy")?;
    child
        .stdin
        .take()
        .context("Missing wl-copy stdin")?
        .write_all(bytes)?;
    let status = child.wait()?;
    if !status.success() {
        bail!("wl-copy exited with {status}");
    }
    Ok(())
}

fn write_file(path: &Path, bytes: &[u8]) -> Result<()> {
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent)?;
    }
    fs::write(path, bytes).with_context(|| format!("Failed to write {}", path.display()))
}

fn notify(cli: &Cli, title: &str, body: &str, icon: Option<&Path>) {
    if !cli.notify {
        return;
    }
    let mut cmd = Command::new("notify-send");
    cmd.args(["-t", &cli.expire_time.to_string(), "-a", "wshot"]);
    if let Some(path) = icon {
        cmd.arg("-i").arg(path);
        if cli.open_parent_dir {
            cmd.args(["-A", "show=Show file"]);
        }
    }
    let Ok(out) = cmd.args([title, body]).output() else {
        return;
    };
    if let Some(path) = icon.filter(|_| cli.open_parent_dir && out.stdout.trim_ascii() == b"show") {
        show_in_file_manager(path);
    }
}

fn show_in_file_manager(path: &Path) {
    let Some(uri) = fs::canonicalize(path)
        .ok()
        .and_then(|p| Url::from_file_path(p).ok())
    else {
        return;
    };
    let _ = Command::new("gdbus")
        .args([
            "call",
            "--session",
            "--dest",
            "org.freedesktop.FileManager1",
        ])
        .args(["--object-path", "/org/freedesktop/FileManager1"])
        .args(["--method", "org.freedesktop.FileManager1.ShowItems"])
        .args([format!("['{uri}']").as_str(), ""])
        .status();
}

fn emit_done(cli: &Cli, len: usize, label: &str, path: Option<&Path>) {
    if cli.json {
        let action = cli.action.to_possible_value();
        let mut event = json!({ "event": "done", "action": action.as_ref().map(|a| a.get_name()), "bytes": len, "label": label });
        if let Some(path) = path {
            event["path"] = json!(path);
        }
        emit_line(event);
    } else if let Some(path) = path {
        emit_line(path.display());
    }
}

fn emit_rect(cli: &Cli, spec: &CaptureSpec) {
    if cli.json {
        let mut event = spec
            .rect
            .as_ref()
            .map_or_else(|| json!({ "geom": null }), Rect::to_json);
        event["event"] = json!("rect");
        event["label"] = json!(spec.label);
        event["output"] = json!(spec.output);
        emit_line(event);
    } else if let (Action::Select, Some(rect)) = (cli.action, &spec.rect) {
        emit_line(rect.geom());
    }
}

fn run() -> Result<()> {
    let cli = Cli::parse();
    match cli.action {
        Action::Check => {
            run_check();
            return Ok(());
        }
        Action::Rects => {
            emit_line(Value::Array(
                collect_window_rects().iter().map(Rect::to_json).collect(),
            ));
            return Ok(());
        }
        _ => {}
    }

    let dir = dirs::runtime_dir()
        .or_else(dirs::cache_dir)
        .unwrap_or_else(env::temp_dir);
    let mut lock = RwLock::new(
        OpenOptions::new()
            .create(true)
            .read(true)
            .write(true)
            .truncate(false)
            .open(dir.join("wshot.lock"))?,
    );
    let Ok(_guard) = lock.try_write() else {
        return Ok(());
    };

    if matches!(cli.action, Action::Copy | Action::Copysave) && cli.filetype != FileType::Png {
        bail!("Clipboard actions require --filetype png");
    }
    let to_stdout = cli.file.as_deref() == Some("-");
    if cli.json && to_stdout {
        bail!("Cannot combine --json with '-' binary stdout");
    }

    let mut freeze = None;
    let Some(spec) = resolve_spec(&cli, &mut freeze)? else {
        if cli.json {
            emit_line(json!({ "event": "cancelled" }));
        }
        return Ok(());
    };

    emit_rect(&cli, &spec);
    if matches!(cli.action, Action::Select) {
        return Ok(());
    }
    if let Some(secs) = cli.wait {
        thread::sleep(Duration::from_secs_f64(secs));
    }
    let bytes = capture(&cli, &spec, freeze.is_some())?;
    drop(freeze);

    if matches!(cli.action, Action::Copy | Action::Copysave) {
        copy_to_clipboard(&bytes)?;
    }
    let path = |tmp| {
        cli.file
            .as_ref()
            .map(PathBuf::from)
            .unwrap_or_else(|| default_path(cli.filetype.as_str(), tmp))
    };
    match cli.action {
        Action::Copy => {
            emit_done(&cli, bytes.len(), &spec.label, None);
            notify(&cli, "Screenshot copied", &spec.label, None);
        }
        Action::Save | Action::Copysave if to_stdout => {
            write_stdout(&bytes)?;
            if matches!(cli.action, Action::Copysave) {
                notify(&cli, "Screenshot copied", "Piped to stdout", None);
            }
        }
        Action::Save | Action::Copysave => {
            let path = path(false);
            write_file(&path, &bytes)?;
            emit_done(&cli, bytes.len(), &spec.label, Some(&path));
            let body = match cli.action {
                Action::Copysave => "Copied and saved".into(),
                _ => path.to_string_lossy(),
            };
            notify(&cli, "Screenshot saved", &body, Some(&path));
        }
        Action::Edit => {
            let path = path(true);
            write_file(&path, &bytes)?;
            emit_done(&cli, bytes.len(), &spec.label, Some(&path));
            let editor = env::var("GRIMBLAST_EDITOR")
                .or_else(|_| env::var("VISUAL"))
                .unwrap_or_else(|_| "gimp".into());
            Command::new(&editor)
                .arg(&path)
                .status()
                .with_context(|| format!("Failed to launch {editor}"))?;
        }
        Action::Select | Action::Rects | Action::Check => unreachable!(),
    }
    Ok(())
}

fn main() {
    if let Err(err) = run() {
        eprintln!("wshot: {err:#}");
        std::process::exit(1);
    }
}
