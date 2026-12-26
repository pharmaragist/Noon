//! Backend facade trait and registry.

pub mod antigravity;
pub mod codex;
pub mod hermes;
pub mod ollama;
pub mod opencode;
pub mod pi;

use anyhow::{bail, Result};
use crate::events::{Message, Session, Skill};
use serde::Serialize;

/// Single source of truth for compiled-in backends.
pub const ALL: &[&str] = &["opencode", "pi", "antigravity", "codex", "hermes", "ollama"];

#[derive(Debug, Clone, Copy, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct BackendCapabilities {
    pub effort: bool,
    pub mode: bool,
    pub steer: bool,
    pub fork: bool,
    pub image: bool,
    pub open_in_term: bool,
}

impl Default for BackendCapabilities {
    fn default() -> Self {
        Self {
            effort: true,
            mode: true,
            steer: true,
            fork: true,
            image: false,
            open_in_term: true,
        }
    }
}

pub trait Backend {
    #[allow(dead_code)]
    fn name(&self) -> &'static str;
    #[allow(dead_code)]
    fn capabilities(&self) -> BackendCapabilities {
        BackendCapabilities::default()
    }
    fn sessions(&self) -> Result<Vec<Session>>;
    fn chat(&self, session_id: &str, limit: i64, offset: i64) -> Result<Vec<Message>>;
    fn skills(&self) -> Result<Vec<Skill>>;
    fn sync_config(&self, _global_cfg: Option<&str>, _side_dir: Option<&str>) -> Result<()> {
        let _ = crate::common::ensure_soul_file()?;
        print!("ok");
        use std::io::Write;
        let _ = std::io::stdout().flush();
        Ok(())
    }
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
        other => bail!("unknown backend: {other} (expected: {})", ALL.join(", ")),
    }
}
