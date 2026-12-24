use std::io::Write;
use std::sync::Mutex;

use serde::{Deserialize, Serialize};
use serde_json::value::RawValue;
use serde_json::Value;

/// Serializes `value` as one JSON line on stdout and flushes it.
///
/// Writes are serialized under a global lock so concurrent smol tasks can
/// never interleave partial lines. `serde_json::to_string` leaves HTML
/// escaping off, matching the Go harness (`SetEscapeHTML(false)`).
pub fn emit<T: Serialize>(value: &T) -> anyhow::Result<()> {
    let line = serde_json::to_string(value)?;
    static EMIT_LOCK: Mutex<()> = Mutex::new(());
    let _guard = EMIT_LOCK.lock().unwrap_or_else(|err| err.into_inner());
    let stdout = std::io::stdout();
    let mut out = stdout.lock();
    writeln!(out, "{line}")?;
    out.flush()?;
    Ok(())
}

#[derive(Debug, Clone, Serialize)]
pub struct Session {
    pub id: String,
    pub title: String,
    pub created: i64,
    pub updated: i64,
    pub directory: String,
    #[serde(rename = "projectId")]
    pub project_id: String,
}

#[derive(Debug, Serialize)]
pub struct ToolCall {
    pub tool: String,
    #[serde(rename = "callID")]
    pub call_id: String,
    pub status: String,
    pub input: Box<RawValue>,
    pub output: String,
}

#[derive(Debug, Serialize)]
pub struct Message {
    pub role: String,
    pub content: String,
    #[serde(rename = "thinkText", skip_serializing_if = "String::is_empty")]
    pub think_text: String,
    #[serde(rename = "rawContent")]
    pub raw_content: String,
    pub model: String,
    pub thinking: bool,
    pub done: bool,
    pub queued: bool,
    pub tools: Vec<ToolCall>,
    #[serde(rename = "annotationSources")]
    pub annotation_sources: Vec<Value>,
    #[serde(rename = "visibleToUser")]
    pub visible_to_user: bool,
    #[serde(rename = "functionPending")]
    pub function_pending: bool,
    #[serde(skip_serializing_if = "String::is_empty")]
    pub agent: String,
}

#[derive(Debug, Deserialize)]
#[serde(tag = "cmd", rename_all = "lowercase")]
pub enum HarnessCommand {
    List {
        #[serde(default)]
        cwd: String,
    },
    New {
        #[serde(default)]
        cwd: String,
        #[serde(default)]
        model: String,
        #[serde(default)]
        effort: String,
        #[serde(default)]
        mode: String,
    },
    Send {
        #[serde(rename = "sessionId")]
        session_id: String,
        #[serde(default)]
        cwd: String,
        text: String,
        #[serde(default)]
        attachments: Vec<String>,
        #[serde(default)]
        model: String,
        #[serde(default)]
        effort: String,
        #[serde(default)]
        mode: String,
    },
    Elicit {
        #[serde(rename = "reqId")]
        req_id: ReqId,
        #[serde(default)]
        accepted: bool,
        #[serde(default)]
        content: Value,
    },
    Steer {
        #[serde(rename = "sessionId")]
        session_id: String,
        #[serde(default)]
        cwd: String,
        text: String,
    },
    Close {
        #[serde(rename = "sessionId")]
        session_id: String,
    },
    Delete {
        #[serde(rename = "sessionId")]
        session_id: String,
    },
    Fork {
        #[serde(rename = "sessionId")]
        session_id: String,
        #[serde(default)]
        cwd: String,
    },
    Model {
        #[serde(rename = "sessionId")]
        session_id: String,
        #[serde(default)]
        cwd: String,
        model: String,
    },
    Mode {
        #[serde(rename = "sessionId")]
        session_id: String,
        #[serde(default)]
        cwd: String,
        mode: String,
    },
    Reply {
        #[serde(rename = "reqId", alias = "req_id")]
        req_id: ReqId,
        #[serde(default)]
        approved: bool,
        #[serde(rename = "optionId", default)]
        option_id: String,
    },
    Cancel {
        #[serde(rename = "sessionId")]
        session_id: String,
    },
    Sync {
        #[serde(rename = "sessionId", default)]
        session_id: String,
        #[serde(default)]
        cwd: String,
    },
}

#[derive(Debug, Deserialize)]
#[serde(untagged)]
pub enum ReqId {
    Num(u64),
    Str(String),
}

impl ReqId {
    /// Normalizes a JSON number or numeric string into the key Go used
    /// (the int64 from the command, formatted as a decimal string).
    pub fn key(&self) -> String {
        match self {
            ReqId::Num(n) => n.to_string(),
            ReqId::Str(s) => s.parse::<u64>().map(|n| n.to_string()).unwrap_or_else(|_| s.clone()),
        }
    }
}
