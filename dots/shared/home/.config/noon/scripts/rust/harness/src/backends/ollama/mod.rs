//! Ollama HTTP API backend translation layer (zero extra dependencies; uses `curl`).

use anyhow::{anyhow, Context, Result};
use crate::backends::{Backend, BackendCapabilities};
use crate::common::{
    collapse_injected_blocks, paginate, read_jsonl, resolve_skills, scan_skills_dirs,
    soul_text, spawn_stdin_lines, state_home, take_chars, truncate_string, SessionLocks,
};
use crate::events::{emit_val as emit, error_event, HarnessCommand, Message, Session, Skill};
use futures::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use futures::stream::StreamExt;
use serde_json::{json, Value};
use smol::process::{Command, Stdio};
use std::collections::HashMap;
use std::fs;
use std::io::Write;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{SystemTime, UNIX_EPOCH};

pub struct OllamaBackend;

pub fn capabilities() -> BackendCapabilities {
    BackendCapabilities {
        effort: false,
        mode: false,
        steer: false,
        fork: true,
        image: true,
        open_in_term: false,
    }
}

impl Backend for OllamaBackend {
    fn name(&self) -> &'static str {
        "ollama"
    }

    fn capabilities(&self) -> BackendCapabilities {
        capabilities()
    }

    fn sessions(&self) -> Result<Vec<Session>> {
        list_sessions()
    }

    fn chat(&self, session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
        load_chat(session_id, limit, offset)
    }

    fn skills(&self) -> Result<Vec<Skill>> {
        Ok(scan_skills_dirs(&[]))
    }

    fn run_bridge(&self) -> Result<()> {
        smol::block_on(cmd_bridge())
    }
}

fn ollama_host() -> String {
    let raw = std::env::var("OLLAMA_HOST").unwrap_or_else(|_| "http://127.0.0.1:11434".into());
    let raw = raw.trim().trim_end_matches('/');
    if raw.starts_with("http://") || raw.starts_with("https://") {
        raw.to_string()
    } else {
        format!("http://{raw}")
    }
}

fn sessions_dir() -> PathBuf {
    state_home().join("ollama").join("sessions")
}

fn session_path(sid: &str) -> PathBuf {
    sessions_dir().join(format!("{sid}.jsonl"))
}

fn now_ms() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_millis() as i64)
        .unwrap_or(0)
}

fn new_sid() -> String {
    static SEQ: AtomicU64 = AtomicU64::new(0);
    format!("ollama_{}_{}", now_ms(), SEQ.fetch_add(1, Ordering::Relaxed))
}

fn append_record(sid: &str, rec: &Value) -> Result<()> {
    fs::create_dir_all(sessions_dir())?;
    let mut f = fs::OpenOptions::new()
        .create(true)
        .append(true)
        .open(session_path(sid))?;
    writeln!(f, "{}", serde_json::to_string(rec)?)?;
    Ok(())
}

fn read_records(sid: &str) -> Vec<Value> {
    read_jsonl(&session_path(sid))
}

fn list_sessions() -> Result<Vec<Session>> {
    let dir = sessions_dir();
    if !dir.is_dir() {
        return Ok(Vec::new());
    }
    let mut out = Vec::new();
    for entry in fs::read_dir(dir)?.flatten() {
        let p = entry.path();
        if p.extension().and_then(|e| e.to_str()) != Some("jsonl") {
            continue;
        }
        let sid = p.file_stem().and_then(|s| s.to_str()).unwrap_or("").to_string();
        if sid.is_empty() {
            continue;
        }
        let mut title = String::new();
        let mut created = 0i64;
        let mut updated = 0i64;
        let mut directory = String::new();
        for rec in read_records(&sid) {
            let ts = rec.get("ts").and_then(Value::as_i64).unwrap_or(0);
            if created == 0 && ts > 0 {
                created = ts;
            }
            if ts > updated {
                updated = ts;
            }
            if rec.get("type").and_then(Value::as_str) == Some("meta") {
                if let Some(d) = rec.get("cwd").and_then(Value::as_str) {
                    directory = d.to_string();
                }
                if let Some(t) = rec.get("title").and_then(Value::as_str).filter(|s| !s.is_empty()) {
                    title = t.to_string();
                }
            } else if title.is_empty() && rec.get("role").and_then(Value::as_str) == Some("user") {
                if let Some(c) = rec.get("content").and_then(Value::as_str) {
                    let first = c.trim().lines().next().unwrap_or("");
                    if !first.is_empty() {
                        title = take_chars(first, 80);
                    }
                }
            }
        }
        if title.is_empty() {
            title = sid.clone();
        }
        out.push(Session {
            id: sid,
            title,
            created,
            updated,
            directory: directory.clone(),
            project_id: directory,
        });
    }
    out.sort_by(|a, b| b.updated.cmp(&a.updated));
    Ok(out)
}

fn load_chat(sid: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
    let mut msgs = Vec::new();
    for rec in read_records(sid) {
        let Some(role) = rec.get("role").and_then(Value::as_str) else {
            continue;
        };
        if role != "user" && role != "assistant" {
            continue;
        }
        let text = rec.get("content").and_then(Value::as_str).unwrap_or("");
        let think = rec.get("thinking").and_then(Value::as_str).unwrap_or("");
        if text.trim().is_empty() && think.trim().is_empty() {
            continue;
        }
        msgs.push(Message {
            role: role.to_string(),
            content: truncate_string(&collapse_injected_blocks(text), 30000),
            think_text: truncate_string(think, 30000),
            raw_content: truncate_string(text, 100000),
            model: rec.get("model").and_then(Value::as_str).unwrap_or("").to_string(),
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
    Ok(paginate(msgs, limit, offset))
}

async fn fetch_models() -> Result<Vec<String>> {
    let url = format!("{}/api/tags", ollama_host());
    let out = Command::new("curl")
        .args(["-fsS", "--max-time", "5", &url])
        .output()
        .await
        .context("run curl for ollama /api/tags")?;
    if !out.status.success() {
        return Err(anyhow!(
            "cannot reach Ollama at {} ({})",
            ollama_host(),
            String::from_utf8_lossy(&out.stderr).trim()
        ));
    }
    let v: Value = serde_json::from_slice(&out.stdout).context("parse /api/tags")?;
    Ok(v.get("models")
        .and_then(Value::as_array)
        .map(|arr| {
            arr.iter()
                .filter_map(|m| m.get("name").and_then(Value::as_str).map(str::to_string))
                .collect()
        })
        .unwrap_or_default())
}

fn build_messages(sid: &str) -> Vec<Value> {
    let mut msgs = Vec::new();
    if let Some(body) = soul_text() {
        msgs.push(json!({"role": "system", "content": body}));
    }
    for rec in read_records(sid) {
        let Some(role) = rec.get("role").and_then(Value::as_str) else {
            continue;
        };
        if role == "user" || role == "assistant" {
            let mut m = json!({
                "role": role,
                "content": rec.get("content").and_then(Value::as_str).unwrap_or(""),
            });
            if let Some(imgs) = rec.get("images").filter(|v| v.is_array()) {
                m["images"] = imgs.clone();
            }
            msgs.push(m);
        }
    }
    msgs
}

async fn fetch_model_ctx(model: &str) -> Option<i64> {
    if model.is_empty() {
        return None;
    }
    let url = format!("{}/api/show", ollama_host());
    let body = json!({"name": model}).to_string();
    let out = Command::new("curl")
        .args([
            "-fsS",
            "--max-time",
            "5",
            "-H",
            "Content-Type: application/json",
            "-d",
            &body,
            &url,
        ])
        .output()
        .await
        .ok()?;
    if !out.status.success() {
        return None;
    }
    let v: Value = serde_json::from_slice(&out.stdout).ok()?;
    if let Some(n) = v.get("serving_context_length").and_then(Value::as_i64).filter(|&n| n > 0) {
        return Some(n);
    }
    v.get("model_info")
        .and_then(Value::as_object)
        .and_then(|obj| {
            obj.iter()
                .find(|(k, _)| k.ends_with(".context_length"))
                .and_then(|(_, val)| val.as_i64())
                .filter(|&n| n > 0)
        })
}

struct OllamaBridge {
    models: Mutex<Vec<String>>,
    session_models: Mutex<HashMap<String, String>>,
    ctx_sizes: Mutex<HashMap<String, i64>>,
    cancels: Mutex<HashMap<String, Arc<AtomicBool>>>,
    locks: SessionLocks,
}

impl OllamaBridge {
    fn new() -> Self {
        Self {
            models: Mutex::new(Vec::new()),
            session_models: Mutex::new(HashMap::new()),
            ctx_sizes: Mutex::new(HashMap::new()),
            cancels: Mutex::new(HashMap::new()),
            locks: SessionLocks::new(),
        }
    }

    async fn emit_context(&self, sid: &str, model: &str, used: i64) {
        if model.is_empty() {
            return;
        }
        let cached = self.ctx_sizes.lock().unwrap().get(model).copied();
        let size = match cached {
            Some(n) => n,
            None => match fetch_model_ctx(model).await {
                Some(n) => {
                    self.ctx_sizes.lock().unwrap().insert(model.to_string(), n);
                    n
                }
                None => return,
            },
        };
        if size > 0 {
            emit(json!({
                "type": "context",
                "sessionId": sid,
                "used": used,
                "size": size,
            }));
        }
    }

    async fn refresh_models(&self) -> Vec<String> {
        match fetch_models().await {
            Ok(list) => {
                *self.models.lock().unwrap() = list.clone();
                list
            }
            Err(_) => self.models.lock().unwrap().clone(),
        }
    }

    fn pick_model(&self, sid: &str, requested: &str) -> String {
        if !requested.is_empty() {
            self.session_models
                .lock()
                .unwrap()
                .insert(sid.to_string(), requested.to_string());
            return requested.to_string();
        }
        if let Some(m) = self.session_models.lock().unwrap().get(sid) {
            if !m.is_empty() {
                return m.clone();
            }
        }
        self.models.lock().unwrap().first().cloned().unwrap_or_default()
    }

    fn lock_for(&self, sid: &str) -> Arc<futures::lock::Mutex<()>> {
        self.locks.lock_for(sid)
    }

    async fn handle_command(&self, cmd: HarnessCommand) {
        match cmd {
            HarnessCommand::List { .. } => {
                let items: Vec<Value> = list_sessions()
                    .unwrap_or_default()
                    .into_iter()
                    .map(|s| {
                        json!({
                            "sessionId": s.id,
                            "cwd": s.directory,
                            "title": s.title,
                            "updatedAt": s.updated.to_string(),
                        })
                    })
                    .collect();
                emit(json!({"type": "sessions", "sessions": items}));
            }
            HarnessCommand::New { cwd, model, .. } => {
                let sid = new_sid();
                let models = self.refresh_models().await;
                let chosen = self.pick_model(&sid, &model);
                let _ = append_record(
                    &sid,
                    &json!({
                        "type": "meta",
                        "cwd": crate::common::cwd_of(&cwd),
                        "model": chosen,
                        "ts": now_ms(),
                    }),
                );
                emit(json!({
                    "type": "session",
                    "sessionId": sid,
                    "models": models,
                    "model": chosen,
                    "modes": ["chat"],
                    "mode": "chat",
                    "efforts": [],
                    "effort": "",
                }));
                self.emit_context(&sid, &chosen, 0).await;
            }
            HarnessCommand::Send {
                session_id,
                cwd,
                text,
                attachments,
                model,
                skill,
                ..
            } => {
                let resolved = resolve_skills(&skill, &text);
                self.do_send(&session_id, &cwd, &resolved, &attachments, &model)
                    .await;
            }
            HarnessCommand::Model {
                session_id, model, ..
            } => {
                if !session_id.is_empty() && !model.is_empty() {
                    self.session_models
                        .lock()
                        .unwrap()
                        .insert(session_id.clone(), model.clone());
                    emit(json!({"type": "model", "sessionId": session_id, "model": model}));
                    self.emit_context(&session_id, &model, 0).await;
                }
            }
            HarnessCommand::Mode {
                session_id, mode, ..
            } => {
                emit(json!({"type": "mode", "sessionId": session_id, "mode": mode}));
            }
            HarnessCommand::Cancel { session_id } => {
                if let Some(flag) = self.cancels.lock().unwrap().get(&session_id) {
                    flag.store(true, Ordering::Relaxed);
                }
            }
            HarnessCommand::Delete { session_id } => {
                let _ = fs::remove_file(session_path(&session_id));
                emit(json!({"type": "session.status", "sessionId": session_id, "properties": {"status": {"type": "deleted"}}}));
            }
            HarnessCommand::Close { session_id } => {
                emit(json!({"type": "session.status", "sessionId": session_id, "properties": {"status": {"type": "closed"}}}));
            }
            HarnessCommand::Fork { session_id, .. } => {
                let src = session_path(&session_id);
                let dst_id = new_sid();
                match fs::copy(&src, session_path(&dst_id)) {
                    Ok(_) => emit(json!({"type": "session.forked", "sessionId": dst_id})),
                    Err(e) => emit(error_event(format!("ollama fork failed: {e}"))),
                }
            }
            HarnessCommand::Sync { session_id, .. } => {
                let models = self.refresh_models().await;
                let cur = if !session_id.is_empty() {
                    self.pick_model(&session_id, "")
                } else {
                    models.first().cloned().unwrap_or_default()
                };
                emit(json!({"type": "models", "sessionId": session_id, "models": models}));
                if !cur.is_empty() {
                    emit(json!({"type": "model", "sessionId": session_id, "model": cur}));
                }
                emit(json!({"type": "efforts", "sessionId": session_id, "efforts": [], "effort": ""}));
                emit(json!({"type": "mode", "sessionId": session_id, "mode": "chat", "modes": ["chat"]}));
                if !cur.is_empty() {
                    self.emit_context(&session_id, &cur, 0).await;
                }
            }
            HarnessCommand::Skills => {
                let list = smol::unblock(|| scan_skills_dirs(&[])).await;
                emit(json!({"type": "skills", "skills": list}));
            }
            HarnessCommand::Chat {
                session_id,
                limit,
                offset,
                tag,
            } => {
                let sid = session_id.clone();
                let lim = limit.unwrap_or(10);
                let off = offset.unwrap_or(0);
                match smol::unblock(move || load_chat(&sid, lim, off)).await {
                    Ok(messages) => emit(json!({
                        "type": "chat",
                        "sessionId": session_id,
                        "tag": tag,
                        "messages": messages,
                    })),
                    Err(e) => emit(json!({
                        "type": "chat",
                        "sessionId": session_id,
                        "tag": tag,
                        "messages": [],
                        "error": e.to_string(),
                    })),
                }
            }
            HarnessCommand::Effort { .. }
            | HarnessCommand::Backend { .. }
            | HarnessCommand::Steer { .. }
            | HarnessCommand::Reply { .. }
            | HarnessCommand::Elicit { .. } => {}
        }
    }

    async fn do_send(&self, sid: &str, cwd: &str, text: &str, attachments: &[String], model_req: &str) {
        if sid.is_empty() || (text.is_empty() && attachments.is_empty()) {
            emit(error_event("send needs sessionId, text, or attachments"));
            return;
        }
        let lock = self.lock_for(sid);
        let _guard = lock.lock().await;

        let mut model = self.pick_model(sid, model_req);
        if model.is_empty() {
            let list = self.refresh_models().await;
            model = list.first().cloned().unwrap_or_default();
        }
        if model.is_empty() {
            emit(error_event(format!(
                "no Ollama models found at {} (is Ollama running?)",
                ollama_host()
            )));
            return;
        }

        let imgs: Vec<String> = crate::attachments::pi_attachments(attachments, &crate::common::cwd_of(cwd))
            .map(|(blocks, _)| {
                blocks
                    .into_iter()
                    .filter_map(|b| b.get("data").and_then(Value::as_str).map(str::to_string))
                    .collect()
            })
            .unwrap_or_default();
        let mut user_rec = json!({"role": "user", "content": text, "ts": now_ms()});
        if !imgs.is_empty() {
            user_rec["images"] = json!(imgs);
        }
        if !session_path(sid).exists() {
            let _ = append_record(
                sid,
                &json!({"type": "meta", "cwd": crate::common::cwd_of(cwd), "model": model, "ts": now_ms()}),
            );
        }
        let _ = append_record(sid, &user_rec);

        emit(json!({
            "type": "message.updated",
            "properties": {"info": {"role": "user", "id": "ollama-user"}},
        }));
        emit(json!({"type": "session.status", "properties": {"status": {"type": "busy"}}}));

        let cancel = Arc::new(AtomicBool::new(false));
        self.cancels.lock().unwrap().insert(sid.to_string(), cancel.clone());

        let payload = json!({
            "model": model,
            "messages": build_messages(sid),
            "stream": true,
        });
        let url = format!("{}/api/chat", ollama_host());
        let mut child = match Command::new("curl")
            .args([
                "-sSN",
                "-H",
                "Content-Type: application/json",
                "--data-binary",
                "@-",
                &url,
            ])
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .kill_on_drop(true)
            .spawn()
        {
            Ok(c) => c,
            Err(e) => {
                self.cancels.lock().unwrap().remove(sid);
                emit(json!({"type": "session.status", "properties": {"status": {"type": "idle"}}}));
                emit(error_event(format!("spawn curl: {e}")));
                return;
            }
        };

        if let Some(mut stdin) = child.stdin.take() {
            let body = serde_json::to_vec(&payload).unwrap_or_default();
            let _ = stdin.write_all(&body).await;
            let _ = stdin.close().await;
        }

        let mut full_text = String::new();
        let mut full_think = String::new();
        let mut input_tokens = 0i64;
        let mut output_tokens = 0i64;
        let mut api_error: Option<String> = None;

        if let Some(stdout) = child.stdout.take() {
            let mut lines = BufReader::new(stdout).lines();
            while let Some(Ok(line)) = lines.next().await {
                if cancel.load(Ordering::Relaxed) {
                    let _ = child.kill();
                    break;
                }
                let Ok(v) = serde_json::from_str::<Value>(line.trim()) else {
                    continue;
                };
                if let Some(err) = v.get("error").and_then(Value::as_str) {
                    api_error = Some(err.to_string());
                    break;
                }
                if let Some(msg) = v.get("message") {
                    if let Some(t) = msg.get("thinking").and_then(Value::as_str).filter(|s| !s.is_empty()) {
                        full_think.push_str(t);
                        emit(json!({
                            "type": "message.part.updated",
                            "properties": {"part": {"type": "reasoning", "messageID": "ollama-assistant", "text": t}},
                        }));
                    }
                    if let Some(c) = msg.get("content").and_then(Value::as_str).filter(|s| !s.is_empty()) {
                        full_text.push_str(c);
                        emit(json!({
                            "type": "message.part.updated",
                            "properties": {"part": {"type": "text", "messageID": "ollama-assistant", "text": c}},
                        }));
                    }
                }
                if v.get("done").and_then(Value::as_bool) == Some(true) {
                    input_tokens = v.get("prompt_eval_count").and_then(Value::as_i64).unwrap_or(0);
                    output_tokens = v.get("eval_count").and_then(Value::as_i64).unwrap_or(0);
                }
            }
        }

        let _ = child.status().await;
        self.cancels.lock().unwrap().remove(sid);

        if let Some(err) = api_error {
            emit(json!({"type": "session.status", "properties": {"status": {"type": "idle"}}}));
            emit(error_event(format!("ollama: {err}")));
            return;
        }

        if !full_text.is_empty() || !full_think.is_empty() {
            let _ = append_record(
                sid,
                &json!({
                    "role": "assistant",
                    "content": full_text,
                    "thinking": full_think,
                    "model": model,
                    "ts": now_ms(),
                }),
            );
        }

        emit(json!({"type": "session.status", "properties": {"status": {"type": "idle"}}}));
        if input_tokens > 0 || output_tokens > 0 {
            let total = input_tokens + output_tokens;
            emit(json!({
                "type": "usage",
                "sessionId": sid,
                "input": input_tokens,
                "output": output_tokens,
                "total": total,
            }));
            self.emit_context(sid, &model, total).await;
        }
        emit(json!({
            "type": "prompt-done",
            "stopReason": if cancel.load(Ordering::Relaxed) { "cancelled" } else { "end_turn" },
        }));
    }
}

async fn cmd_bridge() -> Result<()> {
    let bridge = Arc::new(OllamaBridge::new());
    let _ = bridge.refresh_models().await;
    emit(json!({"type": "ready", "capabilities": capabilities()}));

    let mut cmd_rx = spawn_stdin_lines();

    while let Some(line) = cmd_rx.next().await {
        let line = line.trim();
        if line.is_empty() {
            continue;
        }
        match serde_json::from_str::<HarnessCommand>(line) {
            Ok(cmd) => {
                let b = bridge.clone();
                smol::spawn(async move {
                    b.handle_command(cmd).await;
                })
                .detach();
            }
            Err(e) => emit(error_event(format!("invalid command: {e}"))),
        }
    }
    Ok(())
}
