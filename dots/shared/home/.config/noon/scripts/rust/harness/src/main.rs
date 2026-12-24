use clap::{Parser, Subcommand};

mod attachments;
mod backends;
mod common;
mod events;

#[derive(Debug, Parser)]
#[command(name = "harness")]
struct Cli {
    /// Agent backend to use (opencode, pi). Defaults to NOON_HARNESS_BACKEND or "opencode".
    #[arg(long, global = true)]
    backend: Option<String>,

    #[command(subcommand)]
    command: Command,
}

#[derive(Debug, Subcommand)]
enum Command {
    Sessions,
    Chat {
        session_id: String,
        #[arg(allow_hyphen_values = true)]
        limit: Option<i64>,
        #[arg(allow_hyphen_values = true)]
        offset: Option<i64>,
    },
    Skills,
    SyncConfig {
        global_cfg: String,
        side_dir: String,
    },
    Acp,
}

fn init_tracing() {
    use tracing_subscriber::EnvFilter;

    let filter = EnvFilter::try_from_env("NOON_HARNESS_LOG")
        .unwrap_or_else(|_| EnvFilter::new("off"));
    tracing_subscriber::fmt()
        .with_env_filter(filter)
        .with_writer(std::io::stderr)
        .init();
}

fn main() {
    init_tracing();
    let cli = Cli::parse();
    if let Err(err) = run(cli) {
        eprintln!("harness: {err}");
        std::process::exit(1);
    }
}

fn run(cli: Cli) -> anyhow::Result<()> {
    let backend_name = cli
        .backend
        .or_else(|| std::env::var("NOON_HARNESS_BACKEND").ok())
        .unwrap_or_else(|| "opencode".into());
    let backend = backends::resolve(&backend_name)?;
    match cli.command {
        Command::Sessions => events::emit(&backend.sessions()?),
        Command::Chat {
            session_id,
            limit,
            offset,
        } => events::emit(&backend.chat(&session_id, limit.unwrap_or(10), offset.unwrap_or(0))?),
        Command::Skills => events::emit(&backend.skills()?),
        Command::SyncConfig {
            global_cfg,
            side_dir,
        } => backend.sync_config(&global_cfg, &side_dir),
        Command::Acp => backend.run_bridge(),
    }
}
