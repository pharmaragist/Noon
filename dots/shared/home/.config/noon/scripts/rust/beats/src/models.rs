//! Shared data models for beats.

use serde::{Deserialize, Serialize};

pub const LAST_MODIFIED_LAYOUT: &str = "%Y-%m-%dT%H:%M:%SZ";
pub const STATE_PLAY: &str = "play";
pub const STATE_PAUSE: &str = "pause";
pub const STATE_STOP: &str = "stop";

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct Track {
    pub file: String,
    pub title: String,
    pub artist: String,
    pub album: String,
    pub genre: String,
    pub date: String,
    pub track: String,
    pub duration: f64,
    pub last_modified: String,
    pub cover: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct QueueState {
    pub pos: i64,
    pub state: String,
    pub volume: i64,
    pub title: String,
    pub artist: String,
    pub album: String,
    pub position: f64,
    pub duration: f64,
    pub repeat: bool,
    #[serde(rename = "loopTrack")]
    pub loop_track: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct LyricState {
    pub title: String,
    pub artist: String,
    pub text: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Command {
    pub command: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub a: Option<serde_json::Value>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub b: Option<serde_json::Value>,
}
