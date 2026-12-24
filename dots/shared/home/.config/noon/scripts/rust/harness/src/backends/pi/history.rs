use anyhow::{anyhow, Result};
use crate::common::{collapse_injected_blocks, take_chars, truncate_string};
use crate::events::{Message, Session, ToolCall};
use serde_json::{json, Value};
use std::collections::HashMap;
use std::fs;
use std::io::{BufRead, BufReader};
use std::path::{Path, PathBuf};
use std::time::UNIX_EPOCH;

pub fn sessions_dir() -> PathBuf {
    if let Ok(d) = std::env::var("PI_CODING_AGENT_SESSION_DIR") {
        if !d.trim().is_empty() {
            return PathBuf::from(d);
        }
    }
    let home = std::env::var("HOME").unwrap_or_default();
    Path::new(&home).join(".pi").join("agent").join("sessions")
}

fn file_mtime_ms(path: &Path) -> i64 {
    fs::metadata(path)
        .and_then(|m| m.modified())
        .ok()
        .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
        .map(|d| d.as_millis() as i64)
        .unwrap_or(0)
}

/// Extract text from Pi `content` (either a string or array of content blocks).
pub fn extract_text(content: Option<&Value>) -> String {
    match content {
        Some(Value::String(s)) => s.clone(),
        Some(Value::Array(arr)) => arr
            .iter()
            .filter_map(|b| {
                let ty = b.get("type").and_then(Value::as_str).unwrap_or("");
                if ty == "text" {
                    b.get("text").and_then(Value::as_str)
                } else {
                    None
                }
            })
            .collect::<Vec<_>>()
            .join(""),
        _ => String::new(),
    }
}

fn read_session_meta(path: &Path) -> Option<Session> {
    let file = fs::File::open(path).ok()?;
    let reader = BufReader::new(file);
    let mut id = String::new();
    let mut cwd = String::new();
    let mut title = String::new();
    let mut first_user = String::new();

    for (idx, line) in reader.lines().enumerate() {
        let Ok(line) = line else { break };
        let line = line.trim();
        if line.is_empty() {
            continue;
        }
        let Ok(v) = serde_json::from_str::<Value>(line) else {
            continue;
        };
        let ty = v.get("type").and_then(Value::as_str).unwrap_or("");
        if idx == 0 && ty == "session" {
            id = v.get("id").and_then(Value::as_str).unwrap_or("").to_string();
            cwd = v.get("cwd").and_then(Value::as_str).unwrap_or("").to_string();
            continue;
        }
        if ty == "session_info" {
            if let Some(name) = v.get("name").and_then(Value::as_str).filter(|s| !s.is_empty()) {
                title = name.to_string();
            }
        } else if ty == "message" && first_user.is_empty() {
            let msg = v.get("message").unwrap_or(&Value::Null);
            if msg.get("role").and_then(Value::as_str) == Some("user") {
                let txt = extract_text(msg.get("content"));
                let trimmed = txt.trim();
                if !trimmed.is_empty() {
                    first_user = take_chars(trimmed.lines().next().unwrap_or(trimmed), 80);
                }
            }
        }
    }

    if id.is_empty() {
        return None;
    }
    let mtime = file_mtime_ms(path);
    let created = fs::metadata(path)
        .and_then(|m| m.created())
        .ok()
        .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
        .map(|d| d.as_millis() as i64)
        .unwrap_or(mtime);

    if title.is_empty() {
        title = if first_user.is_empty() {
            id.clone()
        } else {
            first_user
        };
    }

    Some(Session {
        id,
        title,
        created,
        updated: mtime,
        directory: cwd.clone(),
        project_id: cwd,
    })
}

fn jsonl_files() -> Vec<PathBuf> {
    let root = sessions_dir();
    if !root.is_dir() {
        return Vec::new();
    }
    walkdir::WalkDir::new(root)
        .into_iter()
        .filter_map(|e| e.ok())
        .filter(|e| {
            e.file_type().is_file()
                && e.path().extension().and_then(|x| x.to_str()) == Some("jsonl")
        })
        .map(|e| e.into_path())
        .collect()
}

pub fn list_sessions() -> Result<Vec<Session>> {
    let mut out: Vec<Session> = jsonl_files()
        .iter()
        .filter_map(|p| read_session_meta(p))
        .collect();
    out.sort_by(|a, b| b.updated.cmp(&a.updated));
    Ok(out)
}

pub fn find_session_file(session_id: &str) -> Option<PathBuf> {
    if session_id.is_empty() {
        return None;
    }
    let files = jsonl_files();
    let suffix = format!("{session_id}.jsonl");
    for p in &files {
        if let Some(name) = p.file_name().and_then(|n| n.to_str()) {
            if name == suffix || name.ends_with(&format!("_{suffix}")) {
                return Some(p.clone());
            }
        }
    }
    for p in files {
        let Ok(file) = fs::File::open(&p) else { continue };
        let mut line = String::new();
        if BufReader::new(file).read_line(&mut line).is_ok() {
            if let Ok(v) = serde_json::from_str::<Value>(&line) {
                if v.get("type").and_then(Value::as_str) == Some("session")
                    && v.get("id").and_then(Value::as_str) == Some(session_id)
                {
                    return Some(p);
                }
            }
        }
    }
    None
}

pub fn load_chat(session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
    let limit = limit.clamp(1, 50) as usize;
    let offset = offset.max(0) as usize;
    let path = find_session_file(session_id)
        .ok_or_else(|| anyhow!("pi session not found: {session_id}"))?;

    let file = fs::File::open(&path)?;
    let reader = BufReader::new(file);

    let mut msgs: Vec<Message> = Vec::new();
    let mut tool_idx: HashMap<String, (usize, usize)> = HashMap::new();

    for line in reader.lines() {
        let Ok(line) = line else { break };
        let Ok(v) = serde_json::from_str::<Value>(line.trim()) else {
            continue;
        };
        if v.get("type").and_then(Value::as_str) != Some("message") {
            continue;
        }
        let m = v.get("message").unwrap_or(&Value::Null);
        let role = m.get("role").and_then(Value::as_str).unwrap_or("");

        match role {
            "user" => {
                let txt = extract_text(m.get("content"));
                if txt.trim().is_empty() {
                    continue;
                }
                let raw = truncate_string(&txt, 100000);
                let content = truncate_string(&collapse_injected_blocks(&txt), 30000);
                msgs.push(Message {
                    role: "user".into(),
                    content,
                    think_text: String::new(),
                    raw_content: raw,
                    model: String::new(),
                    thinking: false,
                    done: true,
                    queued: false,
                    tools: Vec::new(),
                    annotation_sources: Vec::new(),
                    visible_to_user: true,
                    function_pending: false,
                    agent: String::new(),
                });
            }
            "assistant" => {
                let mut txt = String::new();
                let mut think = String::new();
                let mut tools = Vec::new();
                let model = m.get("model").and_then(Value::as_str).unwrap_or("").to_string();

                if let Some(arr) = m.get("content").and_then(Value::as_array) {
                    for b in arr {
                        match b.get("type").and_then(Value::as_str).unwrap_or("") {
                            "text" => txt.push_str(b.get("text").and_then(Value::as_str).unwrap_or("")),
                            "thinking" => think.push_str(b.get("thinking").and_then(Value::as_str).unwrap_or("")),
                            "toolCall" => {
                                let call_id = b.get("id").and_then(Value::as_str).unwrap_or("").to_string();
                                let name = b.get("name").and_then(Value::as_str).unwrap_or("").to_string();
                                let args = b.get("arguments").cloned().unwrap_or(json!({}));
                                let raw_args = serde_json::value::to_raw_value(&args)?;
                                let ti = tools.len();
                                tools.push(ToolCall {
                                    tool: name,
                                    call_id: call_id.clone(),
                                    status: "completed".into(),
                                    input: raw_args,
                                    output: String::new(),
                                });
                                if !call_id.is_empty() {
                                    tool_idx.insert(call_id, (msgs.len(), ti));
                                }
                            }
                            _ => {}
                        }
                    }
                } else {
                    txt = extract_text(m.get("content"));
                }

                if txt.trim().is_empty() && think.trim().is_empty() && tools.is_empty() {
                    continue;
                }
                let raw = truncate_string(&txt, 100000);
                let content = truncate_string(&collapse_injected_blocks(&txt), 30000);
                msgs.push(Message {
                    role: "assistant".into(),
                    content,
                    think_text: truncate_string(&think, 30000),
                    raw_content: raw,
                    model,
                    thinking: false,
                    done: true,
                    queued: false,
                    tools,
                    annotation_sources: Vec::new(),
                    visible_to_user: true,
                    function_pending: false,
                    agent: String::new(),
                });
            }
            "toolResult" => {
                let call_id = m.get("toolCallId").and_then(Value::as_str).unwrap_or("");
                if let Some(&(mi, ti)) = tool_idx.get(call_id) {
                    if let Some(tc) = msgs.get_mut(mi).and_then(|msg| msg.tools.get_mut(ti)) {
                        let out = extract_text(m.get("content"));
                        tc.output = truncate_string(&out, 4000);
                        if m.get("isError").and_then(Value::as_bool) == Some(true) {
                            tc.status = "error".into();
                        }
                    }
                }
            }
            _ => {}
        }
    }

    let total = msgs.len();
    let end = total.saturating_sub(offset);
    let start = end.saturating_sub(limit);
    Ok(msgs.into_iter().skip(start).take(end - start).collect())
}
