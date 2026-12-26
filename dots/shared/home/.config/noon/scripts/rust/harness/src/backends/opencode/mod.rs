pub mod config;
pub mod history;

use anyhow::Result;
use crate::acp::{self, AcpSpec};
use crate::backends::{Backend, BackendCapabilities};
use crate::common::{data_home, state_home};
use crate::events::{Message, Session, Skill};

fn opencode_envs() -> Vec<(&'static str, String)> {
    vec![
        ("XDG_DATA_HOME", data_home()),
        (
            "OPENCODE_DATA_DIR",
            state_home().join("opencode").to_string_lossy().into_owned(),
        ),
    ]
}

fn load_chat(session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
    let envs = opencode_envs();
    match smol::block_on(acp::fetch_chat_for("opencode", &["acp"], &envs, session_id, limit, offset)) {
        Ok(msgs) if !msgs.is_empty() => Ok(msgs),
        _ => history::chat(session_id, limit, offset),
    }
}

pub struct OpenCodeBackend;

impl Backend for OpenCodeBackend {
    fn name(&self) -> &'static str {
        "opencode"
    }

    fn capabilities(&self) -> BackendCapabilities {
        BackendCapabilities {
            effort: true,
            mode: true,
            steer: true,
            fork: true,
            image: false,
            open_in_term: true,
        }
    }

    fn sessions(&self) -> Result<Vec<Session>> {
        let envs = opencode_envs();
        match smol::block_on(acp::fetch_sessions_for("opencode", &["acp"], &envs)) {
            Ok(list) => Ok(list),
            Err(_) => history::sessions(),
        }
    }

    fn chat(&self, session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
        load_chat(session_id, limit, offset)
    }

    fn skills(&self) -> Result<Vec<Skill>> {
        Ok(config::list_skills())
    }

    fn sync_config(&self, global_cfg: Option<&str>, side_dir: Option<&str>) -> Result<()> {
        config::sync_config(global_cfg, side_dir)
    }

    fn run_bridge(&self) -> Result<()> {
        smol::block_on(acp::cmd_acp_for(AcpSpec {
            bin: "opencode",
            args: &["acp"],
            envs: opencode_envs(),
            mcp_servers: config::mcp_servers,
            skills: config::list_skills,
            chat: load_chat,
            quota: None,
            caps: self.capabilities(),
            opencode_meta: true,
        }))
    }
}
