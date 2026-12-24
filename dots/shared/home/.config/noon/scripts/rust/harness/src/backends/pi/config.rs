use anyhow::Result;
use crate::common::{ensure_soul_file, scan_skills_dirs};
use std::io::Write;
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

pub fn list_skills() -> Vec<String> {
    let home = std::env::var("HOME").unwrap_or_default();
    let roots = [
        pi_agent_dir().join("skills"),
        Path::new(&home).join(".agents").join("skills"),
    ];
    scan_skills_dirs(&roots)
}

pub fn sync_config(_global_cfg: &str, _side_dir: &str) -> Result<()> {
    let _ = ensure_soul_file()?;
    print!("ok");
    let _ = std::io::stdout().flush();
    Ok(())
}
