//! Hermes (`hermes acp`) backend translation layer.

use anyhow::Result;
use crate::acp::{self, AcpSpec};
use crate::backends::{Backend, BackendCapabilities};
use crate::common::scan_skills_dirs;
use crate::events::{Message, Session, Skill};
use std::path::Path;

fn list_skills() -> Vec<Skill> {
    let home = std::env::var("HOME").unwrap_or_default();
    scan_skills_dirs(&[Path::new(&home).join(".hermes").join("skills")])
}

fn load_chat(session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
    smol::block_on(acp::fetch_chat_for("hermes", &["acp"], &[], session_id, limit, offset))
}

pub struct HermesBackend;

impl Backend for HermesBackend {
    fn name(&self) -> &'static str {
        "hermes"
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
        smol::block_on(acp::fetch_sessions_for("hermes", &["acp"], &[]))
    }

    fn chat(&self, session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
        load_chat(session_id, limit, offset)
    }

    fn skills(&self) -> Result<Vec<Skill>> {
        Ok(list_skills())
    }

    fn run_bridge(&self) -> Result<()> {
        smol::block_on(acp::cmd_acp_for(AcpSpec {
            bin: "hermes",
            args: &["acp"],
            envs: Vec::new(),
            mcp_servers: || Vec::new(),
            skills: list_skills,
            chat: load_chat,
            quota: None,
            caps: self.capabilities(),
            opencode_meta: false,
        }))
    }
}
