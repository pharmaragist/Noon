pub mod config;
pub mod history;
pub mod rpc;

use anyhow::Result;
use crate::backends::Backend;
use crate::events::{Message, Session};

pub struct PiBackend;

impl Backend for PiBackend {
    fn name(&self) -> &'static str {
        "pi"
    }

    fn sessions(&self) -> Result<Vec<Session>> {
        history::list_sessions()
    }

    fn chat(&self, session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
        history::load_chat(session_id, limit, offset)
    }

    fn skills(&self) -> Result<Vec<String>> {
        Ok(config::list_skills())
    }

    fn sync_config(&self, global_cfg: &str, side_dir: &str) -> Result<()> {
        config::sync_config(global_cfg, side_dir)
    }

    fn run_bridge(&self) -> Result<()> {
        smol::block_on(rpc::cmd_rpc())
    }
}
