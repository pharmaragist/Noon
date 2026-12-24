//! Hermes (`hermes acp`) backend translation layer.

use anyhow::Result;
use crate::backends::opencode::acp;
use crate::backends::Backend;
use crate::common::{ensure_soul_file, scan_skills_dirs};
use crate::events::{Message, Session};
use std::io::Write;
use std::path::Path;

pub struct HermesBackend;

impl Backend for HermesBackend {
    fn name(&self) -> &'static str {
        "hermes"
    }

    fn sessions(&self) -> Result<Vec<Session>> {
        smol::block_on(acp::fetch_sessions_for("hermes", &["acp"], &[]))
    }

    fn chat(&self, session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>> {
        smol::block_on(acp::fetch_chat_for(
            "hermes",
            &["acp"],
            &[],
            session_id,
            limit,
            offset,
        ))
    }

    fn skills(&self) -> Result<Vec<String>> {
        let home = std::env::var("HOME").unwrap_or_default();
        let roots = [
            Path::new(&home).join(".hermes").join("skills"),
            Path::new(&home).join(".agents").join("skills"),
        ];
        Ok(scan_skills_dirs(&roots))
    }

    fn sync_config(&self, _global_cfg: &str, _side_dir: &str) -> Result<()> {
        let _ = ensure_soul_file()?;
        print!("ok");
        let _ = std::io::stdout().flush();
        Ok(())
    }

    fn run_bridge(&self) -> Result<()> {
        smol::block_on(acp::cmd_acp_for("hermes", &["acp"], &[]))
    }
}
