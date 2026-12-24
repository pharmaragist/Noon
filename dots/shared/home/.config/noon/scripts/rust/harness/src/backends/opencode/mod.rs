pub mod acp;
pub mod config;
pub mod history;

use anyhow::Result;
use crate::backends::Backend;
use crate::events::{Message, Session};

pub struct OpenCodeBackend;

impl Backend for OpenCodeBackend {
    fn name(&self) -> &'static str {
        "opencode"
    }

    fn sessions(&self) -> Result<Vec<Session>> {
        match smol::block_on(acp::fetch_sessions()) {
            Ok(list) => Ok(list),
            Err(_) => history::sessions(),
        }
    }

    fn chat(&self, session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
        match smol::block_on(acp::fetch_chat(session_id, limit, offset)) {
            Ok(msgs) if !msgs.is_empty() => Ok(msgs),
            _ => history::chat(session_id, limit, offset),
        }
    }

    fn skills(&self) -> Result<Vec<String>> {
        Ok(config::list_skills())
    }

    fn sync_config(&self, global_cfg: &str, side_dir: &str) -> Result<()> {
        config::sync_config(global_cfg, side_dir)
    }

    fn run_bridge(&self) -> Result<()> {
        smol::block_on(acp::cmd_acp())
    }
}
