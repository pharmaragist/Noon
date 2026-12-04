//! Noon color service: stateless color analysis and matugen runner.

mod utils;

use std::cmp::Reverse;
use std::collections::{HashMap, HashSet};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

use anyhow::{bail, Context, Result};
use clap::{Parser, Subcommand, ValueEnum};
use image::imageops::FilterType;
use image::RgbImage;
use palette::{FromColor, Hsv, Srgb};
use serde_json::json;

const VIDEO_EXTENSIONS: &[&str] = &["mp4", "mkv", "avi", "mov", "webm", "mpeg", "mpg", "flv"];
const IMAGE_EXTENSIONS: &[&str] = &["jpg", "jpeg", "png", "gif", "bmp", "tiff", "tif", "webp"];

#[derive(Parser)]
#[command(about = "Noon color generation service")]
struct Args {
    #[command(subcommand)]
    command: Verb,
}

#[derive(Subcommand)]
enum Verb {
    /// Extract a color from an image and print it as JSON.
    Analyze {
        file: PathBuf,
    },
    /// Generate the palette from a hex color.
    Color {
        hex: String,
        #[arg(long, value_enum)]
        mode: Mode,
        #[arg(long)]
        scheme: Option<String>,
        #[arg(long, default_value_t = 0.0, allow_negative_numbers = true)]
        darkness: f64,
        #[arg(long, default_value_t = 0.0, allow_negative_numbers = true)]
        lightness: f64,
        #[arg(long, default_value_t = 0.0, allow_negative_numbers = true)]
        contrast: f64,
    },
    /// Generate the palette from a palette JSON file.
    Json {
        path: PathBuf,
        #[arg(long, value_enum)]
        mode: Mode,
    },
    /// Open the color picker and print the result as JSON.
    Pick,
}

#[derive(Clone, Copy, ValueEnum)]
enum Mode {
    Dark,
    Light,
}

impl Mode {
    fn name(self) -> &'static str {
        match self {
            Self::Dark => "dark",
            Self::Light => "light",
        }
    }
}

struct Analysis {
    color: String,
    mode: &'static str,
    bright: bool,
    scheme: &'static str,
}

fn apply(
    color: &str,
    mode: Mode,
    scheme: Option<&str>,
    darkness: f64,
    lightness: f64,
    contrast: f64,
) {
    let mut command = Command::new("matugen");
    command.args(["color", "hex", color, "--mode", mode.name(), "--continue-on-error"]);
    if let Some(scheme) = scheme.filter(|scheme| !scheme.is_empty() && *scheme != "scheme-tonal-spot") {
        command.args(["--type", scheme]);
    }
    command.args(["--lightness-dark", &darkness.to_string()]);
    command.args(["--lightness-light", &lightness.to_string()]);
    command.args(["--contrast", &contrast.to_string()]);
    let _ = command.stdout(Stdio::null()).stderr(Stdio::null()).status();
}

fn analyse_file(path: &Path) -> Result<serde_json::Value> {
    if !path.is_file() {
        bail!("file not found: {}", path.display());
    }
    let (image, live) = source_image(path)?;
    let analysis = analyse(&image);
    Ok(json!({
        "color": analysis.color,
        "isBright": analysis.bright,
        "isLive": live,
        "suggestedMode": analysis.mode,
        "suggestedScheme": analysis.scheme,
    }))
}

fn extension(path: &Path) -> String {
    path.extension()
        .and_then(|value| value.to_str())
        .unwrap_or("")
        .to_ascii_lowercase()
}

fn source_image(path: &Path) -> Result<(RgbImage, bool)> {
    let ext = extension(path);
    if VIDEO_EXTENSIONS.contains(&ext.as_str()) {
        let duration = utils::video::duration(path).unwrap_or(0.0);
        let at = if duration > 0.0 {
            (duration * 0.5).clamp(1.0, 10.0)
        } else {
            10.0
        };
        let image =
            utils::video::frame_at(path, at).or_else(|_| utils::video::frame_at(path, 0.1))?;
        Ok((image, true))
    } else if IMAGE_EXTENSIONS.contains(&ext.as_str()) {
        Ok((image::open(path)?.to_rgb8(), false))
    } else {
        bail!("color source is not a valid image: {}", path.display())
    }
}

fn analyse(image: &RgbImage) -> Analysis {
    let small = image::imageops::resize(image, 64, 64, FilterType::Triangle);
    let mut buckets: HashMap<u16, [u64; 4]> = HashMap::new();
    let mut sums = [0u64; 3];
    let mut squares = [0u64; 3];
    let mut luma = 0u64;
    let mut saturation = 0.0f64;
    let mut hues = HashSet::new();

    for pixel in small.pixels() {
        let [r, g, b] = pixel.0;
        for (index, value) in [r, g, b].into_iter().enumerate() {
            sums[index] += u64::from(value);
            squares[index] += u64::from(value) * u64::from(value);
        }
        luma += 299 * u64::from(r) + 587 * u64::from(g) + 114 * u64::from(b);
        let hsv = hsv(r, g, b);
        saturation += f64::from(hsv.saturation);
        hues.insert(hsv.hue.into_positive_degrees() as i32);
        let key = (u16::from(r >> 4) << 8) | (u16::from(g >> 4) << 4) | u16::from(b >> 4);
        let bucket = buckets.entry(key).or_insert([0; 4]);
        bucket[0] += 1;
        bucket[1] += u64::from(r);
        bucket[2] += u64::from(g);
        bucket[3] += u64::from(b);
    }

    let mut top: Vec<[u64; 4]> = buckets.into_values().collect();
    top.sort_by_key(|bucket| Reverse(bucket[0]));
    top.truncate(8);

    let mut best_score = -1.0f64;
    let mut best_color = String::new();
    for [count, r, g, b] in top {
        let (r, g, b) = ((r / count) as u8, (g / count) as u8, (b / count) as u8);
        let hsv = hsv(r, g, b);
        let score = f64::from(hsv.saturation) * f64::from(hsv.value);
        if score > best_score {
            best_score = score;
            best_color = format!("{r:02X}{g:02X}{b:02X}");
        }
    }

    let pixels = f64::from(small.width()) * f64::from(small.height());
    let bright = luma as f64 / (pixels * 1000.0) >= 127.0;
    let average_saturation = saturation / pixels;
    let mean = [
        sums[0] as f64 / pixels,
        sums[1] as f64 / pixels,
        sums[2] as f64 / pixels,
    ];
    let variance = (0..3)
        .map(|index| squares[index] as f64 / pixels - mean[index] * mean[index])
        .sum::<f64>()
        / 3.0;

    let scheme = if variance < 50.0 {
        "scheme-monochrome"
    } else if average_saturation < 0.15 {
        "scheme-neutral"
    } else if average_saturation > 0.6 && hues.len() > 180 {
        "scheme-vibrant"
    } else if hues.len() > 260 {
        "scheme-rainbow"
    } else if average_saturation > 0.45 && hues.len() > 80 {
        "scheme-expressive"
    } else if hues.len() < 60 {
        "scheme-content"
    } else {
        "scheme-tonal-spot"
    };

    Analysis {
        color: best_color,
        mode: if bright { "light" } else { "dark" },
        bright,
        scheme,
    }
}

fn hsv(r: u8, g: u8, b: u8) -> Hsv {
    Hsv::from_color(Srgb::new(
        f32::from(r) / 255.0,
        f32::from(g) / 255.0,
        f32::from(b) / 255.0,
    ))
}

fn capture(command: &mut Command) -> Option<String> {
    let output = command.stderr(Stdio::null()).output().ok()?;
    if !output.status.success() {
        return None;
    }
    let text = String::from_utf8_lossy(&output.stdout).trim().to_string();
    (!text.is_empty()).then_some(text)
}

fn pick_color() -> Result<String> {
    for mut command in [
        {
            let mut command = Command::new("hyprpicker");
            command.arg("--no-fancy");
            command
        },
        {
            let mut command = Command::new("kdialog");
            command.args(["--getcolor", "Pick color"]);
            command
        },
        {
            let mut command = Command::new("zenity");
            command.arg("--color-selection");
            command
        },
    ] {
        if let Some(color) = capture(&mut command) {
            return Ok(color.trim_start_matches('#').to_string());
        }
    }
    bail!("no color picker available")
}

fn main() -> Result<()> {
    let args = Args::parse();
    match args.command {
        Verb::Analyze { file } => println!("{}", analyse_file(&file)?),
        Verb::Color {
            hex,
            mode,
            scheme,
            darkness,
            lightness,
            contrast,
        } => {
            let hex = hex.trim_start_matches('#');
            if hex.len() != 6 || !hex.chars().all(|c| c.is_ascii_hexdigit()) {
                bail!("invalid colour format (use #RRGGBB or RRGGBB)");
            }
            apply(hex, mode, scheme.as_deref(), darkness, lightness, contrast);
        }
        Verb::Json { path, mode } => {
            if !path.is_file() {
                bail!("palette not found: {}", path.display());
            }
            let status = Command::new("matugen")
                .args(["json"])
                .arg(&path)
                .args(["--mode", mode.name()])
                .stdout(Stdio::null())
                .stderr(Stdio::null())
                .status()
                .context("matugen not found")?;
            if !status.success() {
                bail!("matugen failed for {}", path.display());
            }
        }
        Verb::Pick => println!("{}", json!({ "color": pick_color().context("no color selected")? })),
    }
    Ok(())
}
