pub mod config;
pub mod history;
pub mod rpc;

use anyhow::Result;
use crate::backends::{Backend, BackendCapabilities};
use crate::events::{Message, Session, Skill};

pub struct PiBackend;

pub fn capabilities() -> BackendCapabilities {
    BackendCapabilities {
        effort: true,
        mode: false,
        steer: true,
        fork: true,
        image: true,
        open_in_term: true,
    }
}

impl Backend for PiBackend {
    fn name(&self) -> &'static str {
        "pi"
    }

    fn capabilities(&self) -> BackendCapabilities {
        capabilities()
    }

    fn sessions(&self) -> Result<Vec<Session>> {
        history::list_sessions()
    }

    fn chat(&self, session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
        history::load_chat(session_id, limit, offset)
    }

    fn skills(&self) -> Result<Vec<Skill>> {
        Ok(config::list_skills())
    }

    fn run_bridge(&self) -> Result<()> {
        smol::block_on(rpc::cmd_rpc())
    }
}
