#!/usr/bin/env python3
"""Schema-driven Text-to-Speech (TTS) provider facade with automatic failover.

Reads provider definitions from a sidecar JSON catalog (`tts_providers_catalog.json`)
and sequences through enabled providers by priority, tracking rate limits / cooldowns
in `$XDG_RUNTIME_DIR/noon-tts-providers-state.json`.

Designed to mirror `stt_providers.py` and stay resilient to schema evolution:
unknown fields, unknown adapters, missing API keys, or malformed entries are
skipped gracefully instead of crashing.
"""

from __future__ import annotations

import argparse
import base64
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
import wave
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Callable

SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_CATALOG_PATH = Path(
    os.environ.get("NOON_TTS_CATALOG", str(SCRIPT_DIR / "tts_providers_catalog.json"))
)
RUNTIME_DIR = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
STATE_FILE = RUNTIME_DIR / "noon-tts-providers-state.json"
DEFAULT_TIMEOUT_SECONDS = 30.0
DEFAULT_USER_AGENT = (
    os.environ.get("NOON_TTS_USER_AGENT", "noon-tts/1.0").strip() or "noon-tts/1.0"
)


class ProviderError(Exception):
    """Base error raised by a provider adapter."""

    def __init__(
        self,
        message: str,
        *,
        status_code: int | None = None,
        rate_limited: bool = False,
        retry_after: float | None = None,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.rate_limited = rate_limited
        self.retry_after = retry_after


@dataclass
class AttemptReport:
    provider_id: str
    status: str  # "ok" | "skipped" | "rate_limited" | "failed"
    model: str | None = None
    voice: str | None = None
    reason: str | None = None
    latency_ms: int | None = None


@dataclass
class SynthesisResult:
    audio_bytes: bytes
    audio_format: str
    provider_id: str | None
    model: str | None
    voice: str | None
    attempts: list[AttemptReport] = field(default_factory=list)

    def to_dict(self, *, include_size: bool = True) -> dict[str, Any]:
        payload: dict[str, Any] = {
            "provider_id": self.provider_id,
            "model": self.model,
            "voice": self.voice,
            "audio_format": self.audio_format,
            "attempts": [
                {
                    "provider_id": a.provider_id,
                    "status": a.status,
                    "model": a.model,
                    "voice": a.voice,
                    "reason": a.reason,
                    "latency_ms": a.latency_ms,
                }
                for a in self.attempts
            ],
        }
        if include_size:
            payload["audio_bytes_len"] = len(self.audio_bytes)
        return payload


def load_catalog(catalog_path: Path = DEFAULT_CATALOG_PATH) -> list[dict[str, Any]]:
    """Safely load and sort provider entries from the sidecar JSON catalog."""
    try:
        raw = json.loads(catalog_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        print(
            f"[tts_providers] Warning: failed to read catalog {catalog_path}: {exc}",
            file=sys.stderr,
        )
        return []

    providers = raw.get("providers") if isinstance(raw, dict) else None
    if not isinstance(providers, list):
        return []

    valid = [
        p for p in providers if isinstance(p, dict) and isinstance(p.get("id"), str)
    ]
    valid.sort(key=lambda p: p.get("recommended_priority", 1000))
    return valid


def load_state(state_path: Path = STATE_FILE) -> dict[str, Any]:
    try:
        data = json.loads(state_path.read_text(encoding="utf-8"))
        return data if isinstance(data, dict) else {}
    except (OSError, json.JSONDecodeError):
        return {}


def save_state(state: dict[str, Any], state_path: Path = STATE_FILE) -> None:
    try:
        state_path.parent.mkdir(parents=True, exist_ok=True)
        tmp = state_path.with_suffix(".tmp")
        tmp.write_text(json.dumps(state, indent=2), encoding="utf-8")
        tmp.replace(state_path)
    except OSError as exc:
        print(
            f"[tts_providers] Warning: failed to write state {state_path}: {exc}",
            file=sys.stderr,
        )


def get_cooldown_remaining(provider_id: str, state: dict[str, Any]) -> float:
    entry = state.get(provider_id)
    if not isinstance(entry, dict):
        return 0.0
    until = entry.get("cooldown_until", 0.0)
    try:
        remaining = float(until) - time.time()
    except (TypeError, ValueError):
        return 0.0
    return max(0.0, remaining)


def mark_cooldown(
    provider_id: str,
    seconds: float,
    reason: str,
    state: dict[str, Any],
    state_path: Path = STATE_FILE,
) -> None:
    now = time.time()
    state[provider_id] = {
        "cooldown_until": now + max(1.0, seconds),
        "reason": reason,
        "updated_at": now,
    }
    save_state(state, state_path)


def parse_retry_after(headers: Any) -> float | None:
    if headers is None:
        return None
    val = headers.get("Retry-After")
    if not val:
        return None
    try:
        return float(val)
    except ValueError:
        return None


def http_post(
    url: str,
    body: bytes,
    headers: dict[str, str],
    *,
    timeout: float = DEFAULT_TIMEOUT_SECONDS,
    rate_limit_code: int = 429,
) -> bytes:
    user_agent = (
        os.environ.get("NOON_TTS_USER_AGENT", DEFAULT_USER_AGENT).strip()
        or DEFAULT_USER_AGENT
    )
    req_headers = {"User-Agent": user_agent, **headers}
    req = urllib.request.Request(url, data=body, headers=req_headers, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return resp.read()
    except urllib.error.HTTPError as exc:
        err_body = ""
        try:
            err_body = exc.read().decode("utf-8", errors="replace").strip()[:300]
        except Exception:
            pass
        is_rate_limit = exc.code == rate_limit_code or exc.code == 429
        retry_after = parse_retry_after(exc.headers)
        raise ProviderError(
            f"HTTP {exc.code}: {err_body or exc.reason}",
            status_code=exc.code,
            rate_limited=is_rate_limit,
            retry_after=retry_after,
        ) from exc
    except (urllib.error.URLError, TimeoutError, OSError) as exc:
        raise ProviderError(f"Network error: {exc}") from exc


def chunk_text(text: str, max_chars: int) -> list[str]:
    """Split text into chunks up to max_chars on sentence/whitespace boundaries."""
    cleaned = text.strip()
    if not cleaned:
        return []
    if max_chars <= 0 or len(cleaned) <= max_chars:
        return [cleaned]

    chunks: list[str] = []
    remaining = cleaned
    while remaining:
        if len(remaining) <= max_chars:
            chunks.append(remaining)
            break
        window = remaining[:max_chars]
        # Prefer sentence boundary, then comma/semicolon, then whitespace
        cut = max(
            window.rfind(". "),
            window.rfind("! "),
            window.rfind("? "),
            window.rfind("\n"),
        )
        if cut >= max_chars // 3:
            cut += 1
        else:
            cut = max(window.rfind(", "), window.rfind("; "), window.rfind(" "))
            if cut < 1:
                cut = max_chars
        part = remaining[:cut].strip()
        if part:
            chunks.append(part)
        remaining = remaining[cut:].strip()
    return chunks


def pcm_to_wav(
    pcm_bytes: bytes,
    *,
    sample_rate: int = 24000,
    channels: int = 1,
    sample_width: int = 2,
) -> bytes:
    """Wrap raw signed PCM bytes in a RIFF WAV container."""
    if pcm_bytes.startswith(b"RIFF"):
        return pcm_bytes
    buf = io.BytesIO()
    with wave.open(buf, "wb") as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(sample_width)
        wf.setframerate(sample_rate)
        wf.writeframes(pcm_bytes)
    return buf.getvalue()


def concat_wavs(wav_parts: list[bytes]) -> bytes:
    """Concatenate multiple WAV byte buffers with matching audio parameters."""
    if len(wav_parts) == 1:
        return wav_parts[0]
    params = None
    frames: list[bytes] = []
    for part in wav_parts:
        with wave.open(io.BytesIO(part), "rb") as wf:
            if params is None:
                params = wf.getparams()
            elif (
                wf.getnchannels() != params.nchannels
                or wf.getsampwidth() != params.sampwidth
                or wf.getframerate() != params.framerate
            ):
                raise ProviderError("Cannot concatenate WAV chunks with mismatched format")
            frames.append(wf.readframes(wf.getnframes()))
    if params is None:
        return b""
    buf = io.BytesIO()
    with wave.open(buf, "wb") as out:
        out.setnchannels(params.nchannels)
        out.setsampwidth(params.sampwidth)
        out.setframerate(params.framerate)
        for data in frames:
            out.writeframes(data)
    return buf.getvalue()


def _first_model(
    provider: dict[str, Any], default: str = "", override: str | None = None
) -> str:
    if override:
        return override
    models = provider.get("models")
    if isinstance(models, list) and models and isinstance(models[0], str):
        return models[0]
    return default


def _default_voice(
    provider: dict[str, Any], default: str = "", override: str | None = None
) -> str:
    if override:
        return override
    dv = provider.get("default_voice")
    if isinstance(dv, str) and dv:
        return dv
    voices = provider.get("voices")
    if isinstance(voices, list) and voices and isinstance(voices[0], str):
        return voices[0]
    return default


def _default_format(
    provider: dict[str, Any], default: str = "wav", override: str | None = None
) -> str:
    if override:
        return override.lower().lstrip(".")
    df = provider.get("default_format")
    if isinstance(df, str) and df:
        return df.lower().lstrip(".")
    return default


def _rest_endpoint(provider: dict[str, Any]) -> str:
    protocols = provider.get("protocols") or {}
    rest = protocols.get("https_rest") or {}
    endpoint = rest.get("endpoint")
    if not isinstance(endpoint, str) or not endpoint:
        raise ProviderError("Missing protocols.https_rest.endpoint in catalog")
    return endpoint


def _env_secret(provider: dict[str, Any], field_name: str = "env_var") -> str | None:
    auth = provider.get("auth") or {}
    env_var = auth.get(field_name)
    if not isinstance(env_var, str) or not env_var:
        return None
    val = os.environ.get(env_var, "").strip()
    return val or None


def adapter_openai_compatible(
    provider: dict[str, Any],
    text: str,
    lang: str,
    voice_override: str | None,
    speed: float,
    fmt_override: str | None,
    timeout: float,
    model_override: str | None,
) -> tuple[bytes, str, str, str]:
    endpoint = _rest_endpoint(provider)
    auth_type = (provider.get("auth") or {}).get("type", "none")
    headers: dict[str, str] = {"Content-Type": "application/json"}
    if auth_type != "none":
        api_key = _env_secret(provider)
        if not api_key:
            raise ProviderError("Missing API key env var")
        headers["Authorization"] = f"Bearer {api_key}"

    model = _first_model(provider, "tts-1", model_override)
    voice = _default_voice(provider, "alloy", voice_override)
    fmt = _default_format(provider, "wav", fmt_override)
    # Groq Orpheus only outputs wav
    if provider.get("id") == "groq":
        fmt = "wav"

    limits = provider.get("limits") or {}
    max_chars = int(limits.get("max_input_chars", 0) or 0)
    parts = chunk_text(text, max_chars) if max_chars > 0 else [text]
    rate_code = int(limits.get("rate_limit_status_code", 429) or 429)

    audio_chunks: list[bytes] = []
    for part in parts:
        payload: dict[str, Any] = {
            "model": model,
            "voice": voice,
            "input": part,
            "response_format": fmt,
        }
        if abs(speed - 1.0) > 1e-3 and provider.get("id") != "groq":
            payload["speed"] = max(0.25, min(4.0, speed))
        audio_chunks.append(
            http_post(
                endpoint,
                json.dumps(payload).encode("utf-8"),
                headers,
                timeout=timeout,
                rate_limit_code=rate_code,
            )
        )

    if len(audio_chunks) == 1:
        audio = audio_chunks[0]
    elif fmt == "wav":
        audio = concat_wavs(audio_chunks)
    else:
        audio = b"".join(audio_chunks)
    return audio, fmt, model, voice


def adapter_google_gemini(
    provider: dict[str, Any],
    text: str,
    lang: str,
    voice_override: str | None,
    speed: float,
    fmt_override: str | None,
    timeout: float,
    model_override: str | None,
) -> tuple[bytes, str, str, str]:
    api_key = _env_secret(provider)
    if not api_key:
        raise ProviderError("Missing GEMINI_API_KEY")
    model = _first_model(provider, "gemini-3.8-flash-tts", model_override)
    voice = _default_voice(provider, "Kore", voice_override)
    endpoint = _rest_endpoint(provider).format(MODEL=model)

    payload = {
        "contents": [{"parts": [{"text": text}]}],
        "generationConfig": {
            "responseModalities": ["AUDIO"],
            "speechConfig": {
                "voiceConfig": {
                    "prebuiltVoiceConfig": {
                        "voiceName": voice,
                    }
                }
            },
        },
    }
    raw = http_post(
        endpoint,
        json.dumps(payload).encode("utf-8"),
        {
            "x-goog-api-key": api_key,
            "Content-Type": "application/json",
        },
        timeout=timeout,
    )
    data = json.loads(raw.decode("utf-8"))
    candidates = data.get("candidates") or []
    if not candidates:
        raise ProviderError("Gemini TTS returned no candidates")
    parts = (candidates[0].get("content") or {}).get("parts") or []
    inline = None
    for part in parts:
        if isinstance(part, dict) and isinstance(part.get("inlineData"), dict):
            inline = part["inlineData"]
            break
    if not inline or not inline.get("data"):
        raise ProviderError("Gemini TTS response missing inlineData audio")

    audio_raw = base64.b64decode(inline["data"])
    mime = str(inline.get("mimeType", "")).lower()
    if "mpeg" in mime or "mp3" in mime:
        return audio_raw, "mp3", model, voice
    if "ogg" in mime:
        return audio_raw, "ogg", model, voice
    rate_match = re.search(r"rate=(\d+)", mime)
    sample_rate = int(rate_match.group(1)) if rate_match else 24000
    wav_bytes = pcm_to_wav(audio_raw, sample_rate=sample_rate)
    return wav_bytes, "wav", model, voice


def adapter_cloudflare_workers_ai(
    provider: dict[str, Any],
    text: str,
    lang: str,
    voice_override: str | None,
    speed: float,
    fmt_override: str | None,
    timeout: float,
    model_override: str | None,
) -> tuple[bytes, str, str, str]:
    api_token = _env_secret(provider, "env_var")
    account_id = _env_secret(provider, "account_id_env_var")
    if not api_token or not account_id:
        raise ProviderError("Missing CLOUDFLARE_API_TOKEN or CLOUDFLARE_ACCOUNT_ID")
    model = _first_model(provider, "@cf/deepgram/aura-2-en", model_override)
    voice = _default_voice(provider, "asteria", voice_override)
    fmt = _default_format(provider, "mp3", fmt_override)
    endpoint = _rest_endpoint(provider).format(ACCOUNT_ID=account_id, MODEL=model)

    payload: dict[str, Any] = {
        "text": text,
        "speaker": voice,
        "encoding": "linear16" if fmt == "wav" else fmt,
    }
    raw = http_post(
        endpoint,
        json.dumps(payload).encode("utf-8"),
        {
            "Authorization": f"Bearer {api_token}",
            "Content-Type": "application/json",
        },
        timeout=timeout,
    )
    # Workers AI returns JSON on error payloads even with HTTP 200 in edge cases
    if raw[:1] == b"{":
        try:
            obj = json.loads(raw.decode("utf-8"))
        except json.JSONDecodeError:
            obj = None
        if isinstance(obj, dict) and obj.get("success") is False:
            raise ProviderError(f"Cloudflare error: {obj.get('errors') or obj}")
    if fmt == "wav" and not raw.startswith(b"RIFF"):
        raw = pcm_to_wav(raw, sample_rate=24000)
    return raw, fmt, model, voice


def adapter_deepgram(
    provider: dict[str, Any],
    text: str,
    lang: str,
    voice_override: str | None,
    speed: float,
    fmt_override: str | None,
    timeout: float,
    model_override: str | None,
) -> tuple[bytes, str, str, str]:
    api_key = _env_secret(provider)
    if not api_key:
        raise ProviderError("Missing DEEPGRAM_API_KEY")
    model = _first_model(provider, "aura-2-thalia-en", model_override)
    voice = voice_override or model
    fmt = _default_format(provider, "mp3", fmt_override)
    endpoint = _rest_endpoint(provider)

    params: dict[str, str] = {"model": voice}
    if fmt == "wav":
        params["encoding"] = "linear16"
        params["container"] = "wav"
    elif fmt == "opus":
        params["encoding"] = "opus"
        params["container"] = "ogg"
    else:
        params["encoding"] = "mp3"
        fmt = "mp3"
    url = f"{endpoint}?{urllib.parse.urlencode(params)}"

    raw = http_post(
        url,
        json.dumps({"text": text}).encode("utf-8"),
        {
            "Authorization": f"Token {api_key}",
            "Content-Type": "application/json",
        },
        timeout=timeout,
    )
    return raw, fmt, voice, voice


def adapter_cartesia(
    provider: dict[str, Any],
    text: str,
    lang: str,
    voice_override: str | None,
    speed: float,
    fmt_override: str | None,
    timeout: float,
    model_override: str | None,
) -> tuple[bytes, str, str, str]:
    api_key = _env_secret(provider)
    if not api_key:
        raise ProviderError("Missing CARTESIA_API_KEY")
    model = _first_model(provider, "sonic-3.6", model_override)
    voice = _default_voice(
        provider, "db6b0ed5-d5d3-463d-ae85-518a07d3c2b4", voice_override
    )
    fmt = _default_format(provider, "wav", fmt_override)
    endpoint = _rest_endpoint(provider)
    api_version = str(provider.get("api_version", "2026-08-14"))

    if fmt == "mp3":
        output_format: dict[str, Any] = {
            "container": "mp3",
            "bit_rate": 128000,
            "sample_rate": 44100,
        }
    else:
        fmt = "wav"
        output_format = {
            "container": "wav",
            "encoding": "pcm_s16le",
            "sample_rate": 44100,
        }

    payload: dict[str, Any] = {
        "model_id": model,
        "transcript": text,
        "voice": {"mode": "id", "id": voice},
        "output_format": output_format,
    }
    if lang:
        payload["language"] = lang

    raw = http_post(
        endpoint,
        json.dumps(payload).encode("utf-8"),
        {
            "X-API-Key": api_key,
            "Cartesia-Version": api_version,
            "Content-Type": "application/json",
        },
        timeout=timeout,
    )
    return raw, fmt, model, voice


def adapter_elevenlabs(
    provider: dict[str, Any],
    text: str,
    lang: str,
    voice_override: str | None,
    speed: float,
    fmt_override: str | None,
    timeout: float,
    model_override: str | None,
) -> tuple[bytes, str, str, str]:
    api_key = _env_secret(provider)
    if not api_key:
        raise ProviderError("Missing ELEVENLABS_API_KEY")
    model = _first_model(provider, "eleven_flash_v2_5", model_override)
    voice = _default_voice(provider, "21m00Tcm4TlvDq8ikWAM", voice_override)
    endpoint = _rest_endpoint(provider).format(VOICE=urllib.parse.quote(voice, safe=""))

    payload: dict[str, Any] = {
        "text": text,
        "model_id": model,
    }
    if abs(speed - 1.0) > 1e-3:
        payload["voice_settings"] = {"speed": max(0.7, min(1.2, speed))}

    raw = http_post(
        endpoint,
        json.dumps(payload).encode("utf-8"),
        {
            "xi-api-key": api_key,
            "Content-Type": "application/json",
            "Accept": "audio/mpeg",
        },
        timeout=timeout,
    )
    return raw, "mp3", model, voice


def adapter_edge_tts(
    provider: dict[str, Any],
    text: str,
    lang: str,
    voice_override: str | None,
    speed: float,
    fmt_override: str | None,
    timeout: float,
    model_override: str | None,
) -> tuple[bytes, str, str, str]:
    local_cfg = (provider.get("protocols") or {}).get("local_cli") or {}
    binary = str(local_cfg.get("binary", "edge-tts"))
    resolved = shutil.which(binary) or str(Path.home() / ".local/bin" / binary)
    if not Path(resolved).is_file():
        raise ProviderError(f"Binary not found: {binary}")
    voice = voice_override or _default_voice(provider, "en-US-AriaNeural")
    rate_pct = int(round((speed - 1.0) * 100))
    rate_str = f"{rate_pct:+d}%"

    with (
        tempfile.NamedTemporaryFile(suffix=".txt", delete=False, mode="w", encoding="utf-8") as txt_tmp,
        tempfile.NamedTemporaryFile(suffix=".mp3", delete=False) as out_tmp,
    ):
        txt_tmp.write(text)
        txt_path = Path(txt_tmp.name)
        out_path = Path(out_tmp.name)
    try:
        proc = subprocess.run(
            [
                resolved,
                "--voice", voice,
                f"--rate={rate_str}",
                "--file", str(txt_path),
                "--write-media", str(out_path),
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            timeout=timeout,
            check=False,
        )
        if proc.returncode != 0:
            err = proc.stderr.decode("utf-8", errors="replace").strip()
            raise ProviderError(f"{binary} exited {proc.returncode}: {err}")
        audio = out_path.read_bytes()
    finally:
        txt_path.unlink(missing_ok=True)
        out_path.unlink(missing_ok=True)
    return audio, "mp3", binary, voice


def adapter_local_espeak_ng(
    provider: dict[str, Any],
    text: str,
    lang: str,
    voice_override: str | None,
    speed: float,
    fmt_override: str | None,
    timeout: float,
    model_override: str | None,
) -> tuple[bytes, str, str, str]:
    local_cfg = (provider.get("protocols") or {}).get("local_cli") or {}
    binary = str(local_cfg.get("binary", "espeak-ng"))
    if shutil.which(binary) is None:
        raise ProviderError(f"Binary not found: {binary}")
    voice = voice_override or lang or _default_voice(provider, "en-us")
    wpm = max(80, min(450, int(round(175 * speed))))

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp_path = Path(tmp.name)
    try:
        proc = subprocess.run(
            [binary, "-v", voice, "-s", str(wpm), "-w", str(tmp_path), "--stdin"],
            input=text.encode("utf-8"),
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            timeout=timeout,
            check=False,
        )
        if proc.returncode != 0:
            err = proc.stderr.decode("utf-8", errors="replace").strip()
            raise ProviderError(f"{binary} exited {proc.returncode}: {err}")
        audio = tmp_path.read_bytes()
    finally:
        tmp_path.unlink(missing_ok=True)
    return audio, "wav", binary, voice


AdapterFn = Callable[
    [
        dict[str, Any],
        str,
        str,
        str | None,
        float,
        str | None,
        float,
        str | None,
    ],
    tuple[bytes, str, str, str],
]

ADAPTERS: dict[str, AdapterFn] = {
    "openai_compatible": adapter_openai_compatible,
    "google_gemini": adapter_google_gemini,
    "cloudflare_workers_ai": adapter_cloudflare_workers_ai,
    "deepgram": adapter_deepgram,
    "cartesia": adapter_cartesia,
    "elevenlabs": adapter_elevenlabs,
    "edge_tts": adapter_edge_tts,
    "local_espeak_ng": adapter_local_espeak_ng,
}


def _is_configured(provider: dict[str, Any]) -> tuple[bool, str | None]:
    if provider.get("adapter") == "edge_tts":
        local_cfg = (provider.get("protocols") or {}).get("local_cli") or {}
        binary = str(local_cfg.get("binary", "edge-tts"))
        resolved = shutil.which(binary) or str(Path.home() / ".local/bin" / binary)
        if not Path(resolved).is_file():
            return False, f"binary {binary} not found"
        return True, None
    if provider.get("adapter") == "local_espeak_ng":
        local_cfg = (provider.get("protocols") or {}).get("local_cli") or {}
        binary = str(local_cfg.get("binary", "espeak-ng"))
        if shutil.which(binary) is None:
            return False, f"binary {binary} not found"
        return True, None
    auth = provider.get("auth") or {}
    auth_type = auth.get("type", "none")
    if auth_type == "none":
        return True, None
    env_var = auth.get("env_var")
    if env_var and not os.environ.get(env_var, "").strip():
        return False, f"env {env_var} not set"
    acct_var = auth.get("account_id_env_var")
    if acct_var and not os.environ.get(acct_var, "").strip():
        return False, f"env {acct_var} not set"
    return True, None


def _is_local_provider(provider: dict[str, Any]) -> bool:
    return (
        provider.get("adapter") == "local_espeak_ng"
        or provider.get("free_tier_type") == "unlimited_local"
    )


def synthesize_with_failover(
    text: str,
    *,
    lang: str = "en",
    voice_override: str | None = None,
    speed: float = 1.0,
    response_format: str | None = None,
    policy: str = "auto",
    model_override: str | None = None,
    catalog_path: Path = DEFAULT_CATALOG_PATH,
    state_path: Path = STATE_FILE,
    timeout: float = DEFAULT_TIMEOUT_SECONDS,
    only_providers: list[str] | None = None,
    before_local: Callable[[], None] | None = None,
    local_endpoint_override: str | None = None,
) -> SynthesisResult:
    """Sequence through catalog providers until one synthesizes audio.

    policy:
      - "auto": try external providers first, fall back to local
      - "local": only use local providers
      - "external": only use external providers (never local)
    """
    providers = load_catalog(catalog_path)
    state = load_state(state_path)
    attempts: list[AttemptReport] = []

    cleaned = text.strip()
    if not cleaned:
        return SynthesisResult(
            audio_bytes=b"",
            audio_format="",
            provider_id=None,
            model=None,
            voice=None,
            attempts=attempts,
        )

    for provider in providers:
        pid = provider["id"]
        if only_providers and pid not in only_providers:
            continue

        is_local = _is_local_provider(provider)
        if policy == "local" and not is_local:
            attempts.append(AttemptReport(pid, "skipped", reason="policy=local"))
            continue
        if policy == "external" and is_local:
            attempts.append(AttemptReport(pid, "skipped", reason="policy=external"))
            continue

        if not provider.get("enabled", True):
            attempts.append(AttemptReport(pid, "skipped", reason="disabled in catalog"))
            continue

        adapter_name = str(provider.get("adapter", ""))
        adapter = ADAPTERS.get(adapter_name)
        if adapter is None:
            attempts.append(
                AttemptReport(
                    pid, "skipped", reason=f"unsupported adapter '{adapter_name}'"
                )
            )
            continue

        configured, missing_reason = _is_configured(provider)
        if not configured:
            attempts.append(AttemptReport(pid, "skipped", reason=missing_reason))
            continue

        cooldown = get_cooldown_remaining(pid, state)
        if cooldown > 0:
            attempts.append(
                AttemptReport(
                    pid, "skipped", reason=f"cooling down ({int(cooldown)}s left)"
                )
            )
            continue

        effective_provider = provider
        if is_local and local_endpoint_override:
            effective_provider = {
                **provider,
                "protocols": {
                    **(provider.get("protocols") or {}),
                    "https_rest": {
                        **((provider.get("protocols") or {}).get("https_rest") or {}),
                        "endpoint": local_endpoint_override,
                    },
                },
            }

        t0 = time.monotonic()
        try:
            if is_local and before_local is not None:
                before_local()
            audio_bytes, audio_format, model, voice = adapter(
                effective_provider,
                cleaned,
                lang,
                voice_override,
                speed,
                response_format,
                timeout,
                model_override,
            )
            elapsed_ms = int((time.monotonic() - t0) * 1000)
            if not audio_bytes:
                raise ProviderError("Provider returned empty audio payload")
            attempts.append(
                AttemptReport(
                    pid, "ok", model=model, voice=voice, latency_ms=elapsed_ms
                )
            )
            return SynthesisResult(
                audio_bytes=audio_bytes,
                audio_format=audio_format,
                provider_id=pid,
                model=model,
                voice=voice,
                attempts=attempts,
            )
        except ProviderError as exc:
            elapsed_ms = int((time.monotonic() - t0) * 1000)
            limits = provider.get("limits") or {}
            default_cd = float(limits.get("default_cooldown_seconds", 300))

            if exc.rate_limited:
                cd = exc.retry_after if exc.retry_after is not None else default_cd
                mark_cooldown(pid, cd, str(exc), state, state_path)
                attempts.append(
                    AttemptReport(
                        pid,
                        "rate_limited",
                        reason=f"{exc} (cooldown {int(cd)}s)",
                        latency_ms=elapsed_ms,
                    )
                )
            else:
                attempts.append(
                    AttemptReport(pid, "failed", reason=str(exc), latency_ms=elapsed_ms)
                )
        except Exception as exc:
            elapsed_ms = int((time.monotonic() - t0) * 1000)
            attempts.append(
                AttemptReport(
                    pid,
                    "failed",
                    reason=f"unexpected error: {exc}",
                    latency_ms=elapsed_ms,
                )
            )

    return SynthesisResult(
        audio_bytes=b"",
        audio_format="",
        provider_id=None,
        model=None,
        voice=None,
        attempts=attempts,
    )


def cmd_status(catalog_path: Path, state_path: Path, as_json: bool) -> int:
    providers = load_catalog(catalog_path)
    state = load_state(state_path)
    rows = []
    for p in providers:
        pid = p["id"]
        configured, missing = _is_configured(p)
        cooldown = get_cooldown_remaining(pid, state)
        adapter_ok = str(p.get("adapter", "")) in ADAPTERS
        rows.append(
            {
                "id": pid,
                "priority": p.get("recommended_priority"),
                "enabled": bool(p.get("enabled", True)),
                "adapter_supported": adapter_ok,
                "configured": configured,
                "missing": missing,
                "cooldown_seconds": int(cooldown),
                "free_tier_type": p.get("free_tier_type"),
                "default_voice": p.get("default_voice"),
                "voices": p.get("voices") or [],
            }
        )

    if as_json:
        print(json.dumps(rows, indent=2))
    else:
        for r in rows:
            ready = (
                r["enabled"]
                and r["adapter_supported"]
                and r["configured"]
                and r["cooldown_seconds"] == 0
            )
            flag = "READY" if ready else "SKIP "
            detail = (
                f"cooldown={r['cooldown_seconds']}s"
                if r["cooldown_seconds"] > 0
                else (
                    r["missing"]
                    or (
                        "disabled"
                        if not r["enabled"]
                        else ("no-adapter" if not r["adapter_supported"] else "ok")
                    )
                )
            )
            print(f"[{flag}] #{r['priority']:>2} {r['id']:<22} ({detail})")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Schema-driven TTS provider facade")
    parser.add_argument("--catalog", type=Path, default=DEFAULT_CATALOG_PATH)
    parser.add_argument("--state", type=Path, default=STATE_FILE)
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_status = sub.add_parser("status", help="Show provider readiness and cooldowns")
    p_status.add_argument("--json", action="store_true")

    sub.add_parser("reset", help="Clear all provider cooldowns")

    p_syn = sub.add_parser(
        "synthesize", help="Synthesize text to an audio file using failover chain"
    )
    p_syn.add_argument("text", help="Text to speak, or '-' to read from stdin")
    p_syn.add_argument("-o", "--output", type=Path, default=None)
    p_syn.add_argument("--lang", default="en")
    p_syn.add_argument("--voice", default=None)
    p_syn.add_argument("--speed", type=float, default=1.0)
    p_syn.add_argument("--format", dest="audio_format", default=None)
    p_syn.add_argument("--model", default=None)
    p_syn.add_argument("--timeout", type=float, default=DEFAULT_TIMEOUT_SECONDS)
    p_syn.add_argument("--json", action="store_true", help="Output full JSON report")
    p_syn.add_argument(
        "--providers", nargs="*", default=None, help="Restrict to specific provider IDs"
    )

    args = parser.parse_args()

    if args.cmd == "status":
        return cmd_status(args.catalog, args.state, args.json)
    if args.cmd == "reset":
        args.state.unlink(missing_ok=True)
        print("Cleared provider cooldown state.")
        return 0
    if args.cmd == "synthesize":
        text = sys.stdin.read() if args.text == "-" else args.text
        result = synthesize_with_failover(
            text,
            lang=args.lang,
            voice_override=args.voice,
            speed=args.speed,
            response_format=args.audio_format,
            model_override=args.model,
            catalog_path=args.catalog,
            state_path=args.state,
            timeout=args.timeout,
            only_providers=args.providers,
        )
        if not result.provider_id:
            if args.json:
                print(json.dumps(result.to_dict(), indent=2))
            else:
                for a in result.attempts:
                    if a.status != "ok":
                        print(
                            f"[tts_providers] {a.provider_id}: {a.status} ({a.reason})",
                            file=sys.stderr,
                        )
                print(
                    "[tts_providers] all providers failed or skipped", file=sys.stderr
                )
            return 1

        out_path = args.output or (RUNTIME_DIR / f"noon-tts.{result.audio_format}")
        out_path.write_bytes(result.audio_bytes)
        if args.json:
            report = result.to_dict()
            report["output"] = str(out_path)
            print(json.dumps(report, indent=2))
        else:
            for a in result.attempts:
                if a.status != "ok":
                    print(
                        f"[tts_providers] {a.provider_id}: {a.status} ({a.reason})",
                        file=sys.stderr,
                    )
            print(
                f"[tts_providers] used {result.provider_id} ({result.model}, {result.voice})",
                file=sys.stderr,
            )
            print(out_path)
        return 0
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
