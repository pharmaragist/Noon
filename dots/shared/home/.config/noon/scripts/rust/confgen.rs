use minijinja::{Environment, Value};
use notify::{Event, EventKind, RecursiveMode, Watcher};
use serde::Deserialize;
use serde_json::Value as JsonValue;
use std::{
    collections::HashMap,
    env, fs,
    path::{Path, PathBuf},
    process::Command,
    sync::mpsc,
    time::{Duration, Instant},
};

#[derive(Deserialize)]
struct AppConfig {
    config: GlobalConfig,
    templates: HashMap<String, TemplateEntry>,
}

#[derive(Deserialize)]
struct GlobalConfig {
    reference: String,
    #[serde(default = "default_debounce")]
    debounce_ms: u64,
}

#[derive(Deserialize)]
struct TemplateEntry {
    input_path: String,
    output_path: String,
    post_hook: Option<String>,
}

fn default_debounce() -> u64 {
    50
}

fn expand_path(raw: &str, base: &Path) -> PathBuf {
    let p = if let Some(rest) = raw.strip_prefix("~/") {
        let home = env::var("HOME").unwrap_or_default();
        PathBuf::from(home).join(rest)
    } else {
        PathBuf::from(raw)
    };
    if p.is_relative() {
        base.join(p)
    } else {
        p
    }
}

struct CompiledTarget {
    name: String,
    output_path: PathBuf,
    post_hook: Option<String>,
    last_written: String,
}

fn render_batch(
    env: &Environment<'_>,
    reference: &Path,
    shell_dir: &str,
    targets: &mut [CompiledTarget],
) -> Result<(), Box<dyn std::error::Error>> {
    let raw = fs::read_to_string(reference)?;
    let parsed: JsonValue = serde_json::from_str(&raw)?;
    let ctx = minijinja::context! {
        reference => Value::from_serialize(&parsed),
        shell_dir => shell_dir,
    };

    for t in targets.iter_mut() {
        let tmpl = env.get_template(&t.name)?;
        let rendered = tmpl.render(&ctx)?;

        if rendered == t.last_written {
            continue;
        }

        if let Some(parent) = t.output_path.parent() {
            fs::create_dir_all(parent)?;
        }
        let tmp = t.output_path.with_extension("tmp");
        fs::write(&tmp, &rendered)?;
        fs::rename(&tmp, &t.output_path)?;
        t.last_written = rendered;

        if let Some(cmd) = &t.post_hook {
            let _ = Command::new("sh").arg("-c").arg(cmd).spawn();
        }
    }
    Ok(())
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let mut args = env::args().skip(1);
    let config_path = PathBuf::from(
        args.next()
            .expect("usage: template-sync <config.toml> [shell_dir]"),
    );
    let base_dir = config_path.parent().unwrap_or_else(|| Path::new("."));
    let shell_dir = args
        .next()
        .unwrap_or_else(|| base_dir.to_string_lossy().into_owned());

    let cfg: AppConfig = toml::from_str(&fs::read_to_string(&config_path)?)?;
    let reference_path = expand_path(&cfg.config.reference, base_dir);

    let mut jinja = Environment::new();
    jinja.add_filter("shell_sq", |s: String| s.replace('\'', "'\\''"));

    let mut targets = Vec::with_capacity(cfg.templates.len());
    for (name, entry) in cfg.templates {
        let input_path = expand_path(&entry.input_path, Path::new(&shell_dir));
        let output_path = expand_path(&entry.output_path, base_dir);
        let src = fs::read_to_string(&input_path)?;
        jinja.add_template_owned(name.clone(), src)?;

        let last_written = fs::read_to_string(&output_path).unwrap_or_default();
        targets.push(CompiledTarget {
            name,
            output_path,
            post_hook: entry.post_hook,
            last_written,
        });
    }

    let _ = render_batch(&jinja, &reference_path, &shell_dir, &mut targets);

    let (tx, rx) = mpsc::channel::<notify::Result<Event>>();
    let mut watcher = notify::recommended_watcher(tx)?;
    let watch_dir = reference_path.parent().unwrap_or_else(|| Path::new("."));
    watcher.watch(watch_dir, RecursiveMode::NonRecursive)?;

    let ref_name = reference_path.file_name();
    let debounce = Duration::from_millis(cfg.config.debounce_ms);
    let mut dirty_since: Option<Instant> = None;

    loop {
        let timeout = dirty_since
            .map(|t| debounce.saturating_sub(t.elapsed()))
            .unwrap_or(Duration::from_secs(3600));

        match rx.recv_timeout(timeout) {
            Ok(Ok(ev)) => {
                if ev.paths.iter().any(|p| p.file_name() == ref_name)
                    && matches!(ev.kind, EventKind::Modify(_) | EventKind::Create(_))
                {
                    dirty_since.get_or_insert_with(Instant::now);
                }
            }
            Ok(Err(_)) => {}
            Err(mpsc::RecvTimeoutError::Timeout) => {
                if dirty_since.take().is_some() {
                    if let Err(e) = render_batch(&jinja, &reference_path, &shell_dir, &mut targets)
                    {
                        eprintln!("template-sync error: {e}");
                    }
                }
            }
            Err(mpsc::RecvTimeoutError::Disconnected) => break,
        }
    }
    Ok(())
}
