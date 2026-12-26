//! Pi RPC stdio bridge: spawns `pi --mode rpc` and translates its JSONL
//! protocol into the normalized NDJSON event stream consumed by Noon.

use anyhow::{anyhow, Context, Result};
use crate::common::{resolve_skills, soul_preamble, spawn_stdin_lines, truncate_string};
use crate::events::{emit_val as emit, error_event, HarnessCommand, ReqId};
use futures::channel::{mpsc, oneshot};
use futures::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use futures::stream::StreamExt;
use serde_json::{json, Value};
use smol::process::{Command, Stdio};
use std::collections::HashMap;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

const DEFAULT_TIMEOUT: Duration = Duration::from_secs(30);
const PROMPT_TIMEOUT: Duration = Duration::from_secs(600);

fn model_label(m: &Value) -> String {
    let id = m.get("id").and_then(Value::as_str).unwrap_or("");
    let provider = m.get("provider").and_then(Value::as_str).unwrap_or("");
    if !provider.is_empty() && !id.is_empty() {
        format!("{provider}/{id}")
    } else {
        id.to_string()
    }
}

fn result_text(v: Option<&Value>) -> String {
    let Some(v) = v else { return String::new() };
    let text = super::history::extract_text(v.get("content"));
    if !text.is_empty() {
        return truncate_string(&text, 4000);
    }
    if let Some(s) = v.as_str() {
        return truncate_string(s, 4000);
    }
    truncate_string(&v.to_string(), 4000)
}

struct PiBridge {
    write_tx: mpsc::UnboundedSender<String>,
    exited: AtomicBool,
    next_id: AtomicU64,
    pending: Mutex<HashMap<String, oneshot::Sender<Value>>>,
    settled_waiter: Mutex<Option<oneshot::Sender<()>>>,
    current_sid: Mutex<String>,
    models: Mutex<Vec<Value>>,
    last_usage: Mutex<Option<Value>>,
    pending_ui: Mutex<HashMap<String, String>>,
    soul_pending: Mutex<std::collections::HashSet<String>>,
    prompt_lock: Arc<futures::lock::Mutex<()>>,
}

impl PiBridge {
    fn new(write_tx: mpsc::UnboundedSender<String>) -> Self {
        Self {
            write_tx,
            exited: AtomicBool::new(false),
            next_id: AtomicU64::new(0),
            pending: Mutex::new(HashMap::new()),
            settled_waiter: Mutex::new(None),
            current_sid: Mutex::new(String::new()),
            models: Mutex::new(Vec::new()),
            last_usage: Mutex::new(None),
            pending_ui: Mutex::new(HashMap::new()),
            soul_pending: Mutex::new(std::collections::HashSet::new()),
            prompt_lock: Arc::new(futures::lock::Mutex::new(())),
        }
    }

    fn send_raw(&self, msg: &Value) -> Result<()> {
        if self.exited.load(Ordering::Relaxed) {
            return Err(anyhow!("pi process exited"));
        }
        let mut line = serde_json::to_string(msg)?;
        line.push('\n');
        self.write_tx
            .unbounded_send(line)
            .map_err(|_| anyhow!("pi process exited"))
    }

    async fn call(&self, mut cmd: Value, timeout: Duration) -> Result<Value> {
        let id = format!("req-{}", self.next_id.fetch_add(1, Ordering::Relaxed) + 1);
        let (tx, rx) = oneshot::channel();
        self.pending.lock().unwrap().insert(id.clone(), tx);
        cmd["id"] = json!(id);
        let name = cmd.get("type").and_then(Value::as_str).unwrap_or("").to_string();
        if let Err(e) = self.send_raw(&cmd) {
            self.pending.lock().unwrap().remove(&id);
            return Err(e);
        }

        let wait = Box::pin(async {
            match rx.await {
                Ok(resp) => {
                    if resp.get("success").and_then(Value::as_bool) == Some(false) {
                        let msg = resp.get("error").and_then(Value::as_str).unwrap_or("error");
                        Err(anyhow!("pi {name}: {msg}"))
                    } else {
                        Ok(resp.get("data").cloned().unwrap_or(Value::Null))
                    }
                }
                Err(_) => Err(anyhow!("pi {name}: process exited")),
            }
        });
        let timer = Box::pin(smol::Timer::after(timeout));
        let out = match futures::future::select(wait, timer).await {
            futures::future::Either::Left((res, _)) => res,
            futures::future::Either::Right((_, _)) => {
                self.pending.lock().unwrap().remove(&id);
                Err(anyhow!("pi {name}: timeout"))
            }
        };
        out
    }

    fn wake_settled(&self) {
        if let Some(tx) = self.settled_waiter.lock().unwrap().take() {
            let _ = tx.send(());
        }
    }

    fn on_child_exit(&self, message: String) {
        self.exited.store(true, Ordering::Relaxed);
        for (_, tx) in self.pending.lock().unwrap().drain() {
            let _ = tx.send(json!({"success": false, "error": "pi process exited"}));
        }
        self.wake_settled();
        emit(json!({"type": "agent.exited", "message": message}));
    }

    fn handle_line(&self, line: &str) {
        let line = line.trim_end_matches('\r');
        if line.is_empty() {
            return;
        }
        let Ok(v) = serde_json::from_str::<Value>(line) else {
            return;
        };
        let ty = v.get("type").and_then(Value::as_str).unwrap_or("");
        if ty == "response" {
            if let Some(id) = v.get("id").and_then(Value::as_str) {
                if let Some(tx) = self.pending.lock().unwrap().remove(id) {
                    let _ = tx.send(v);
                }
            }
            return;
        }
        let sid = self.current_sid.lock().unwrap().clone();
        match ty {
            "message_start" => {
                let m = v.get("message").unwrap_or(&Value::Null);
                if m.get("role").and_then(Value::as_str) == Some("user") {
                    emit(json!({
                        "type": "message.updated",
                        "properties": {"info": {"role": "user", "id": "pi-user"}},
                    }));
                }
            }
            "message_update" => {
                if let Some(u) = v.get("usage").filter(|u| u.is_object()) {
                    *self.last_usage.lock().unwrap() = Some(u.clone());
                }
                let ev = v.get("assistantMessageEvent").unwrap_or(&Value::Null);
                match ev.get("type").and_then(Value::as_str).unwrap_or("") {
                    "text_delta" => {
                        if let Some(d) = ev.get("delta").and_then(Value::as_str).filter(|s| !s.is_empty()) {
                            emit(json!({
                                "type": "message.part.updated",
                                "properties": {"part": {"type": "text", "messageID": "pi-assistant", "text": d}},
                            }));
                        }
                    }
                    "thinking_delta" => {
                        if let Some(d) = ev.get("delta").and_then(Value::as_str).filter(|s| !s.is_empty()) {
                            emit(json!({
                                "type": "message.part.updated",
                                "properties": {"part": {"type": "reasoning", "messageID": "pi-assistant", "text": d}},
                            }));
                        }
                    }
                    _ => {}
                }
            }
            "message_end" => {
                if let Some(u) = v
                    .get("message")
                    .and_then(|m| m.get("usage"))
                    .filter(|u| u.is_object())
                {
                    *self.last_usage.lock().unwrap() = Some(u.clone());
                }
            }
            "tool_execution_start" => {
                emit(json!({
                    "type": "message.part.updated",
                    "properties": {"part": {
                        "type": "tool",
                        "tool": v.get("toolName").and_then(Value::as_str).unwrap_or(""),
                        "callID": v.get("toolCallId").and_then(Value::as_str).unwrap_or(""),
                        "messageID": "pi-assistant",
                        "kind": "",
                        "locations": Value::Null,
                        "state": {"status": "pending", "input": v.get("args").cloned().unwrap_or(Value::Null)},
                    }},
                }));
            }
            "tool_execution_update" => {
                emit(json!({
                    "type": "message.part.updated",
                    "properties": {"part": {
                        "type": "tool",
                        "tool": v.get("toolName").and_then(Value::as_str).unwrap_or(""),
                        "callID": v.get("toolCallId").and_then(Value::as_str).unwrap_or(""),
                        "messageID": "pi-assistant",
                        "kind": "",
                        "locations": Value::Null,
                        "state": {"status": "running", "output": result_text(v.get("partialResult"))},
                    }},
                }));
            }
            "tool_execution_end" => {
                let status = if v.get("isError").and_then(Value::as_bool) == Some(true) {
                    "error"
                } else {
                    "completed"
                };
                emit(json!({
                    "type": "message.part.updated",
                    "properties": {"part": {
                        "type": "tool",
                        "tool": v.get("toolName").and_then(Value::as_str).unwrap_or(""),
                        "callID": v.get("toolCallId").and_then(Value::as_str).unwrap_or(""),
                        "messageID": "pi-assistant",
                        "kind": "",
                        "locations": Value::Null,
                        "state": {"status": status, "output": result_text(v.get("result"))},
                    }},
                }));
            }
            "compaction_start" => {
                emit(json!({"type": "compaction", "sessionId": sid, "phase": "start", "text": ""}));
            }
            "compaction_end" => {
                let text = v
                    .get("result")
                    .and_then(|r| r.get("summary"))
                    .and_then(Value::as_str)
                    .unwrap_or("");
                emit(json!({"type": "compaction", "sessionId": sid, "phase": "summary", "text": text}));
            }
            "session_info_changed" => {
                if let Some(title) = v.get("name").and_then(Value::as_str).filter(|s| !s.is_empty()) {
                    emit(json!({"type": "session.info", "sessionId": sid, "title": title}));
                }
            }
            "extension_ui_request" => self.on_ui_request(&sid, &v),
            "agent_settled" => self.wake_settled(),
            _ => {}
        }
    }

    fn on_ui_request(&self, sid: &str, v: &Value) {
        let Some(id) = v.get("id").and_then(Value::as_str) else {
            return;
        };
        let method = v.get("method").and_then(Value::as_str).unwrap_or("");
        match method {
            "confirm" => {
                self.pending_ui.lock().unwrap().insert(id.to_string(), "confirm".into());
                let title = v.get("title").and_then(Value::as_str).unwrap_or("Confirm");
                emit(json!({
                    "type": "permission.asked",
                    "properties": {
                        "id": id,
                        "sessionID": sid,
                        "tool": {"messageID": "", "callID": id, "title": title},
                        "options": [
                            {"optionId": "allow", "name": "Allow", "kind": "allow_once"},
                            {"optionId": "deny", "name": "Deny", "kind": "reject_once"},
                        ],
                    },
                }));
            }
            "input" => {
                self.pending_ui.lock().unwrap().insert(id.to_string(), "input".into());
                emit(json!({
                    "type": "elicitation",
                    "reqId": id,
                    "sessionId": sid,
                    "message": v.get("title").cloned().unwrap_or(Value::Null),
                    "schema": {"type": "object", "properties": {"value": {"type": "string"}}},
                }));
            }
            _ => {
                // Never stall Pi on unsupported dialog/editor requests.
                let _ = self.send_raw(&json!({
                    "type": "extension_ui_response",
                    "id": id,
                    "cancelled": true,
                }));
            }
        }
    }

    async fn refresh_meta(&self) -> (Vec<String>, HashMap<String, String>, String, Vec<String>, String) {
        let state = self.call(json!({"type": "get_state"}), DEFAULT_TIMEOUT).await.ok();
        let avail_models = self
            .call(json!({"type": "get_available_models"}), DEFAULT_TIMEOUT)
            .await
            .ok();
        let avail_levels = self
            .call(json!({"type": "get_available_thinking_levels"}), DEFAULT_TIMEOUT)
            .await
            .ok();

        let mut model_names = Vec::new();
        let mut display_names = HashMap::new();
        if let Some(arr) = avail_models
            .as_ref()
            .and_then(|d| d.get("models"))
            .and_then(Value::as_array)
        {
            *self.models.lock().unwrap() = arr.clone();
            for m in arr {
                let label = model_label(m);
                if label.is_empty() {
                    continue;
                }
                model_names.push(label.clone());
                if let Some(name) = m.get("name").and_then(Value::as_str).filter(|s| !s.is_empty()) {
                    display_names.insert(label, name.to_string());
                }
            }
        }
        let mut cur_model = String::new();
        let mut cur_effort = String::new();
        if let Some(st) = &state {
            if let Some(id) = st.get("sessionId").and_then(Value::as_str) {
                *self.current_sid.lock().unwrap() = id.to_string();
            }
            if let Some(m) = st.get("model") {
                cur_model = model_label(m);
                if !cur_model.is_empty() {
                    if let Some(name) = m.get("name").and_then(Value::as_str).filter(|s| !s.is_empty()) {
                        display_names.entry(cur_model.clone()).or_insert_with(|| name.to_string());
                    }
                }
            }
            cur_effort = st.get("thinkingLevel").and_then(Value::as_str).unwrap_or("").to_string();
        }
        let efforts = avail_levels
            .and_then(|d| d.get("levels").and_then(Value::as_array).cloned())
            .map(|a| a.iter().filter_map(|v| v.as_str().map(str::to_string)).collect())
            .unwrap_or_default();
        (model_names, display_names, cur_model, efforts, cur_effort)
    }

    async fn emit_session_stats(&self, sid: &str, emit_usage_if_absent: bool) {
        let Ok(stats) = self
            .call(json!({"type": "get_session_stats"}), DEFAULT_TIMEOUT)
            .await
        else {
            return;
        };
        if let Some(cu) = stats.get("contextUsage").filter(|v| v.is_object()) {
            let size = cu.get("contextWindow").and_then(Value::as_i64).unwrap_or(0);
            let used = cu.get("tokens").and_then(Value::as_i64).unwrap_or(0);
            if size > 0 {
                let mut ev = json!({
                    "type": "context",
                    "sessionId": sid,
                    "used": used,
                    "size": size,
                });
                if let Some(cost) = stats.get("cost").and_then(Value::as_f64) {
                    ev["cost"] = json!({"amount": cost, "currency": "USD"});
                }
                emit(ev);
            }
        }
        if emit_usage_if_absent {
            if let Some(t) = stats.get("tokens").filter(|v| v.is_object()) {
                let total = t.get("total").and_then(Value::as_i64).unwrap_or(0);
                if total > 0 {
                    emit(json!({
                        "type": "usage",
                        "sessionId": sid,
                        "input": t.get("input").and_then(Value::as_i64).unwrap_or(0),
                        "output": t.get("output").and_then(Value::as_i64).unwrap_or(0),
                        "total": total,
                    }));
                }
            }
        }
    }

    async fn ensure_session(&self, sid: &str) -> Result<()> {
        if sid.is_empty() || *self.current_sid.lock().unwrap() == sid {
            return Ok(());
        }
        let path = super::history::find_session_file(sid)
            .ok_or_else(|| anyhow!("pi session not found: {sid}"))?;
        self.call(
            json!({"type": "switch_session", "sessionPath": path.to_string_lossy()}),
            DEFAULT_TIMEOUT,
        )
        .await?;
        *self.current_sid.lock().unwrap() = sid.to_string();
        Ok(())
    }

    fn split_model(&self, spec: &str) -> Option<(String, String)> {
        if let Some((p, id)) = spec.split_once('/') {
            if !p.is_empty() && !id.is_empty() {
                return Some((p.to_string(), id.to_string()));
            }
        }
        let models = self.models.lock().unwrap();
        for m in models.iter() {
            let id = m.get("id").and_then(Value::as_str).unwrap_or("");
            let provider = m.get("provider").and_then(Value::as_str).unwrap_or("");
            if id == spec && !provider.is_empty() {
                return Some((provider.to_string(), id.to_string()));
            }
        }
        None
    }

    async fn apply_model(&self, sid: &str, model: &str) -> Result<()> {
        let Some((provider, model_id)) = self.split_model(model) else {
            return Err(anyhow!("unknown pi model: {model}"));
        };
        let res = self
            .call(
                json!({"type": "set_model", "provider": provider, "modelId": model_id}),
                DEFAULT_TIMEOUT,
            )
            .await?;
        emit(json!({"type": "model", "sessionId": sid, "model": model_label(&res)}));
        if let Ok(levels) = self
            .call(json!({"type": "get_available_thinking_levels"}), DEFAULT_TIMEOUT)
            .await
        {
            let list: Vec<String> = levels
                .get("levels")
                .and_then(Value::as_array)
                .map(|a| a.iter().filter_map(|v| v.as_str().map(str::to_string)).collect())
                .unwrap_or_default();
            emit(json!({"type": "efforts", "sessionId": sid, "efforts": list, "effort": ""}));
        }
        Ok(())
    }

    async fn handle_command(&self, cmd: HarnessCommand) {
        match cmd {
            HarnessCommand::List { cwd } => {
                let all = super::history::list_sessions().unwrap_or_default();
                let filtered: Vec<_> = if cwd.is_empty() {
                    all
                } else {
                    let norm = cwd.strip_prefix("file://").unwrap_or(&cwd);
                    let m: Vec<_> = all.iter().filter(|s| s.directory == norm).cloned().collect();
                    if m.is_empty() { all } else { m }
                };
                let items: Vec<Value> = filtered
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
            HarnessCommand::New { model, effort, .. } => {
                if let Err(e) = self.call(json!({"type": "new_session"}), DEFAULT_TIMEOUT).await {
                    emit(error_event(e.to_string()));
                    return;
                }
                let sid = self
                    .call(json!({"type": "get_state"}), DEFAULT_TIMEOUT)
                    .await
                    .ok()
                    .and_then(|d| d.get("sessionId").and_then(Value::as_str).map(str::to_string))
                    .unwrap_or_default();
                if !model.is_empty() {
                    let _ = self.apply_model(&sid, &model).await;
                }
                if !effort.is_empty() {
                    let _ = self
                        .call(json!({"type": "set_thinking_level", "level": effort}), DEFAULT_TIMEOUT)
                        .await;
                }
                let (models, model_names, cur_model, efforts, cur_effort) = self.refresh_meta().await;
                let final_sid = self.current_sid.lock().unwrap().clone();
                self.soul_pending.lock().unwrap().insert(final_sid.clone());
                let mut ev = json!({
                    "type": "session",
                    "sessionId": final_sid,
                    "models": models,
                    "model": cur_model,
                    "modes": ["build"],
                    "mode": "build",
                    "efforts": efforts,
                    "effort": cur_effort,
                });
                if !model_names.is_empty() {
                    ev["modelNames"] = json!(model_names);
                }
                emit(ev);
                self.emit_session_stats(&final_sid, false).await;
            }
            HarnessCommand::Send {
                session_id,
                cwd,
                text,
                attachments,
                model,
                effort,
                skill,
                ..
            } => {
                let text = resolve_skills(&skill, &text);
                if session_id.is_empty() || (text.is_empty() && attachments.is_empty()) {
                    emit(error_event("send needs sessionId, text, or attachments"));
                    return;
                }
                let _guard = self.prompt_lock.lock().await;
                if let Err(e) = self.ensure_session(&session_id).await {
                    emit(error_event(e.to_string()));
                    return;
                }
                if !model.is_empty() {
                    if let Err(e) = self.apply_model(&session_id, &model).await {
                        emit(error_event(e.to_string()));
                    }
                }
                if !effort.is_empty() {
                    let _ = self
                        .call(json!({"type": "set_thinking_level", "level": effort}), DEFAULT_TIMEOUT)
                        .await;
                }

                let message = if self.soul_pending.lock().unwrap().remove(&session_id) {
                    soul_preamble(&text)
                } else {
                    text
                };
                let (images, _others) = match crate::attachments::pi_attachments(
                    &attachments,
                    &crate::common::cwd_of(&cwd),
                ) {
                    Ok(res) => res,
                    Err(e) => {
                        emit(error_event(e.to_string()));
                        return;
                    }
                };

                *self.last_usage.lock().unwrap() = None;
                let (tx, rx) = oneshot::channel();
                *self.settled_waiter.lock().unwrap() = Some(tx);

                let mut cmd = json!({"type": "prompt", "message": message});
                if !images.is_empty() {
                    cmd["images"] = Value::Array(images);
                }

                emit(json!({"type": "session.status", "properties": {"status": {"type": "busy"}}}));
                let res = self.call(cmd, DEFAULT_TIMEOUT).await;
                match res {
                    Ok(data) => {
                        if data.get("disposition").and_then(Value::as_str) != Some("handled") {
                            let wait = Box::pin(async {
                                let _ = rx.await;
                            });
                            let timer = Box::pin(smol::Timer::after(PROMPT_TIMEOUT));
                            let _ = futures::future::select(wait, timer).await;
                        } else {
                            self.settled_waiter.lock().unwrap().take();
                        }
                    }
                    Err(e) => {
                        self.settled_waiter.lock().unwrap().take();
                        emit(json!({"type": "session.status", "properties": {"status": {"type": "idle"}}}));
                        emit(error_event(e.to_string()));
                        return;
                    }
                }
                emit(json!({"type": "session.status", "properties": {"status": {"type": "idle"}}}));
                let had_usage = if let Some(u) = self.last_usage.lock().unwrap().take() {
                    emit(json!({
                        "type": "usage",
                        "sessionId": session_id,
                        "input": u.get("input").and_then(Value::as_i64).unwrap_or(0),
                        "output": u.get("output").and_then(Value::as_i64).unwrap_or(0),
                        "total": u.get("totalTokens").and_then(Value::as_i64).unwrap_or(0),
                    }));
                    true
                } else {
                    false
                };
                self.emit_session_stats(&session_id, !had_usage).await;
                emit(json!({"type": "prompt-done", "stopReason": "end_turn"}));
            }
            HarnessCommand::Steer { text, session_id, .. } => {
                if text.is_empty() {
                    emit(error_event("steer needs text"));
                    return;
                }
                match self.call(json!({"type": "steer", "message": text}), DEFAULT_TIMEOUT).await {
                    Ok(res) => emit(json!({
                        "type": "steer.result",
                        "sessionId": session_id,
                        "outcome": res.get("disposition").and_then(Value::as_str).unwrap_or("queued"),
                        "reason": "",
                    })),
                    Err(e) => emit(error_event(e.to_string())),
                }
            }
            HarnessCommand::Cancel { .. } => {
                let _ = self.call(json!({"type": "abort"}), DEFAULT_TIMEOUT).await;
            }
            HarnessCommand::Model { session_id, model, .. } => {
                if session_id.is_empty() || model.is_empty() {
                    return;
                }
                if let Err(e) = self.ensure_session(&session_id).await {
                    emit(error_event(e.to_string()));
                    return;
                }
                if let Err(e) = self.apply_model(&session_id, &model).await {
                    emit(error_event(e.to_string()));
                } else {
                    self.emit_session_stats(&session_id, false).await;
                }
            }
            HarnessCommand::Effort { session_id, effort, .. } => {
                if effort.is_empty() {
                    return;
                }
                if !session_id.is_empty() {
                    if let Err(e) = self.ensure_session(&session_id).await {
                        emit(error_event(e.to_string()));
                        return;
                    }
                }
                if let Err(e) = self
                    .call(json!({"type": "set_thinking_level", "level": effort}), DEFAULT_TIMEOUT)
                    .await
                {
                    emit(error_event(e.to_string()));
                    return;
                }
                let (_, _, _, efforts, cur_effort) = self.refresh_meta().await;
                emit(json!({"type": "efforts", "sessionId": session_id, "efforts": efforts, "effort": cur_effort}));
            }
            HarnessCommand::Mode { session_id, mode, .. } => {
                emit(json!({"type": "mode", "sessionId": session_id, "mode": mode}));
            }
            HarnessCommand::Fork { session_id, .. } => {
                if let Err(e) = self.ensure_session(&session_id).await {
                    emit(error_event(e.to_string()));
                    return;
                }
                if let Err(e) = self.call(json!({"type": "clone"}), DEFAULT_TIMEOUT).await {
                    emit(error_event(e.to_string()));
                    return;
                }
                let new_id = self
                    .call(json!({"type": "get_state"}), DEFAULT_TIMEOUT)
                    .await
                    .ok()
                    .and_then(|d| d.get("sessionId").and_then(Value::as_str).map(str::to_string))
                    .unwrap_or_default();
                *self.current_sid.lock().unwrap() = new_id.clone();
                emit(json!({"type": "session.forked", "sessionId": new_id}));
            }
            HarnessCommand::Delete { session_id } => {
                if let Some(p) = super::history::find_session_file(&session_id) {
                    let _ = std::fs::remove_file(p);
                }
                emit(json!({"type": "session.status", "sessionId": session_id, "properties": {"status": {"type": "deleted"}}}));
            }
            HarnessCommand::Close { session_id } => {
                emit(json!({"type": "session.status", "sessionId": session_id, "properties": {"status": {"type": "closed"}}}));
            }
            HarnessCommand::Sync { session_id, .. } => {
                if !session_id.is_empty() {
                    if let Err(e) = self.ensure_session(&session_id).await {
                        emit(error_event(e.to_string()));
                        return;
                    }
                }
                let (models, model_names, cur_model, efforts, cur_effort) = self.refresh_meta().await;
                let sid = self.current_sid.lock().unwrap().clone();
                let mut ev = json!({"type": "models", "sessionId": sid, "models": models});
                if !model_names.is_empty() {
                    ev["modelNames"] = json!(model_names);
                }
                emit(ev);
                if !cur_model.is_empty() {
                    emit(json!({"type": "model", "sessionId": sid, "model": cur_model}));
                }
                emit(json!({"type": "efforts", "sessionId": sid, "efforts": efforts, "effort": cur_effort}));
                emit(json!({"type": "mode", "sessionId": sid, "mode": "build", "modes": ["build"]}));
                self.emit_session_stats(&sid, true).await;
            }
            HarnessCommand::Reply { req_id, approved, .. } => {
                let key = req_id.key();
                if self.pending_ui.lock().unwrap().remove(&key).is_some() {
                    let _ = self.send_raw(&json!({
                        "type": "extension_ui_response",
                        "id": key,
                        "confirmed": approved,
                    }));
                }
            }
            HarnessCommand::Elicit { req_id, accepted, content } => {
                self.reply_elicit(&req_id, accepted, &content);
            }
            HarnessCommand::Skills => {
                let list = smol::unblock(super::config::list_skills).await;
                emit(json!({"type": "skills", "skills": list}));
            }
            HarnessCommand::Backend { .. } => {}
            HarnessCommand::Chat {
                session_id,
                limit,
                offset,
                tag,
            } => {
                let sid = session_id.clone();
                let lim = limit.unwrap_or(10);
                let off = offset.unwrap_or(0);
                match smol::unblock(move || super::history::load_chat(&sid, lim, off)).await {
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
        }
    }

    fn reply_elicit(&self, req_id: &ReqId, accepted: bool, content: &Value) {
        let key = req_id.key();
        if self.pending_ui.lock().unwrap().remove(&key).is_none() {
            return;
        }
        let msg = if accepted {
            let val = content.get("value").and_then(Value::as_str).unwrap_or("");
            json!({"type": "extension_ui_response", "id": key, "value": val})
        } else {
            json!({"type": "extension_ui_response", "id": key, "cancelled": true})
        };
        let _ = self.send_raw(&msg);
    }
}

pub async fn cmd_rpc() -> Result<()> {
    let mut cmd = Command::new("pi");
    cmd.args(["--mode", "rpc"]);
    let sess_dir = super::history::sessions_dir();
    let _ = std::fs::create_dir_all(&sess_dir);
    cmd.arg("--session-dir").arg(&sess_dir);
    cmd.env("PI_CODING_AGENT_SESSION_DIR", &sess_dir);
    let mut child = cmd
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::inherit())
        .kill_on_drop(true)
        .spawn()
        .context("spawn pi --mode rpc")?;

    let child_stdin = child.stdin.take().context("pi stdin")?;
    let child_stdout = child.stdout.take().context("pi stdout")?;

    let (write_tx, mut write_rx) = mpsc::unbounded::<String>();
    smol::spawn(async move {
        let mut stdin = child_stdin;
        while let Some(line) = write_rx.next().await {
            if stdin.write_all(line.as_bytes()).await.is_err() || stdin.flush().await.is_err() {
                break;
            }
        }
    })
    .detach();

    let bridge = Arc::new(PiBridge::new(write_tx));

    {
        let b = bridge.clone();
        smol::spawn(async move {
            let mut lines = BufReader::new(child_stdout).lines();
            while let Some(Ok(line)) = lines.next().await {
                b.handle_line(&line);
            }
        })
        .detach();
    }

    let (stop_tx, stop_rx) = oneshot::channel::<()>();
    {
        let b = bridge.clone();
        smol::spawn(async move {
            let status_fut = Box::pin(child.status());
            let stop_fut = Box::pin(stop_rx);
            let status = match futures::future::select(status_fut, stop_fut).await {
                futures::future::Either::Left((st, _)) => st,
                futures::future::Either::Right((_, _)) => {
                    let _ = child.kill();
                    return;
                }
            };
            match status {
                Ok(s) if s.success() => b.exited.store(true, Ordering::Relaxed),
                Ok(s) => b.on_child_exit(s.to_string()),
                Err(e) => b.on_child_exit(e.to_string()),
            }
        })
        .detach();
    }

    let _ = bridge.refresh_meta().await;
    emit(json!({"type": "ready", "capabilities": super::capabilities()}));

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

    let _ = stop_tx.send(());
    Ok(())
}
