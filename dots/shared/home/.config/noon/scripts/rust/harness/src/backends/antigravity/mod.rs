//! Antigravity (`agy acp`) backend translation layer.

use anyhow::Result;
use crate::acp::{self, AcpSpec};
use crate::backends::{Backend, BackendCapabilities};
use crate::common::scan_skills_dirs;
use crate::events::{Message, Session, Skill};
use serde_json::{json, Value};
use std::path::Path;
use std::process::Command;

fn list_skills() -> Vec<Skill> {
    let home = std::env::var("HOME").unwrap_or_default();
    scan_skills_dirs(&[Path::new(&home)
        .join(".gemini")
        .join("antigravity-cli")
        .join("skills")])
}

fn fetch_quota() -> Option<Value> {
    let out = Command::new("agy").args(["usage", "--json"]).output().ok()?;
    if !out.status.success() {
        return None;
    }
    let v: Value = serde_json::from_slice(&out.stdout).ok()?;
    let raw_groups = v.pointer("/command/data/groups")?.as_array()?;
    let mut groups = Vec::with_capacity(raw_groups.len());
    for g in raw_groups {
        let name = g.get("name").and_then(Value::as_str).unwrap_or("");
        let desc = g.get("description").and_then(Value::as_str).unwrap_or("");
        let models: Vec<String> = desc
            .split_once("Models within this group:")
            .map(|(_, rest)| {
                rest.split(',')
                    .map(|s| s.trim().to_string())
                    .filter(|s| !s.is_empty())
                    .collect()
            })
            .unwrap_or_default();
        let buckets: Vec<Value> = g
            .get("buckets")
            .and_then(Value::as_array)
            .map(|arr| {
                arr.iter()
                    .filter_map(|b| {
                        let rem = b.get("remaining_fraction").and_then(Value::as_f64)?;
                        Some(json!({
                            "id": b.get("id").and_then(Value::as_str).unwrap_or(""),
                            "name": b.get("name").and_then(Value::as_str).unwrap_or(""),
                            "window": b.get("window").and_then(Value::as_str).unwrap_or(""),
                            "remaining": rem,
                            "resetAt": b.get("reset_time").and_then(Value::as_str).unwrap_or(""),
                        }))
                    })
                    .collect()
            })
            .unwrap_or_default();
        groups.push(json!({
            "name": name,
            "models": models,
            "buckets": buckets,
        }));
    }
    if groups.is_empty() {
        return None;
    }
    Some(json!({
        "type": "quota",
        "groups": groups,
    }))
}

fn load_chat(session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
    smol::block_on(acp::fetch_chat_for("agy", &["acp"], &[], session_id, limit, offset))
}

pub struct AntigravityBackend;

impl Backend for AntigravityBackend {
    fn name(&self) -> &'static str {
        "antigravity"
    }

    fn capabilities(&self) -> BackendCapabilities {
        BackendCapabilities {
            effort: true,
            mode: true,
            steer: false,
            fork: true,
            image: false,
            open_in_term: true,
        }
    }

    fn sessions(&self) -> Result<Vec<Session>> {
        smol::block_on(acp::fetch_sessions_for("agy", &["acp"], &[]))
    }

    fn chat(&self, session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
        load_chat(session_id, limit, offset)
    }

    fn skills(&self) -> Result<Vec<Skill>> {
        Ok(list_skills())
    }

    fn run_bridge(&self) -> Result<()> {
        smol::block_on(acp::cmd_acp_for(AcpSpec {
            bin: "agy",
            args: &["acp"],
            envs: Vec::new(),
            mcp_servers: || Vec::new(),
            skills: list_skills,
            chat: load_chat,
            quota: Some(fetch_quota),
            caps: self.capabilities(),
            opencode_meta: false,
        }))
    }
}
