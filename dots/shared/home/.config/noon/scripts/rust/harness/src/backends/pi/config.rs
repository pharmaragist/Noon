use crate::common::scan_skills_dirs;
use crate::events::Skill;
use std::path::{Path, PathBuf};

fn pi_agent_dir() -> PathBuf {
    if let Ok(d) = std::env::var("PI_CODING_AGENT_DIR") {
        if !d.trim().is_empty() {
            return PathBuf::from(d);
        }
    }
    let home = std::env::var("HOME").unwrap_or_default();
    Path::new(&home).join(".pi").join("agent")
}

pub fn list_skills() -> Vec<Skill> {
    scan_skills_dirs(&[pi_agent_dir().join("skills")])
}
