//! Shared helpers used by more than one module.

use anyhow::{Context, Result};
use regex::Regex;
use std::collections::BTreeSet;
use std::fs;
use std::path::{Path, PathBuf};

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
    let skill_header_re =
        Regex::new(r#"(?s)Follow the skill named "([^"]*)".*?<skill>.*?</skill>\s*Task:\s*"#)
            .expect("valid skill header regex");

    let s = skill_header_re
        .replace_all(s, |caps: &regex::Captures| {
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

/// Scan one or more skill root directories for subdirectories containing a valid `SKILL.md`.
pub fn scan_skills_dirs(roots: &[PathBuf]) -> Vec<String> {
    let mut set = BTreeSet::new();
    for root in roots {
        if !root.is_dir() {
            continue;
        }
        for entry in walkdir::WalkDir::new(root).into_iter().filter_map(|e| e.ok()) {
            if entry.file_type().is_dir() || entry.file_name().to_string_lossy() != "SKILL.md" {
                continue;
            }
            let Ok(data) = fs::read_to_string(entry.path()) else {
                continue;
            };
            for line in data.split('\n') {
                if let Some(rest) = line.strip_prefix("name:") {
                    if !rest.trim().is_empty() {
                        if let Some(name) = entry.path().parent().and_then(Path::file_name) {
                            set.insert(name.to_string_lossy().into_owned());
                        }
                        break;
                    }
                }
            }
        }
    }
    set.into_iter().collect()
}
