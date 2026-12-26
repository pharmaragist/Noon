//! Shared helpers used by more than one module.

use anyhow::{Context, Result};
use crate::events::Skill;
use regex::Regex;
use serde_json::Value;
use std::collections::{BTreeMap, HashMap, HashSet};
use std::fs;
use std::io::BufRead;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};

/// dataHome() — SESSION_DIR > XDG_DATA_HOME > $HOME/.local/share.
pub fn data_home() -> String {
    std::env::var("SESSION_DIR")
        .ok()
        .filter(|s| !s.is_empty())
        .or_else(|| std::env::var("XDG_DATA_HOME").ok().filter(|s| !s.is_empty()))
        .unwrap_or_else(|| format!("{}/.local/share", std::env::var("HOME").unwrap_or_default()))
}

/// Harness state root: SESSION_DIR > XDG_STATE_HOME/noon/harness > ~/.local/state/noon/harness.
pub fn state_home() -> PathBuf {
    if let Ok(dir) = std::env::var("SESSION_DIR") {
        if !dir.trim().is_empty() {
            return PathBuf::from(dir);
        }
    }
    if let Ok(dir) = std::env::var("XDG_STATE_HOME") {
        if !dir.trim().is_empty() {
            return PathBuf::from(dir).join("noon").join("harness");
        }
    }
    PathBuf::from(format!(
        "{}/.local/state/noon/harness",
        std::env::var("HOME").unwrap_or_default()
    ))
}

/// `${DISTRO}` substitution value for the bundled SOUL template.
pub fn distro() -> String {
    fs::read_to_string("/etc/os-release")
        .ok()
        .and_then(|s| {
            s.lines()
                .find_map(|line| line.strip_prefix("PRETTY_NAME="))
                .map(|v| v.trim().trim_matches('"').to_string())
        })
        .filter(|s| !s.is_empty())
        .unwrap_or_else(|| "Linux".to_string())
}

/// Ensure the user-owned `mind/SOUL.md` exists (seed once, never overwrite).
pub fn ensure_soul_file() -> Result<PathBuf> {
    let soul_dir = state_home().join("mind");
    let soul = soul_dir.join("SOUL.md");
    if !soul.exists() {
        fs::create_dir_all(&soul_dir).context("create soul dir")?;
        let body = include_str!("../instructions/SOUL.md").replace("${DISTRO}", &distro());
        fs::write(&soul, body).with_context(|| format!("write {}", soul.display()))?;
    }
    Ok(soul)
}

pub fn cwd_of(cwd: &str) -> String {
    if !cwd.is_empty() {
        return cwd.strip_prefix("file://").unwrap_or(cwd).to_string();
    }
    std::env::current_dir()
        .map(|p| p.to_string_lossy().into_owned())
        .unwrap_or_else(|_| std::env::var("HOME").unwrap_or_default())
}

pub fn take_chars(s: &str, max: usize) -> String {
    s.chars().take(max).collect()
}

/// UTF-8 safe truncation with the Go harness' marker.
pub fn truncate_string(s: &str, max: usize) -> String {
    if s.chars().count() > max {
        format!("{}\n\n…(truncated)", take_chars(s, max))
    } else {
        s.to_string()
    }
}

pub fn collapse_injected_blocks(s: &str) -> String {
    let instr_re =
        Regex::new(r#"(?s)\A\s*<instructions>.*?</instructions>\s*"#).expect("valid instr regex");
    let s = instr_re.replace(s, "").into_owned();

    // New multi-skill format: one or more leading `<skill name="...">...</skill>` blocks + `Task:`.
    let named_block_re =
        Regex::new(r#"(?s)\A\s*<skill\s+name="([^"]*)">.*?</skill>\s*"#).expect("valid named skill regex");
    let mut rest = s.as_str();
    let mut injected_names: Vec<String> = Vec::new();
    while let Some(caps) = named_block_re.captures(rest) {
        injected_names.push(caps[1].to_string());
        rest = &rest[caps.get(0).unwrap().end()..];
    }
    if !injected_names.is_empty() {
        let task_re = Regex::new(r#"(?s)\ATask:\s*"#).expect("valid task regex");
        let body = task_re.replace(rest, "");
        let unmentioned: Vec<String> = injected_names
            .into_iter()
            .filter(|n| !n.is_empty() && !body.contains(&format!("@{n}")))
            .map(|n| format!("[Skill \"{n}\" injected]"))
            .collect();
        return if unmentioned.is_empty() {
            body.into_owned()
        } else {
            format!("{}\n\n{}", unmentioned.join(" "), body)
        };
    }

    let skill_header_re =
        Regex::new(r#"(?s)Follow the skill named "([^"]*)".*?<skill>.*?</skill>\s*Task:\s*"#)
            .expect("valid skill header regex");

    let s = skill_header_re
        .replace_all(&s, |caps: &regex::Captures| {
            let m = &caps[0];
            if m.len() < 200 {
                return m.to_string();
            }
            let name = &caps[1];
            if name.is_empty() {
                "[<skill> context hidden]".to_string()
            } else {
                format!("[Skill \"{name}\" injected]\n\n")
            }
        })
        .into_owned();

    let skill_re = Regex::new(r#"(?s)<skill>.*?</skill>"#).expect("valid skill tag regex");
    skill_re
        .replace_all(&s, |caps: &regex::Captures| {
            let m = &caps[0];
            if m.len() < 200 {
                m.to_string()
            } else {
                "[<skill> context hidden]".to_string()
            }
        })
        .into_owned()
}

/// Strips `//` and `/* */` comments and trailing commas, respecting strings and escapes.
pub fn clean_jsonc(src: &str) -> String {
    let b = src.as_bytes();
    let mut out: Vec<u8> = Vec::with_capacity(b.len());
    let (mut in_str, mut esc) = (false, false);
    let (mut i, n) = (0usize, b.len());
    let is_ws = |c: u8| c == b' ' || c == b'\t' || c == b'\n' || c == b'\r';

    while i < n {
        let c = b[i];
        if in_str {
            out.push(c);
            if esc {
                esc = false;
            } else if c == b'\\' {
                esc = true;
            } else if c == b'"' {
                in_str = false;
            }
            i += 1;
            continue;
        }
        if c == b'"' {
            in_str = true;
            out.push(c);
            i += 1;
        } else if c == b'/' && i + 1 < n && b[i + 1] == b'/' {
            while i < n && b[i] != b'\n' {
                i += 1;
            }
        } else if c == b'/' && i + 1 < n && b[i + 1] == b'*' {
            i += 2;
            while i + 1 < n && !(b[i] == b'*' && b[i + 1] == b'/') {
                i += 1;
            }
            i = (i + 2).min(n);
        } else if c == b',' {
            let mut j = i + 1;
            while j < n && is_ws(b[j]) {
                j += 1;
            }
            if j < n && (b[j] == b'}' || b[j] == b']') {
                i += 1;
                continue;
            }
            out.push(c);
            i += 1;
        } else {
            out.push(c);
            i += 1;
        }
    }
    String::from_utf8(out).unwrap_or_else(|_| src.to_string())
}

/// Canonical list of all skill discovery roots across supported backends.
fn all_skill_roots() -> Vec<PathBuf> {
    let home = std::env::var("HOME").unwrap_or_default();
    if home.is_empty() {
        return Vec::new();
    }
    let pi_dir = std::env::var("PI_CODING_AGENT_DIR")
        .ok()
        .filter(|d| !d.trim().is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| Path::new(&home).join(".pi").join("agent"));
    vec![
        Path::new(&home).join(".agents").join("skills"),
        Path::new(&home).join(".config").join("opencode").join("skills"),
        pi_dir.join("skills"),
        Path::new(&home).join(".hermes").join("skills"),
        Path::new(&home).join(".gemini").join("antigravity-cli").join("skills"),
        Path::new(&home).join(".codex").join("skills"),
    ]
}

fn unquote_yaml_scalar(raw: &str) -> String {
    let t = raw.trim();
    if t.len() >= 2 && ((t.starts_with('"') && t.ends_with('"')) || (t.starts_with('\'') && t.ends_with('\''))) {
        t[1..t.len() - 1].trim().to_string()
    } else {
        t.to_string()
    }
}

/// Extract `(canonical_name, description)` from a `SKILL.md` file's YAML frontmatter.
fn parse_skill_frontmatter(path: &Path) -> Option<(String, String)> {
    let data = fs::read_to_string(path).ok()?;
    let mut name = String::new();
    let mut description = String::new();
    let mut collecting_desc = false;
    let mut lines = data.lines();
    let in_frontmatter = lines.next().map(|l| l.trim() == "---").unwrap_or(false);
    let scan_lines: Vec<&str> = if in_frontmatter {
        lines.take_while(|l| l.trim() != "---").collect()
    } else {
        data.lines().take(25).collect()
    };
    for line in scan_lines {
        if collecting_desc {
            if line.starts_with(' ') || line.starts_with('\t') {
                let piece = line.trim();
                if !piece.is_empty() {
                    if !description.is_empty() {
                        description.push(' ');
                    }
                    description.push_str(piece);
                }
                continue;
            } else {
                collecting_desc = false;
            }
        }
        if let Some(rest) = line.strip_prefix("name:") {
            let v = unquote_yaml_scalar(rest);
            if !v.is_empty() {
                name = v;
            }
        } else if let Some(rest) = line.strip_prefix("description:") {
            let v = unquote_yaml_scalar(rest);
            if matches!(v.as_str(), "" | "|" | ">" | "|-" | ">-") {
                collecting_desc = true;
            } else {
                description = v;
            }
        }
    }
    if name.is_empty() {
        return None;
    }
    Some((name, description))
}

/// Scan `~/.agents/skills` plus any backend-specific skill directories for valid `SKILL.md` files.
pub fn scan_skills_dirs(extra_roots: &[PathBuf]) -> Vec<Skill> {
    let mut roots: Vec<PathBuf> = extra_roots.to_vec();
    if let Ok(home) = std::env::var("HOME") {
        if !home.is_empty() {
            roots.push(Path::new(&home).join(".agents").join("skills"));
        }
    }
    let mut map: BTreeMap<String, String> = BTreeMap::new();
    for root in &roots {
        if !root.is_dir() {
            continue;
        }
        for entry in walkdir::WalkDir::new(root).into_iter().filter_map(|e| e.ok()) {
            if entry.file_type().is_dir() || entry.file_name().to_string_lossy() != "SKILL.md" {
                continue;
            }
            let Some((fm_name, desc)) = parse_skill_frontmatter(entry.path()) else {
                continue;
            };
            let canonical = if !fm_name.is_empty() {
                fm_name
            } else {
                entry
                    .path()
                    .parent()
                    .and_then(Path::file_name)
                    .map(|n| n.to_string_lossy().into_owned())
                    .unwrap_or_default()
            };
            if canonical.is_empty() {
                continue;
            }
            map.entry(canonical).or_insert(desc);
        }
    }
    map.into_iter()
        .map(|(name, description)| Skill { name, description })
        .collect()
}

/// Read the user-owned `SOUL.md` text (trimmed), seeding it once if missing.
pub fn soul_text() -> Option<String> {
    let path = ensure_soul_file().ok()?;
    let body = fs::read_to_string(path).ok()?;
    let trimmed = body.trim().to_string();
    (!trimmed.is_empty()).then_some(trimmed)
}

/// Wrap `SOUL.md` in `<instructions>` tags for one-time session injection.
pub fn soul_preamble(text: &str) -> String {
    match soul_text() {
        Some(soul) if !text.is_empty() => format!("<instructions>\n{soul}\n</instructions>\n\n{text}"),
        Some(soul) => format!("<instructions>\n{soul}\n</instructions>"),
        None => text.to_string(),
    }
}

/// Resolve an explicit skill name and any inline `@skill-name` mentions in `text`,
/// reading each matching `SKILL.md` directly from disk and inlining it universally.
pub fn resolve_skills(explicit_skill: &str, text: &str) -> String {
    let explicit = explicit_skill.trim().trim_start_matches('@');
    let has_at = text.contains('@');
    if explicit.is_empty() && !has_at {
        return text.to_string();
    }

    // Build lookup map (both frontmatter name and directory name -> (canonical_name, SKILL.md path)).
    let mut index: HashMap<String, (String, PathBuf)> = HashMap::new();
    for root in all_skill_roots() {
        if !root.is_dir() {
            continue;
        }
        for entry in walkdir::WalkDir::new(&root).into_iter().filter_map(|e| e.ok()) {
            if entry.file_type().is_dir() || entry.file_name().to_string_lossy() != "SKILL.md" {
                continue;
            }
            let Some((fm_name, _)) = parse_skill_frontmatter(entry.path()) else {
                continue;
            };
            let dir_name = entry
                .path()
                .parent()
                .and_then(Path::file_name)
                .map(|n| n.to_string_lossy().into_owned())
                .unwrap_or_default();
            let path = entry.path().to_path_buf();
            index
                .entry(fm_name.clone())
                .or_insert_with(|| (fm_name.clone(), path.clone()));
            if !dir_name.is_empty() {
                index
                    .entry(dir_name)
                    .or_insert_with(|| (fm_name, path));
            }
        }
    }
    if index.is_empty() {
        return text.to_string();
    }

    let mut chosen: Vec<(String, PathBuf)> = Vec::new();
    let mut seen: HashSet<String> = HashSet::new();
    let mut push_if_found = |candidate: &str| {
        if let Some((canonical, path)) = index.get(candidate) {
            if seen.insert(canonical.clone()) {
                chosen.push((canonical.clone(), path.clone()));
            }
        }
    };

    if !explicit.is_empty() {
        push_if_found(explicit);
    }

    if has_at {
        let mention_re =
            Regex::new(r#"(?:^|[\s(\[{,;:"'])@([A-Za-z0-9][A-Za-z0-9_.-]*)"#).expect("valid @skill regex");
        for caps in mention_re.captures_iter(text) {
            push_if_found(&caps[1]);
        }
    }

    if chosen.is_empty() {
        return text.to_string();
    }

    let mut blocks = Vec::with_capacity(chosen.len());
    for (name, path) in chosen {
        if let Ok(body) = fs::read_to_string(&path) {
            blocks.push(format!("<skill name=\"{name}\">\n{}\n</skill>", body.trim()));
        }
    }
    if blocks.is_empty() {
        return text.to_string();
    }
    format!("{}\n\nTask:\n{text}", blocks.join("\n\n"))
}

/// Slice the tail window of a chronological message list using `(limit, offset)`.
pub fn paginate<T>(items: Vec<T>, limit: i64, offset: i64) -> Vec<T> {
    let limit = limit.clamp(1, 50) as usize;
    let offset = offset.max(0) as usize;
    let total = items.len();
    let end = total.saturating_sub(offset);
    let start = end.saturating_sub(limit);
    items.into_iter().skip(start).take(end - start).collect()
}

/// Read a JSONL file into parsed JSON values, skipping blank or malformed lines.
pub fn read_jsonl(path: &Path) -> Vec<Value> {
    let Ok(file) = fs::File::open(path) else {
        return Vec::new();
    };
    std::io::BufReader::new(file)
        .lines()
        .flatten()
        .filter_map(|l| {
            let t = l.trim();
            (!t.is_empty()).then(|| serde_json::from_str::<Value>(t).ok())?
        })
        .collect()
}

/// Poison-safe per-session async mutex map.
#[derive(Default)]
pub struct SessionLocks(Mutex<HashMap<String, Arc<futures::lock::Mutex<()>>>>);

impl SessionLocks {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn lock_for(&self, sid: &str) -> Arc<futures::lock::Mutex<()>> {
        self.0
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .entry(sid.to_string())
            .or_insert_with(|| Arc::new(futures::lock::Mutex::new(())))
            .clone()
    }
}

/// Override the command receiver for the next bridge run (used by `harness daemon`).
static CMD_RX_OVERRIDE: std::sync::OnceLock<Mutex<Option<futures::channel::mpsc::UnboundedReceiver<String>>>> =
    std::sync::OnceLock::new();

pub fn set_cmd_rx(rx: futures::channel::mpsc::UnboundedReceiver<String>) {
    *CMD_RX_OVERRIDE
        .get_or_init(|| Mutex::new(None))
        .lock()
        .unwrap_or_else(|e| e.into_inner()) = Some(rx);
}

/// Feed lines from the daemon command channel (if set) or process stdin.
pub fn spawn_stdin_lines() -> futures::channel::mpsc::UnboundedReceiver<String> {
    if let Some(rx) = CMD_RX_OVERRIDE
        .get_or_init(|| Mutex::new(None))
        .lock()
        .unwrap_or_else(|e| e.into_inner())
        .take()
    {
        return rx;
    }
    let (tx, rx) = futures::channel::mpsc::unbounded::<String>();
    std::thread::spawn(move || {
        use std::io::BufRead;
        for line in std::io::stdin().lock().lines().flatten() {
            if tx.unbounded_send(line).is_err() {
                break;
            }
        }
    });
    rx
}
