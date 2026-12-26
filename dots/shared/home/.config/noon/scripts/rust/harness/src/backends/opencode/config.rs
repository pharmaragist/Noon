use anyhow::{bail, Context, Result};
use crate::common::{clean_jsonc, ensure_soul_file, scan_skills_dirs, state_home};
use crate::events::Skill;
use serde_json::{Map, Value};
use std::fs;
use std::io::Write;
use std::os::unix::fs::{symlink, OpenOptionsExt};
use std::path::{Path, PathBuf};

/// Return sorted OpenCode skills containing a valid SKILL.md.
pub fn list_skills() -> Vec<Skill> {
    let home = std::env::var("HOME").unwrap_or_default();
    let roots = [Path::new(&home).join(".config").join("opencode").join("skills")];
    scan_skills_dirs(&roots)
}

fn perm_fill(m: &mut Map<String, Value>) {
    let p = m
        .entry("permission".to_string())
        .or_insert_with(|| Value::Object(Map::new()));
    if !p.is_object() {
        *p = Value::Object(Map::new());
    }
    let p = p.as_object_mut().expect("permission is an object");
    p.entry("*".to_string())
        .or_insert_with(|| Value::String("ask".into()));
    p.entry("read".to_string())
        .or_insert_with(|| Value::String("allow".into()));
    // Question forms must never be gated behind a permission prompt.
    p.entry("question".to_string())
        .or_insert_with(|| Value::String("allow".into()));
}

fn go_escape_html(s: &mut String) {
    *s = s
        .replace('<', "\\u003c")
        .replace('>', "\\u003e")
        .replace('&', "\\u0026")
        .replace('\u{2028}', "\\u2028")
        .replace('\u{2029}', "\\u2029");
}

fn write_json(path: &Path, v: &Value) -> Result<()> {
    let mut data = serde_json::to_string_pretty(v).context("marshal JSON")?;
    go_escape_html(&mut data);
    data.push('\n');
    let mut file = fs::OpenOptions::new()
        .write(true)
        .create(true)
        .truncate(true)
        .mode(0o644)
        .open(path)
        .with_context(|| format!("open {}", path.display()))?;
    file.write_all(data.as_bytes())
        .with_context(|| format!("write {}", path.display()))?;
    Ok(())
}

fn go_dir(path: &str) -> PathBuf {
    let parent = Path::new(path).parent().unwrap_or_else(|| Path::new(""));
    if parent.as_os_str().is_empty() {
        PathBuf::from(".")
    } else {
        parent.to_path_buf()
    }
}

/// Read the global OpenCode config (read-only), write the isolated scoped config,
/// and symlink neighbouring files into `side_dir`.
pub fn sync_config(global_cfg: Option<&str>, side_dir: Option<&str>) -> Result<()> {
    let _ = ensure_soul_file()?;

    let home = std::env::var("HOME").unwrap_or_default();
    let global_path = global_cfg
        .filter(|s| !s.trim().is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| Path::new(&home).join(".config").join("opencode").join("opencode.jsonc"));
    let side_path = side_dir
        .filter(|s| !s.trim().is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| state_home().join("config").join("opencode"));

    let bytes = fs::read(&global_path).unwrap_or_else(|_| b"{}".to_vec());
    let raw = String::from_utf8_lossy(&bytes);
    let cleaned = clean_jsonc(&raw);
    let parsed: Value = serde_json::from_str(&cleaned)
        .with_context(|| format!("parse {}", global_path.display()))?;
    let mut scoped = match parsed {
        Value::Object(m) => m,
        Value::Null => Map::new(),
        _ => bail!(
            "parse {}: cannot unmarshal value into object",
            global_path.display()
        ),
    };

    if let Some(Value::Array(instructions)) = scoped.get_mut("instructions") {
        instructions.retain(|entry| !entry.as_str().is_some_and(|s| s.contains("harness/main.md")));
    }
    if scoped.get("default_agent").and_then(Value::as_str) == Some("noon") {
        scoped.remove("default_agent");
    }
    perm_fill(&mut scoped);

    fs::create_dir_all(side_path.join("tools")).context("create tools dir")?;

    let dir = go_dir(&global_path.to_string_lossy());
    if let Ok(entries) = fs::read_dir(&dir) {
        let skip = ["opencode.jsonc", "opencode.jsonc.tmp", "tools", "system.md"];
        for entry in entries.filter_map(|e| e.ok()) {
            let name = entry.file_name();
            let name_str = name.to_string_lossy();
            if skip.contains(&&*name_str) {
                continue;
            }
            let dst = side_path.join(&name);
            if fs::symlink_metadata(&dst).is_ok() {
                continue;
            }
            let _ = symlink(dir.join(&name), &dst);
        }
    }

    let _ = fs::remove_file(side_path.join("opencode.jsonc.tmp"));
    write_json(&side_path.join("opencode.jsonc"), &Value::Object(scoped))?;

    print!("ok");
    let _ = std::io::stdout().flush();
    Ok(())
}

fn mcp_pairs(v: Option<&Value>) -> Option<Value> {
    let pairs: Vec<Value> = match v? {
        Value::Array(a) => a.clone(),
        Value::Object(m) => m
            .iter()
            .map(|(k, val)| serde_json::json!({ "name": k, "value": val }))
            .collect(),
        _ => return None,
    };
    (!pairs.is_empty()).then_some(Value::Array(pairs))
}

fn mcp_server(name: &str, e: &Map<String, Value>) -> Option<Value> {
    if e.get("disabled").and_then(Value::as_bool) == Some(true) {
        return None;
    }
    if e.get("enabled").and_then(Value::as_bool) == Some(false) {
        return None;
    }

    let ty = e.get("type").and_then(Value::as_str).unwrap_or("");
    if ty == "sse" || ty == "acp" {
        return None;
    }

    if ty == "http" || ty == "remote" {
        let url = e.get("url").and_then(Value::as_str)?;
        if url.is_empty() {
            return None;
        }
        let mut out = serde_json::json!({ "name": name, "type": "http", "url": url, "headers": [] });
        if let Some(h) = mcp_pairs(e.get("headers")) {
            out.as_object_mut()?.insert("headers".into(), h);
        }
        return Some(out);
    }

    if !ty.is_empty() && ty != "local" && ty != "stdio" {
        return None;
    }
    let (command, args): (String, Vec<Value>) = match e.get("command") {
        Some(Value::String(s)) => (
            s.clone(),
            match e.get("args") {
                Some(Value::Array(a)) => a.clone(),
                _ => Vec::new(),
            },
        ),
        Some(Value::Array(a)) => (
            a.first().and_then(Value::as_str)?.to_string(),
            a.iter().skip(1).cloned().collect(),
        ),
        _ => return None,
    };
    if command.is_empty() {
        return None;
    }
    let mut out = serde_json::json!({ "name": name, "command": command, "args": [], "env": [] });
    let obj = out.as_object_mut()?;
    if !args.is_empty() {
        obj.insert("args".into(), Value::Array(args));
    }
    if let Some(env) = mcp_pairs(e.get("env").or_else(|| e.get("environment"))) {
        obj.insert("env".into(), env);
    }
    Some(out)
}

/// Discover OpenCode MCP servers and translate them into ACP `McpServer` objects.
pub fn mcp_servers() -> Vec<Value> {
    let home = std::env::var("HOME").unwrap_or_default();
    let xdg = std::env::var("XDG_CONFIG_HOME").unwrap_or_default();
    let session = std::env::var("SESSION_DIR").unwrap_or_default();

    let mut bases: Vec<PathBuf> = Vec::new();
    if !xdg.is_empty() {
        bases.push(PathBuf::from(&xdg));
    }
    if !session.is_empty() {
        bases.push(Path::new(&session).join("config"));
    }
    if !home.is_empty() {
        bases.push(Path::new(&home).join(".config"));
    }

    let mut root = None;
    for base in bases {
        let base = base.join("opencode");
        for name in ["opencode.jsonc", "opencode.json", "config.json"] {
            let Ok(raw) = fs::read_to_string(base.join(name)) else {
                continue;
            };
            let Ok(v) = serde_json::from_str::<Value>(&clean_jsonc(&raw)) else {
                continue;
            };
            if v.is_object() {
                root = Some(v);
                break;
            }
        }
        if root.is_some() {
            break;
        }
    }

    let list: Vec<Value> = root
        .and_then(|r| r.get("mcp").and_then(Value::as_object).cloned())
        .map(|mcp| {
            let servers = mcp.get("servers").and_then(Value::as_object).unwrap_or(&mcp);
            servers
                .iter()
                .filter_map(|(name, entry)| entry.as_object().and_then(|e| mcp_server(name, e)))
                .collect()
        })
        .unwrap_or_default();

    list
}
