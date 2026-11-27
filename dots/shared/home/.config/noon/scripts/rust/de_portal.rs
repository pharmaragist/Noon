use clap::{Parser, Subcommand};
use ini::Ini;
use serde_json::{json, Map, Value};
use std::collections::{BTreeMap, BTreeSet};
use std::path::PathBuf;
use std::process::Stdio;
use std::time::Duration;
use tokio::process::Command;
use tokio::task::JoinSet;

const UI: &str = "org.gnome.desktop.interface";
const SOUND: &str = "org.gnome.desktop.sound";
const TIMEOUT: Duration = Duration::from_secs(2);
type Rows = Vec<(&'static str, Value)>;

#[derive(Parser)]
#[command(name = "de-portal", about = "Apply or inspect GTK and Qt desktop settings")]
struct Cli {
    #[arg(short = 'j', long, global = true)] json: bool,
    #[arg(short = 'v', long, global = true)] verbose: bool,
    #[arg(long, global = true)] dry_run: bool,
    #[command(subcommand)] cmd: Cmd,
}

#[derive(Subcommand)]
enum Cmd {
    Get { #[arg(value_enum)] kind: Option<Kind> },
    List { #[arg(value_enum)] kind: Option<Kind> },
    Font { family: String, size: u16 },
    Icons { theme: String },
    Theme { name: String, #[arg(default_value = "dark")] mode: String },
    Cursor { theme: String, #[arg(default_value_t = 24)] size: u16 },
    Sound { theme: String },
}

#[derive(Clone, Copy, clap::ValueEnum)]
enum Kind {
    #[value(alias = "fonts")] Font,
    #[value(alias = "icon")] Icons,
    #[value(alias = "themes")] Theme,
    #[value(alias = "cursors")] Cursor,
    #[value(alias = "sounds", alias = "soundpacks")] Sound,
}

struct Patch { value: String, gs: Option<(&'static str, &'static str)>, ini: Option<&'static str>, qt: Option<(&'static str, &'static str)> }

fn patch(value: impl Into<String>, gs: Option<(&'static str, &'static str)>, ini: Option<&'static str>, qt: Option<(&'static str, &'static str)>) -> Patch {
    Patch { value: value.into(), gs, ini, qt }
}

fn patches(cmd: Cmd) -> Vec<Patch> {
    match cmd {
        Cmd::Font { family, size } => vec![
            patch(format!("{family} {size}"), Some((UI, "font-name")), Some("gtk-font-name"), Some(("General", "font"))),
            patch(format!("{family},{size},-1,5,50,0,0,0,0,0"), None, None, Some(("General", "fixed"))),
        ],
        Cmd::Icons { theme } => vec![patch(theme, Some((UI, "icon-theme")), Some("gtk-icon-theme-name"), Some(("Icons", "Theme")))],
        Cmd::Theme { name, mode } => vec![
            patch(name, Some((UI, "gtk-theme")), Some("gtk-theme-name"), Some(("General", "ColorScheme"))),
            patch(format!("prefer-{mode}"), Some((UI, "color-scheme")), None, None),
        ],
        Cmd::Cursor { theme, size } => vec![
            patch(theme, Some((UI, "cursor-theme")), Some("gtk-cursor-theme-name"), Some(("General", "cursorTheme"))),
            patch(size.to_string(), Some((UI, "cursor-size")), Some("gtk-cursor-theme-size"), None),
        ],
        Cmd::Sound { theme } => vec![patch(theme, Some((SOUND, "theme-name")), Some("gtk-sound-theme-name"), Some(("General", "SoundTheme")))],
        Cmd::Get { .. } | Cmd::List { .. } => vec![],
    }
}

async fn capture(program: &str, args: &[&str]) -> Option<String> {
    let child = Command::new(program).args(args).stdout(Stdio::piped()).stderr(Stdio::null()).kill_on_drop(true).spawn().ok()?;
    let out = tokio::time::timeout(TIMEOUT, child.wait_with_output()).await.ok()?.ok()?;
    out.status.success().then(|| String::from_utf8_lossy(&out.stdout).trim().to_string()).filter(|text| !text.is_empty())
}

async fn run(program: &str, args: &[&str]) -> bool {
    let Ok(mut child) = Command::new(program).args(args).stdout(Stdio::null()).stderr(Stdio::null()).kill_on_drop(true).spawn() else { return false };
    tokio::time::timeout(TIMEOUT, child.wait()).await.map(|r| r.map(|s| s.success()).unwrap_or(false)).unwrap_or(false)
}

async fn gs_get(schema: &str, key: &str) -> Option<String> {
    capture("gsettings", &["get", schema, key]).await.map(|value| value.trim_matches(['\'', '"']).to_string())
}

fn ini_value(path: PathBuf, section: &str, key: &str) -> Option<String> {
    let ini = Ini::load_from_file(path).ok()?;
    ini.section(Some(section))?.get(key).map(str::to_string)
}

fn gtk_get(key: &str) -> Option<String> {
    let config = dirs::config_dir()?;
    ["3.0", "4.0"].iter().find_map(|v| ini_value(config.join(format!("gtk-{v}/settings.ini")), "Settings", key))
}

fn qt_get(group: &str, key: &str) -> Option<String> {
    ini_value(dirs::config_dir()?.join("kdeglobals"), group, key)
}

fn icon_dirs() -> Vec<PathBuf> {
    let home = dirs::home_dir().unwrap_or_default();
    vec![PathBuf::from("/usr/share/icons"), home.join(".local/share/icons"), home.join(".icons")]
}

fn sound_dirs() -> Vec<PathBuf> {
    let home = dirs::home_dir().unwrap_or_default();
    vec![PathBuf::from("/usr/share/sounds"), home.join(".local/share/sounds")]
}

fn theme_dirs() -> Vec<PathBuf> {
    let home = dirs::home_dir().unwrap_or_default();
    let config = dirs::config_dir().unwrap_or_default();
    vec![PathBuf::from("/usr/share/themes"), config.join("themes"), home.join(".themes"), home.join(".local/share/themes")]
}

fn scheme_dirs() -> Vec<PathBuf> {
    let config = dirs::config_dir().unwrap_or_default();
    vec![PathBuf::from("/usr/share/color-schemes"), config.join("color-schemes")]
}

fn find_dir(bases: &[PathBuf], id: &str, marker: &str) -> Option<PathBuf> {
    bases.iter().map(|base| base.join(id)).find(|path| path.join(marker).exists())
}

fn find_theme(id: &str) -> Option<PathBuf> {
    theme_dirs().iter().map(|base| base.join(id))
        .find(|path| path.join("index.theme").exists() || path.join("gtk-3.0").exists() || path.join("gtk-4.0").exists())
        .or_else(|| scheme_dirs().iter().map(|base| base.join(format!("{id}.colors"))).find(|path| path.is_file()))
}

fn ini_meta(file: PathBuf, section: &str) -> Value {
    let Ok(ini) = Ini::load_from_file(file) else { return Value::Null };
    let Some(section) = ini.section(Some(section)) else { return Value::Null };
    let map: Map<String, Value> = ["Name", "Comment", "Inherits"]
        .iter()
        .filter_map(|key| section.get(*key).map(|value| (key.to_lowercase(), json!(value))))
        .collect();
    Value::Object(map)
}

fn apply_meta(value: &mut Value, meta: &Value) {
    let Value::Object(map) = meta else { return };
    if let Some(name) = map.get("name") {
        value["name"] = name.clone();
    }
    for key in ["comment", "inherits"] {
        if let Some(entry) = map.get(key) {
            value[key] = entry.clone();
        }
    }
}

fn preview(dir: &PathBuf, bases: &[PathBuf]) -> Value {
    fn find(dir: &PathBuf, icon: &str, bases: &[PathBuf], seen: &mut BTreeSet<String>) -> Option<PathBuf> {
        let id = dir.file_name()?.to_string_lossy().into_owned();
        if !seen.insert(id.clone()) {
            return None;
        }
        let ini = Ini::load_from_file(dir.join("index.theme")).ok()?;
        let section = ini.section(Some("Icon Theme"))?;
        let mut scalable = Vec::new();
        let mut other = Vec::new();
        for entry in section.get("Directories").unwrap_or_default().split(',').map(str::trim).filter(|entry| !entry.is_empty()) {
            if ini.section(Some(entry)).and_then(|section| section.get("Type")) == Some("Scalable") {
                scalable.push(entry);
            } else {
                other.push(entry);
            }
        }
        for entry in scalable.into_iter().chain(other) {
            for ext in ["svg", "png", "xpm"] {
                let file = dir.join(entry).join(format!("{icon}.{ext}"));
                if file.is_file() {
                    return Some(file);
                }
            }
        }
        for parent in section.get("Inherits").unwrap_or_default().split(',').map(str::trim).filter(|parent| !parent.is_empty()) {
            for base in bases {
                let path = base.join(parent);
                if path.join("index.theme").is_file() {
                    if let Some(file) = find(&path, icon, bases, seen) {
                        return Some(file);
                    }
                }
            }
        }
        if id != "hicolor" {
            for base in bases {
                let path = base.join("hicolor");
                if path.join("index.theme").is_file() {
                    return find(&path, icon, bases, seen);
                }
            }
        }
        None
    }
    find(dir, "folder", bases, &mut BTreeSet::new())
        .map(|path| json!(path.to_string_lossy()))
        .unwrap_or(Value::Null)
}

fn detail(id: &str, path: Option<PathBuf>, section: &str, current: bool, with_preview: bool) -> Value {
    let meta = path.as_ref().map(|path| ini_meta(path.join("index.theme"), section)).unwrap_or(Value::Null);
    let name = meta.get("name").and_then(Value::as_str).unwrap_or(id).to_string();
    let mut value = json!({ "id": id, "name": name, "path": path.as_ref().map(|path| path.to_string_lossy()), "current": current });
    apply_meta(&mut value, &meta);
    if with_preview {
        let bases = icon_dirs();
        value["preview"] = path.as_ref().map(|path| preview(path, &bases)).unwrap_or(Value::Null);
    }
    value
}

fn theme_detail(id: &str, path: Option<PathBuf>, current: bool) -> Value {
    let meta = path.as_ref().map(|path| {
        let file = if path.is_dir() { path.join("index.theme") } else { path.clone() };
        ini_meta(file, "X-GNOME-Metatheme")
    }).unwrap_or(Value::Null);
    let name = meta.get("name").and_then(Value::as_str).unwrap_or(id).to_string();
    let mut value = json!({ "id": id, "name": name, "path": path.as_ref().map(|path| path.to_string_lossy()), "current": current });
    apply_meta(&mut value, &meta);
    value
}

async fn font_infos() -> BTreeMap<String, Value> {
    capture("fc-list", &["-f", "%{family[0]}\t%{style[0]}\t%{file}\n"]).await.unwrap_or_default()
        .lines()
        .filter_map(|line| {
            let mut parts = line.splitn(3, '\t');
            let name = parts.next()?.trim();
            let style = parts.next().unwrap_or_default().trim();
            let path = parts.next().unwrap_or_default().trim();
            if name.is_empty() || path.is_empty() {
                return None;
            }
            Some((name.to_string(), json!({ "id": name, "name": name, "path": path, "style": style, "current": false })))
        })
        .collect()
}

fn font_family(value: &str) -> &str {
    value.rsplit_once(' ')
        .filter(|(_, last)| last.parse::<f64>().is_ok())
        .map(|(family, _)| family)
        .unwrap_or(value)
}

fn font_detail(id: &str, current: bool, infos: &BTreeMap<String, Value>) -> Value {
    let family = font_family(id);
    let mut value = infos.get(family).cloned().unwrap_or_else(|| json!({ "id": family, "name": family, "style": "", "path": Value::Null }));
    value["id"] = json!(id);
    value["current"] = json!(current);
    value
}

async fn current(key: &str, verbose: bool) -> Value {
    let value: Option<String> = match key {
        "font" => gs_get(UI, "font-name").await.or_else(|| gtk_get("gtk-font-name")).or_else(|| qt_get("General", "font")),
        "icons" => gs_get(UI, "icon-theme").await.or_else(|| gtk_get("gtk-icon-theme-name")).or_else(|| qt_get("Icons", "Theme")),
        "theme" => gs_get(UI, "gtk-theme").await.or_else(|| gtk_get("gtk-theme-name")).or_else(|| qt_get("General", "ColorScheme")),
        "mode" => gs_get(UI, "color-scheme").await,
        "cursor" => gs_get(UI, "cursor-theme").await.or_else(|| gtk_get("gtk-cursor-theme-name")).or_else(|| qt_get("General", "cursorTheme")),
        "cursor_size" => gs_get(UI, "cursor-size").await.or_else(|| gtk_get("gtk-cursor-theme-size")),
        "sound" => gs_get(SOUND, "theme-name").await.or_else(|| gtk_get("gtk-sound-theme-name")).or_else(|| qt_get("General", "SoundTheme")),
        _ => None,
    };
    if !verbose {
        return if key == "cursor_size" {
            json!(value.and_then(|size| size.parse::<u16>().ok()))
        } else {
            json!(value)
        };
    }
    let Some(id) = value else { return Value::Null };
    match key {
        "icons" => detail(&id, find_dir(&icon_dirs(), &id, "index.theme"), "Icon Theme", true, true),
        "cursor" => detail(&id, find_dir(&icon_dirs(), &id, "cursors"), "Icon Theme", true, false),
        "sound" => detail(&id, find_dir(&sound_dirs(), &id, "index.theme"), "Sound Theme", true, false),
        "theme" => theme_detail(&id, find_theme(&id), true),
        "font" => font_detail(&id, true, &font_infos().await),
        "cursor_size" => json!(id.parse::<u16>().ok()),
        _ => json!(id),
    }
}

async fn get(kind: Option<Kind>, verbose: bool) -> Rows {
    let mut rows = Vec::new();
    for key in ["font", "icons", "theme", "mode", "cursor", "cursor_size", "sound"] {
        let wanted = match kind {
            None => true,
            Some(Kind::Font) => key == "font",
            Some(Kind::Icons) => key == "icons",
            Some(Kind::Theme) => key == "theme" || key == "mode",
            Some(Kind::Cursor) => key.starts_with("cursor"),
            Some(Kind::Sound) => key == "sound",
        };
        if wanted {
            rows.push((key, current(key, verbose).await));
        }
    }
    rows
}

fn names(base: PathBuf, markers: &[&str]) -> BTreeSet<String> {
    std::fs::read_dir(base).ok().into_iter().flatten().filter_map(|entry| {
        let path = entry.ok()?.path();
        if !markers.iter().any(|marker| path.join(marker).exists()) { return None; }
        Some(path.file_name()?.to_string_lossy().into_owned())
    }).collect()
}

fn icon_theme_ids(bases: &[PathBuf]) -> BTreeSet<String> {
    bases.iter().flat_map(|base| {
        std::fs::read_dir(base).ok().into_iter().flatten().filter_map(|entry| {
            let path = entry.ok()?.path();
            let index = path.join("index.theme");
            if !index.is_file() {
                return None;
            }
            if path.join("cursors").exists() {
                let ini = Ini::load_from_file(&index).ok()?;
                let dirs = ini.section(Some("Icon Theme"))?.get("Directories")?;
                if dirs.trim().is_empty() {
                    return None;
                }
            }
            Some(path.file_name()?.to_string_lossy().into_owned())
        })
    }).collect()
}

fn stems(base: PathBuf, suffix: &str) -> BTreeSet<String> {
    std::fs::read_dir(base).ok().into_iter().flatten().filter_map(|entry| {
        let name = entry.ok()?.path().file_name()?.to_string_lossy().into_owned();
        name.strip_suffix(suffix).map(str::to_string)
    }).collect()
}

async fn list(kind: Option<Kind>, verbose: bool) -> Rows {
    let icons = icon_dirs();
    let sound = sound_dirs();
    let icon_ids = icon_theme_ids(&icons);
    let cursor_ids: BTreeSet<String> = icons.iter().flat_map(|base| names(base.clone(), &["cursors"])).collect();
    let sound_ids: BTreeSet<String> = sound.iter().flat_map(|base| names(base.clone(), &["index.theme"])).collect();
    let mut theme_ids = BTreeSet::new();
    for base in theme_dirs() { theme_ids.extend(names(base, &["index.theme", "gtk-3.0", "gtk-4.0"])); }
    for base in scheme_dirs() { theme_ids.extend(stems(base, ".colors")); }
    let (font_ids, font_map) = if verbose && matches!(kind, None | Some(Kind::Font)) {
        let map = font_infos().await;
        (map.keys().cloned().collect::<BTreeSet<_>>(), map)
    } else {
        (
            capture("fc-list", &[":", "family"]).await.unwrap_or_default()
                .split(',').map(str::trim).filter(|name| !name.is_empty()).map(str::to_string).collect(),
            BTreeMap::new(),
        )
    };
    let (icon_cur, cursor_cur, theme_cur, sound_cur, font_cur) = if verbose {
        (
            gs_get(UI, "icon-theme").await,
            gs_get(UI, "cursor-theme").await,
            gs_get(UI, "gtk-theme").await,
            gs_get(SOUND, "theme-name").await,
            gs_get(UI, "font-name").await,
        )
    } else {
        (None, None, None, None, None)
    };
    let mut rows = Vec::new();
    for (key, ids) in [
        ("icons", icon_ids), ("fonts", font_ids), ("theme", theme_ids), ("cursor", cursor_ids), ("sound", sound_ids),
    ] {
        let wanted = match kind {
            None => true,
            Some(Kind::Font) => key == "fonts",
            Some(Kind::Icons) => key == "icons",
            Some(Kind::Theme) => key == "theme",
            Some(Kind::Cursor) => key == "cursor",
            Some(Kind::Sound) => key == "sound",
        };
        if !wanted { continue; }
        let value = if verbose {
            let mut items = Vec::new();
            for id in ids {
                let is_current = match key {
                    "icons" => icon_cur.as_ref() == Some(&id),
                    "cursor" => cursor_cur.as_ref() == Some(&id),
                    "theme" => theme_cur.as_ref() == Some(&id),
                    "sound" => sound_cur.as_ref() == Some(&id),
                    "fonts" => font_cur.as_deref().map(font_family) == Some(id.as_str()),
                    _ => false,
                };
                let item = match key {
                    "icons" => detail(&id, find_dir(&icons, &id, "index.theme"), "Icon Theme", is_current, true),
                    "cursor" => detail(&id, find_dir(&icons, &id, "cursors"), "Icon Theme", is_current, false),
                    "sound" => detail(&id, find_dir(&sound, &id, "index.theme"), "Sound Theme", is_current, false),
                    "theme" => theme_detail(&id, find_theme(&id), is_current),
                    "fonts" => font_detail(&id, is_current, &font_map),
                    _ => json!(id),
                };
                items.push(item);
            }
            json!(items)
        } else {
            json!(ids)
        };
        rows.push((key, value));
    }
    rows
}

fn out(text: impl std::fmt::Display) {
    use std::io::Write;
    let _ = writeln!(std::io::stdout(), "{text}");
}

fn show(rows: Rows, json: bool) {
    if json { out(Value::Object(rows.into_iter().map(|(key, value)| (key.into(), value)).collect::<Map<_, _>>())); }
    else {
        for (key, value) in rows {
            let text = match value {
                Value::String(text) => text,
                Value::Null => "-".into(),
                Value::Array(items) => items.iter().map(|item| match item {
                    Value::String(text) => text.clone(),
                    other => other.to_string(),
                }).collect::<Vec<_>>().join(", "),
                other => other.to_string(),
            };
            out(format!("{key}: {text}"));
        }
    }
}

async fn ini_sync(path: PathBuf, values: Vec<(String, String)>) -> bool {
    let mut config = match Ini::load_from_file(&path) { Ok(config) => config, Err(_) if path.exists() => return false, Err(_) => Ini::new() };
    for (key, value) in values { config.with_section(Some("Settings")).set(key, value); }
    if let Some(parent) = path.parent() { if std::fs::create_dir_all(parent).is_err() { return false; } }
    config.write_to_file(path).is_ok()
}

async fn qt_sync(jobs: Vec<(&'static str, &'static str, String)>) -> bool {
    let mut ok = true;
    for (group, key, value) in jobs {
        let args = ["--file", "kdeglobals", "--group", group, "--key", key, &value];
        ok &= run("kwriteconfig6", &args).await || run("kwriteconfig5", &args).await;
    }
    ok
}

#[tokio::main]
async fn main() {
    let Cli { json, verbose, dry_run, cmd } = Cli::parse();
    match cmd {
        Cmd::Get { kind } => show(get(kind, verbose).await, json),
        Cmd::List { kind } => show(list(kind, verbose).await, json),
        cmd => {
            let (mut gs, mut ini, mut qt) = (vec![], vec![], vec![]);
            for entry in patches(cmd) {
                if let Some((schema, key)) = entry.gs { gs.push((schema, key, entry.value.clone())); }
                if let Some(key) = entry.ini { ini.push((key.to_string(), entry.value.clone())); }
                if let Some((group, key)) = entry.qt { qt.push((group, key, entry.value.clone())); }
            }
            if dry_run {
                let rows: Rows = vec![
                    ("dry_run", json!(true)),
                    ("gsettings", json!(gs.iter().map(|(schema, key, value)| format!("set {schema} {key} {value}")).collect::<Vec<_>>())),
                    ("gtk", json!(ini.iter().map(|(key, value)| format!("{key}={value}")).collect::<Vec<_>>())),
                    ("qt", json!(qt.iter().map(|(group, key, value)| format!("{group}/{key}={value}")).collect::<Vec<_>>())),
                ];
                show(rows, json);
                return;
            }
            let mut tasks = JoinSet::new();
            for (schema, key, value) in gs {
                tasks.spawn(async move { ("gsettings", run("gsettings", &["set", schema, key, &value]).await) });
            }
            let mut gtk_ok = true;
            if let Some(config) = dirs::config_dir() {
                for version in ["3.0", "4.0"] {
                    let (path, values) = (config.join(format!("gtk-{version}/settings.ini")), ini.clone());
                    tasks.spawn(async move { ("gtk", ini_sync(path, values).await) });
                }
            } else { gtk_ok = false; }
            tasks.spawn(async move { ("qt", qt_sync(qt).await) });
            let (mut gs_ok, mut qt_ok) = (true, true);
            while let Some(result) = tasks.join_next().await {
                match result {
                    Ok(("gsettings", ok)) => gs_ok &= ok,
                    Ok(("gtk", ok)) => gtk_ok &= ok,
                    Ok(("qt", ok)) => qt_ok &= ok,
                    _ => {},
                }
            }
            let ok = gs_ok && gtk_ok && qt_ok;
            if json { out(json!({ "ok": ok, "gsettings": gs_ok, "gtk": gtk_ok, "qt": qt_ok })); }
            else { out(if ok { "ok".to_string() } else { format!("failed (gsettings={gs_ok}, gtk={gtk_ok}, qt={qt_ok})") }); }
        }
    }
}
