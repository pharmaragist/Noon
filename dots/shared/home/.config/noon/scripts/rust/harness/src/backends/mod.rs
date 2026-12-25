//! Backend facade trait and registry.

pub mod antigravity;
pub mod codex;
pub mod hermes;
pub mod ollama;
pub mod opencode;
pub mod pi;

use anyhow::{bail, Result};
use crate::events::{Message, Session};

pub trait Backend {
    #[allow(dead_code)]
    fn name(&self) -> &'static str;
    fn sessions(&self) -> Result<Vec<Session>>;
    fn chat(&self, session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>>;
    fn skills(&self) -> Result<Vec<String>>;
    fn sync_config(&self, global_cfg: &str, side_dir: &str) -> Result<()>;
    fn run_bridge(&self) -> Result<()>;
}

pub fn resolve(name: &str) -> Result<Box<dyn Backend>> {
    match name.trim().to_ascii_lowercase().as_str() {
        "" | "opencode" => Ok(Box::new(opencode::OpenCodeBackend)),
        "pi" => Ok(Box::new(pi::PiBackend)),
        "antigravity" | "agy" => Ok(Box::new(antigravity::AntigravityBackend)),
        "codex" => Ok(Box::new(codex::CodexBackend)),
        "hermes" => Ok(Box::new(hermes::HermesBackend)),
        "ollama" => Ok(Box::new(ollama::OllamaBackend)),
        other => bail!("unknown backend: {other} (expected: opencode, pi, antigravity, codex, hermes, ollama)"),
    }
}
