use std::{collections::HashMap, env, fs, path::PathBuf, process::Command};

type Def = (
    &'static str,
    &'static str,
    &'static str,
    &'static str,
    &'static str,
    &'static [&'static str],
);

const DEFS: &[Def] = &[
    ("web", "Web Browser", "Internet", "web", "Cookie9Sided", &["x-scheme-handler/http", "x-scheme-handler/https", "text/html"]),
    ("mail", "Email Client", "Internet", "mail", "Ghostish", &["x-scheme-handler/mailto"]),
    ("files", "File Manager", "System", "folder", "Clover8Leaf", &["inode/directory"]),
    ("text", "Text Editor", "System", "text_fields", "Flower", &["text/plain"]),
    ("image", "Image Viewer", "Media", "image", "PixelCircle", &["image/png", "image/jpeg"]),
    ("audio", "Audio Player", "Media", "music_note", "Bun", &["audio/mpeg", "audio/flac", "audio/x-vorbis+ogg"]),
    ("video", "Video Player", "Media", "movie", "Slanted", &["video/mp4", "video/x-matroska"]),
    ("pdf", "PDF Viewer", "Documents", "picture_as_pdf", "Cookie12Sided", &["application/pdf"]),
    ("archive", "Archive Manager", "Documents", "archive", "Ghostish", &["application/zip", "application/x-tar"]),
];

fn q(value: &str) -> String {
    let mut out = String::with_capacity(value.len() + 2);
    out.push('"');
    for c in value.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if c < ' ' => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

fn obj(pairs: &[(&str, String)]) -> String {
    format!(
        "{{{}}}",
        pairs
            .iter()
            .map(|(key, value)| format!("{}:{}", q(key), value))
            .collect::<Vec<String>>()
            .join(",")
    )
}

fn run(program: &str, args: &[&str]) -> Option<String> {
    let output = Command::new(program).args(args).output().ok()?;
    if !output.status.success() {
        return None;
    }
    let text = String::from_utf8_lossy(&output.stdout).trim().to_string();
    (!text.is_empty()).then_some(text)
}

fn dirs() -> Vec<PathBuf> {
    let home = env::var("HOME").unwrap_or_else(|_| String::from("/"));
    let mut dirs = vec![match env::var("XDG_DATA_HOME") {
        Ok(value) if !value.trim().is_empty() => PathBuf::from(value),
        _ => PathBuf::from(&home).join(".local/share"),
    }];
    let shared = env::var("XDG_DATA_DIRS").unwrap_or_else(|_| String::from("/usr/local/share:/usr/share"));
    for value in shared.split(':') {
        if !value.trim().is_empty() {
            dirs.push(PathBuf::from(value));
        }
    }
    dirs
}

fn unescape(value: &str) -> String {
    value
        .replace("\\s", " ")
        .replace("\\n", "\n")
        .replace("\\t", "\t")
        .replace("\\\\", "\\")
}

fn desktop_fields(id: &str) -> Option<HashMap<String, String>> {
    if !id.ends_with(".desktop") {
        return None;
    }
    let path = dirs()
        .iter()
        .map(|dir| dir.join("applications").join(id))
        .find(|path| path.is_file())?;
    let text = fs::read_to_string(path).ok()?;
    let mut fields: HashMap<String, String> = HashMap::new();
    let mut in_entry = false;
    for line in text.lines() {
        let line = line.trim();
        if line.starts_with('[') {
            in_entry = line == "[Desktop Entry]";
            continue;
        }
        if !in_entry || line.starts_with('#') {
            continue;
        }
        let Some((key, raw)) = line.split_once('=') else {
            continue;
        };
        let value = unescape(raw);
        if key == "MimeType" {
            fields
                .entry("MimeType".to_string())
                .and_modify(|old| {
                    old.push(';');
                    old.push_str(&value);
                })
                .or_insert(value);
        } else if (key == "Name" || key == "GenericName")
            && fields.get("Name").map_or(true, |old| old.is_empty())
        {
            fields.insert("Name".to_string(), value);
        } else {
            fields.entry(key.to_string()).or_insert(value);
        }
    }
    Some(fields)
}

fn hidden(fields: &HashMap<String, String>) -> bool {
    ["Hidden", "NoDisplay"]
        .iter()
        .any(|key| fields.get(*key).map_or(false, |v| v.eq_ignore_ascii_case("true")))
}

fn has_mime(fields: &HashMap<String, String>, mime: &str) -> bool {
    fields.get("MimeType").map_or(false, |value| value.split(';').any(|item| item == mime))
}

fn app_name(id: &str, fields: &HashMap<String, String>) -> String {
    fields
        .get("Name")
        .filter(|value| !value.is_empty())
        .cloned()
        .unwrap_or_else(|| id.trim_end_matches(".desktop").to_string())
}

fn app_json(id: &str) -> String {
    let fields = desktop_fields(id).unwrap_or_default();
    let is_hidden = hidden(&fields);
    let name = if is_hidden {
        id.trim_end_matches(".desktop").to_string()
    } else {
        app_name(id, &fields)
    };
    let empty = "";
    let icon = if is_hidden { empty } else { fields.get("Icon").map(String::as_str).unwrap_or(empty) };
    let comment = if is_hidden {
        empty
    } else {
        fields.get("Comment").map(String::as_str).unwrap_or(empty)
    };
    obj(&[
        ("id", q(id)),
        ("name", q(&name)),
        ("icon", q(icon)),
        ("comment", q(comment)),
    ])
}

fn gio_apps(mime: &str) -> Vec<String> {
    let output = run("gio", &["mime", mime]).unwrap_or_default();
    let mut recommended = Vec::new();
    let mut registered = Vec::new();
    let mut section = 0;
    for line in output.lines() {
        let line = line.trim();
        if line.starts_with("Registered applications:") {
            section = 1;
            continue;
        }
        if line.starts_with("Recommended applications:") {
            section = 2;
            continue;
        }
        if section == 0 {
            continue;
        }
        let Some(id) = line.split_whitespace().last() else {
            continue;
        };
        if !id.ends_with(".desktop") {
            continue;
        }
        let target = if section == 2 { &mut recommended } else { &mut registered };
        if !target.iter().any(|item| item == id) {
            target.push(id.to_string());
        }
    }
    recommended.extend(registered);
    recommended
}

fn desktop_ids_for_mime(mime: &str) -> Vec<String> {
    let mut ids = Vec::new();
    for dir in dirs() {
        let Ok(entries) = fs::read_dir(dir.join("applications")) else {
            continue;
        };
        for entry in entries.flatten() {
            let path = entry.path();
            if path.extension().and_then(|value| value.to_str()) != Some("desktop") {
                continue;
            }
            let id = path.file_name().unwrap().to_string_lossy().to_string();
            let Some(fields) = desktop_fields(&id) else {
                continue;
            };
            if !hidden(&fields) && has_mime(&fields, mime) && !ids.contains(&id) {
                ids.push(id);
            }
        }
    }
    ids
}

fn query_default(category_id: &str, mimes: &[&str]) -> String {
    for mime in mimes {
        if let Some(output) = run("xdg-mime", &["query", "default", mime]) {
            let id = output.lines().next().unwrap_or("").trim();
            if id.ends_with(".desktop") {
                return id.to_string();
            }
        }
    }
    if category_id == "web" {
        if let Some(output) = run("xdg-settings", &["get", "default-web-browser"]) {
            let id = output.lines().next().unwrap_or("").trim();
            if id.ends_with(".desktop") {
                return id.to_string();
            }
        }
    }
    String::new()
}

fn add_id(ids: &mut Vec<String>, id: String) {
    if id.ends_with(".desktop") && !ids.contains(&id) {
        ids.push(id);
    }
}

fn candidate_ids(def: &Def, default: &str) -> Vec<String> {
    let (_, _, _, _, _, mimes) = *def;
    let mut ids = Vec::new();
    if !default.is_empty() {
        add_id(&mut ids, default.to_string());
    }
    for mime in mimes {
        for id in gio_apps(mime) {
            add_id(&mut ids, id);
        }
        for id in desktop_ids_for_mime(mime) {
            add_id(&mut ids, id);
        }
    }
    ids.truncate(80);
    ids
}

fn error(message: &str) {
    println!("{}", obj(&[("ok", "false".into()), ("message", q(message))]));
}

fn snapshot() {
    let mut categories = Vec::new();
    for def in DEFS {
        let (id, label, group, icon, shape, mimes) = *def;
        let default = query_default(id, mimes);
        let apps = candidate_ids(def, &default)
            .iter()
            .map(|id| app_json(id))
            .collect::<Vec<String>>()
            .join(",");
        categories.push(obj(&[
            ("id", q(id)),
            ("label", q(label)),
            ("group", q(group)),
            ("icon", q(icon)),
            ("shape", q(shape)),
            ("mime", q(mimes[0])),
            ("default", q(&default)),
            ("apps", format!("[{}]", apps)),
        ]));
    }
    println!("{{\"ok\":true,\"categories\":[{}]}}", categories.join(","));
}

fn set(category_id: &str, app_id: &str) {
    let Some(def) = DEFS.iter().find(|def| def.0 == category_id) else {
        return error("Unknown default-app category");
    };
    if !app_id.ends_with(".desktop") {
        return error("Invalid desktop application id");
    }
    let (_, label, _, _, _, mimes) = *def;
    let fields = desktop_fields(app_id).unwrap_or_default();
    let supported = query_default(category_id, mimes) == app_id
        || mimes
            .iter()
            .any(|mime| has_mime(&fields, mime) || gio_apps(mime).iter().any(|id| id == app_id));
    if !supported {
        return error("That application is not available for this category");
    }

    let mut failures = 0;
    for mime in mimes {
        let ok = Command::new("xdg-mime")
            .arg("default")
            .arg(app_id)
            .arg(mime)
            .status()
            .map_or(false, |status| status.success());
        if !ok {
            failures += 1;
        }
    }
    if failures == mimes.len() {
        return error("xdg-mime could not save this default");
    }
    if category_id == "web" {
        let _ = Command::new("xdg-settings")
            .arg("set")
            .arg("default-web-browser")
            .arg(app_id)
            .status();
    }
    println!(
        "{}",
        obj(&[
            ("ok", "true".into()),
            (
                "message",
                q(&format!(
                    "{} set to {}",
                    label,
                    if hidden(&fields) {
                        app_id.trim_end_matches(".desktop").to_string()
                    } else {
                        app_name(app_id, &fields)
                    }
                )),
            ),
            ("category", q(category_id)),
            ("app", q(app_id)),
        ])
    );
}

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    match args.first().map(|arg| arg.as_str()) {
        Some("snapshot") => snapshot(),
        Some("set") if args.len() >= 3 => set(&args[1], &args[2]),
        Some("set") => error("set needs a category and a desktop id"),
        _ => error("Usage: defaultapps snapshot | set <category> <desktop-id>"),
    }
}
