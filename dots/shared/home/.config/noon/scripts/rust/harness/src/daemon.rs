//! Persistent Unix-socket daemon for `harness`.
//!
//! Keeps the active backend bridge (and its child agent process) running
//! independently of the Noon shell. Clients connect to `$XDG_RUNTIME_DIR/noon-harness.sock`
//! speaking the exact same NDJSON command/event protocol as stdio `acp` mode.
//! Reconnecting clients receive the current state snapshot plus any in-flight
//! turn events so streaming continues uninterrupted across shell reloads.

use anyhow::{Context, Result};
use crate::backends;
use crate::common::set_cmd_rx;
use crate::events::{error_event, set_event_sink, HarnessCommand};
use futures::channel::mpsc;
use futures::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use futures::stream::StreamExt;
use serde_json::{json, Value};
use smol::net::unix::{UnixListener, UnixStream};
use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex};

pub fn default_socket_path() -> PathBuf {
    let base = std::env::var("XDG_RUNTIME_DIR")
        .ok()
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| "/tmp".to_string());
    Path::new(&base).join("noon-harness.sock")
}

struct DaemonState {
    backend: String,
    cmd_tx: Option<mpsc::UnboundedSender<String>>,
    clients: HashMap<u64, mpsc::UnboundedSender<String>>,
    last_ready: Option<String>,
    last_quota: Option<String>,
    busy: bool,
    turn_events: Vec<String>,
}

impl DaemonState {
    fn new(backend: String) -> Self {
        Self {
            backend,
            cmd_tx: None,
            clients: HashMap::new(),
            last_ready: None,
            last_quota: None,
            busy: false,
            turn_events: Vec::new(),
        }
    }

    fn broadcast(&mut self, line: &str) {
        self.clients.retain(|_, tx| tx.unbounded_send(line.to_string()).is_ok());
    }

    fn record_event(&mut self, line: &str) {
        let Ok(v) = serde_json::from_str::<Value>(line) else {
            return;
        };
        let ty = v.get("type").and_then(Value::as_str).unwrap_or("");
        match ty {
            "ready" => {
                self.last_ready = Some(line.to_string());
            }
            "quota" => {
                self.last_quota = Some(line.to_string());
            }
            "session.status" => {
                let st = v
                    .pointer("/properties/status/type")
                    .and_then(Value::as_str)
                    .unwrap_or("");
                if st == "busy" {
                    self.busy = true;
                    self.turn_events.clear();
                } else if st == "idle" {
                    self.busy = false;
                    self.turn_events.clear();
                }
            }
            "prompt-done" => {
                self.busy = false;
                self.turn_events.clear();
            }
            "message.updated"
            | "message.part.updated"
            | "permission.asked"
            | "elicitation"
            | "compaction"
            | "child.session" => {
                if self.busy && self.turn_events.len() < 4096 {
                    self.turn_events.push(line.to_string());
                }
            }
            _ => {}
        }
    }
}

fn spawn_backend_thread(
    backend_name: String,
    state: Arc<Mutex<DaemonState>>,
    event_tx: mpsc::UnboundedSender<String>,
) {
    let (cmd_tx, cmd_rx) = mpsc::unbounded::<String>();
    {
        let mut st = state.lock().unwrap();
        // Dropping the previous `cmd_tx` closes the old bridge's command stream,
        // which triggers its `stop_tx` and cleanly terminates the old child agent.
        st.cmd_tx = Some(cmd_tx);
        st.backend = backend_name.clone();
        st.last_ready = None;
        st.last_quota = None;
        st.busy = false;
        st.turn_events.clear();
    }

    std::thread::spawn(move || {
        set_event_sink(Some(event_tx.clone()));
        set_cmd_rx(cmd_rx);
        match backends::resolve(&backend_name) {
            Ok(b) => {
                if let Err(e) = b.run_bridge() {
                    let _ = event_tx.unbounded_send(error_event(format!("{backend_name} bridge error: {e}")).to_string());
                }
            }
            Err(e) => {
                let _ = event_tx.unbounded_send(error_event(e.to_string()).to_string());
            }
        }
    });
}

async fn handle_client(
    id: u64,
    stream: UnixStream,
    state: Arc<Mutex<DaemonState>>,
    event_tx: mpsc::UnboundedSender<String>,
) {
    let (reader, mut writer) = futures::io::AsyncReadExt::split(stream);
    let (tx, mut rx) = mpsc::unbounded::<String>();

    // Register client and replay current state + any in-flight turn events.
    let replay: Vec<String> = {
        let mut st = state.lock().unwrap();
        let mut buf = Vec::new();
        if let Some(r) = &st.last_ready {
            buf.push(r.clone());
        }
        if let Some(q) = &st.last_quota {
            buf.push(q.clone());
        }
        if st.busy {
            buf.push(json!({"type": "session.status", "properties": {"status": {"type": "busy"}}}).to_string());
            buf.extend(st.turn_events.iter().cloned());
        }
        st.clients.insert(id, tx);
        buf
    };

    for line in replay {
        let mut out = line;
        out.push('\n');
        if writer.write_all(out.as_bytes()).await.is_err() {
            state.lock().unwrap().clients.remove(&id);
            return;
        }
    }
    let _ = writer.flush().await;

    let writer_task = smol::spawn(async move {
        while let Some(mut line) = rx.next().await {
            line.push('\n');
            if writer.write_all(line.as_bytes()).await.is_err() || writer.flush().await.is_err() {
                break;
            }
        }
    });

    let mut lines = BufReader::new(reader).lines();
    while let Some(Ok(line)) = lines.next().await {
        let trimmed = line.trim();
        if trimmed.is_empty() {
            continue;
        }
        // Intercept the daemon-level `backend` switch (typed via HarnessCommand) before forwarding.
        if trimmed.contains("\"backend\"") {
            if let Ok(HarnessCommand::Backend { backend: target }) = serde_json::from_str::<HarnessCommand>(trimmed) {
                if !target.is_empty() {
                    let need_switch = {
                        let st = state.lock().unwrap();
                        st.backend != target || st.cmd_tx.is_none()
                    };
                    if need_switch {
                        spawn_backend_thread(target, state.clone(), event_tx.clone());
                    }
                }
                continue;
            }
        }
        let tx_opt = state.lock().unwrap().cmd_tx.clone();
        if let Some(cmd_tx) = tx_opt {
            let _ = cmd_tx.unbounded_send(trimmed.to_string());
        }
    }

    state.lock().unwrap().clients.remove(&id);
    writer_task.cancel().await;
}

pub fn run_daemon(initial_backend: String, socket_override: Option<PathBuf>) -> Result<()> {
    let sock_path = socket_override.unwrap_or_else(default_socket_path);
    if let Some(parent) = sock_path.parent() {
        let _ = std::fs::create_dir_all(parent);
    }

    // Race-free single instance: hold an exclusive lock for the daemon's lifetime.
    // Concurrent spawns exit immediately instead of unlinking a live socket.
    let lock_path = sock_path.with_extension("lock");
    let lock_file = std::fs::OpenOptions::new()
        .create(true)
        .truncate(false)
        .write(true)
        .open(&lock_path)
        .with_context(|| format!("open {}", lock_path.display()))?;
    if lock_file.try_lock().is_err() {
        return Ok(());
    }
    let _ = std::fs::remove_file(&sock_path);

    smol::block_on(async move {
        let listener = UnixListener::bind(&sock_path)
            .with_context(|| format!("bind unix socket {}", sock_path.display()))?;

        let state = Arc::new(Mutex::new(DaemonState::new(initial_backend.clone())));
        let (event_tx, mut event_rx) = mpsc::unbounded::<String>();
        set_event_sink(Some(event_tx.clone()));

        // Event hub: records snapshot/turn state and broadcasts to all connected clients.
        {
            let st = state.clone();
            smol::spawn(async move {
                while let Some(line) = event_rx.next().await {
                    let mut guard = st.lock().unwrap();
                    guard.record_event(&line);
                    guard.broadcast(&line);
                }
            })
            .detach();
        }

        spawn_backend_thread(initial_backend, state.clone(), event_tx.clone());

        let _hold_lock = lock_file;
        let next_client_id = AtomicU64::new(1);
        loop {
            match listener.accept().await {
                Ok((stream, _)) => {
                    let cid = next_client_id.fetch_add(1, Ordering::Relaxed);
                    let st = state.clone();
                    let etx = event_tx.clone();
                    smol::spawn(async move {
                        handle_client(cid, stream, st, etx).await;
                    })
                    .detach();
                }
                Err(_) => break,
            }
        }
        Ok(())
    })
}
