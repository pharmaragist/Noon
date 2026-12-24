#!/usr/bin/env python3
"""Schema-driven Speech-to-Text (STT) provider facade with automatic failover.

Reads provider definitions from a sidecar JSON catalog (`stt_providers_catalog.json`)
and sequences through enabled providers by priority, tracking rate limits / cooldowns
in `$XDG_RUNTIME_DIR/noon-stt-providers-state.json`.

Designed to be resilient to schema evolution: unknown fields, unknown adapters,
missing API keys, or malformed entries are skipped gracefully instead of crashing.
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Callable

SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_CATALOG_PATH = Path(
    os.environ.get("NOON_STT_CATALOG", str(SCRIPT_DIR / "stt_providers_catalog.json"))
)
RUNTIME_DIR = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
STATE_FILE = RUNTIME_DIR / "noon-stt-providers-state.json"
DEFAULT_TIMEOUT_SECONDS = 30.0
DEFAULT_USER_AGENT = os.environ.get("NOON_STT_USER_AGENT", "noon-stt/1.0").strip() or "noon-stt/1.0"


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
    reason: str | None = None
    latency_ms: int | None = None


@dataclass
class TranscriptionResult:
    text: str
    provider_id: str | None
    model: str | None
    attempts: list[AttemptReport] = field(default_factory=list)

    def to_dict(self) -> dict[str, Any]:
        return {
            "text": self.text,
            "provider_id": self.provider_id,
            "model": self.model,
            "attempts": [
                {
                    "provider_id": a.provider_id,
                    "status": a.status,
                    "model": a.model,
                    "reason": a.reason,
                    "latency_ms": a.latency_ms,
                }
                for a in self.attempts
            ],
        }


# ---------------------------------------------------------------------------
# Sidecar Catalog & Runtime State Helpers
# ---------------------------------------------------------------------------

def load_catalog(catalog_path: Path = DEFAULT_CATALOG_PATH) -> list[dict[str, Any]]:
    """Safely load and sort provider entries from the sidecar JSON catalog."""
    try:
        raw = json.loads(catalog_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        print(f"[stt_providers] Warning: failed to read catalog {catalog_path}: {exc}", file=sys.stderr)
        return []

    providers = raw.get("providers") if isinstance(raw, dict) else None
    if not isinstance(providers, list):
        return []

    valid = [p for p in providers if isinstance(p, dict) and isinstance(p.get("id"), str)]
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
        print(f"[stt_providers] Warning: failed to write state {state_path}: {exc}", file=sys.stderr)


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


# ---------------------------------------------------------------------------
# HTTP / Multipart Utilities (stdlib only)
# ---------------------------------------------------------------------------

def build_multipart_form(
    fields: dict[str, str],
    file_field: str,
    filename: str,
    file_bytes: bytes,
    file_content_type: str = "audio/wav",
) -> tuple[bytes, str]:
    boundary = f"----NoonSTTBoundary{uuid.uuid4().hex}"
    chunks: list[bytes] = []

    for key, value in fields.items():
        chunks.append(f"--{boundary}\r\n".encode())
        chunks.append(f'Content-Disposition: form-data; name="{key}"\r\n\r\n'.encode())
        chunks.append(f"{value}\r\n".encode())

    chunks.append(f"--{boundary}\r\n".encode())
    chunks.append(
        f'Content-Disposition: form-data; name="{file_field}"; filename="{filename}"\r\n'.encode()
    )
    chunks.append(f"Content-Type: {file_content_type}\r\n\r\n".encode())
    chunks.append(file_bytes)
    chunks.append(b"\r\n")
    chunks.append(f"--{boundary}--\r\n".encode())

    return b"".join(chunks), f"multipart/form-data; boundary={boundary}"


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
    user_agent = os.environ.get("NOON_STT_USER_AGENT", DEFAULT_USER_AGENT).strip() or DEFAULT_USER_AGENT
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


# ---------------------------------------------------------------------------
# Provider Adapters
# ---------------------------------------------------------------------------

def _first_model(
    provider: dict[str, Any], default: str = "", override: str | None = None
) -> str:
    if override:
        return override
    models = provider.get("models")
    if isinstance(models, list) and models and isinstance(models[0], str):
        return models[0]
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
    wav_path: Path,
    lang: str,
    timeout: float,
    model_override: str | None = None,
) -> tuple[str, str]:
    api_key = _env_secret(provider)
    if not api_key:
        raise ProviderError("Missing API key env var")
    endpoint = _rest_endpoint(provider)
    model = _first_model(provider, "whisper-large-v3-turbo", model_override)

    fields = {
        "model": model,
        "response_format": "json",
        "temperature": "0",
    }
    if lang:
        fields["language"] = lang

    body, content_type = build_multipart_form(
        fields=fields,
        file_field="file",
        filename=wav_path.name,
        file_bytes=wav_path.read_bytes(),
    )
    raw = http_post(
        endpoint,
        body,
        {
            "Authorization": f"Bearer {api_key}",
            "Content-Type": content_type,
        },
        timeout=timeout,
    )
    data = json.loads(raw.decode("utf-8"))
    return str(data.get("text", "")).strip(), model


def adapter_cloudflare_workers_ai(
    provider: dict[str, Any],
    wav_path: Path,
    lang: str,
    timeout: float,
    model_override: str | None = None,
) -> tuple[str, str]:
    api_token = _env_secret(provider, "env_var")
    account_id = _env_secret(provider, "account_id_env_var")
    if not api_token or not account_id:
        raise ProviderError("Missing CLOUDFLARE_API_TOKEN or CLOUDFLARE_ACCOUNT_ID")
    model = _first_model(provider, "@cf/openai/whisper-large-v3-turbo", model_override)
    endpoint = _rest_endpoint(provider).format(ACCOUNT_ID=account_id, MODEL=model)

    raw = http_post(
        endpoint,
        wav_path.read_bytes(),
        {
            "Authorization": f"Bearer {api_token}",
            "Content-Type": "application/octet-stream",
        },
        timeout=timeout,
    )
    data = json.loads(raw.decode("utf-8"))
    result = data.get("result") or {}
    return str(result.get("text", "")).strip(), model


def adapter_google_gemini(
    provider: dict[str, Any],
    wav_path: Path,
    lang: str,
    timeout: float,
    model_override: str | None = None,
) -> tuple[str, str]:
    api_key = _env_secret(provider)
    if not api_key:
        raise ProviderError("Missing GEMINI_API_KEY")
    model = _first_model(provider, "gemini-2.5-flash", model_override)
    endpoint = _rest_endpoint(provider).format(MODEL=model)

    audio_b64 = base64.b64encode(wav_path.read_bytes()).decode("ascii")
    prompt = "Transcribe the spoken audio verbatim. Return only the transcription text."
    if lang:
        prompt += f" Language hint: {lang}."

    payload = {
        "contents": [
            {
                "parts": [
                    {"text": prompt},
                    {"inlineData": {"mimeType": "audio/wav", "data": audio_b64}},
                ]
            }
        ],
        "generationConfig": {"temperature": 0.0},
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
        return "", model
    parts = (candidates[0].get("content") or {}).get("parts") or []
    text = "".join(str(p.get("text", "")) for p in parts if isinstance(p, dict)).strip()
    return text, model


def adapter_deepgram(
    provider: dict[str, Any],
    wav_path: Path,
    lang: str,
    timeout: float,
    model_override: str | None = None,
) -> tuple[str, str]:
    api_key = _env_secret(provider)
    if not api_key:
        raise ProviderError("Missing DEEPGRAM_API_KEY")
    model = _first_model(provider, "nova-3", model_override)
    endpoint = _rest_endpoint(provider)
    params = {"model": model, "smart_format": "true"}
    if lang:
        params["language"] = lang
    url = f"{endpoint}?{urllib.parse.urlencode(params)}"

    raw = http_post(
        url,
        wav_path.read_bytes(),
        {
            "Authorization": f"Token {api_key}",
            "Content-Type": "audio/wav",
        },
        timeout=timeout,
    )
    data = json.loads(raw.decode("utf-8"))
    channels = ((data.get("results") or {}).get("channels") or [])
    if not channels:
        return "", model
    alts = channels[0].get("alternatives") or []
    text = str(alts[0].get("transcript", "")).strip() if alts else ""
    return text, model


def adapter_wit_ai(
    provider: dict[str, Any],
    wav_path: Path,
    lang: str,
    timeout: float,
    model_override: str | None = None,
) -> tuple[str, str]:
    api_key = _env_secret(provider)
    if not api_key:
        raise ProviderError("Missing WIT_AI_TOKEN")
    endpoint = _rest_endpoint(provider)
    model = _first_model(provider, "wit-dictation", model_override)

    raw = http_post(
        endpoint,
        wav_path.read_bytes(),
        {
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "audio/wav",
        },
        timeout=timeout,
    )
    # Wit.ai /dictation may return newline-delimited JSON objects; take the final text
    decoded = raw.decode("utf-8", errors="replace").strip()
    text = ""
    for chunk in decoded.splitlines():
        chunk = chunk.strip()
        if not chunk:
            continue
        try:
            obj = json.loads(chunk)
            if isinstance(obj, dict) and obj.get("text"):
                text = str(obj["text"]).strip()
        except json.JSONDecodeError:
            pass
    if not text:
        try:
            obj = json.loads(decoded)
            if isinstance(obj, dict):
                text = str(obj.get("text", "")).strip()
        except json.JSONDecodeError:
            pass
    return text, model


def adapter_local_whisper_server(
    provider: dict[str, Any],
    wav_path: Path,
    lang: str,
    timeout: float,
    model_override: str | None = None,
) -> tuple[str, str]:
    endpoint = _rest_endpoint(provider)
    model = _first_model(provider, "local-whisper", model_override)
    body, content_type = build_multipart_form(
        fields={
            "response_format": "text",
            "temperature": "0.0",
            "no_timestamps": "true",
            "no_context": "true",
        },
        file_field="file",
        filename=wav_path.name,
        file_bytes=wav_path.read_bytes(),
    )
    raw = http_post(
        endpoint,
        body,
        {"Content-Type": content_type},
        timeout=timeout,
    )
    return raw.decode("utf-8", errors="replace").strip(), model


AdapterFn = Callable[[dict[str, Any], Path, str, float, str | None], tuple[str, str]]

ADAPTERS: dict[str, AdapterFn] = {
    "openai_compatible": adapter_openai_compatible,
    "cloudflare_workers_ai": adapter_cloudflare_workers_ai,
    "google_gemini": adapter_google_gemini,
    "deepgram": adapter_deepgram,
    "wit_ai": adapter_wit_ai,
    "local_whisper_server": adapter_local_whisper_server,
}


# ---------------------------------------------------------------------------
# Facade / Failover Router
# ---------------------------------------------------------------------------

def _is_configured(provider: dict[str, Any]) -> tuple[bool, str | None]:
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
    return provider.get("adapter") == "local_whisper_server" or provider.get("free_tier_type") == "unlimited_local"


def transcribe_with_failover(
    wav_path: Path,
    *,
    lang: str = "en",
    policy: str = "auto",
    model_override: str | None = None,
    catalog_path: Path = DEFAULT_CATALOG_PATH,
    state_path: Path = STATE_FILE,
    timeout: float = DEFAULT_TIMEOUT_SECONDS,
    only_providers: list[str] | None = None,
    before_local: Callable[[], None] | None = None,
    local_endpoint_override: str | None = None,
) -> TranscriptionResult:
    """Sequence through catalog providers until one succeeds.

    policy:
      - "auto": try external providers first, fall back to local
      - "local": only use local providers
      - "external": only use external providers (never local)
    """
    providers = load_catalog(catalog_path)
    state = load_state(state_path)
    attempts: list[AttemptReport] = []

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
                AttemptReport(pid, "skipped", reason=f"unsupported adapter '{adapter_name}'")
            )
            continue

        configured, missing_reason = _is_configured(provider)
        if not configured:
            attempts.append(AttemptReport(pid, "skipped", reason=missing_reason))
            continue

        cooldown = get_cooldown_remaining(pid, state)
        if cooldown > 0:
            attempts.append(
                AttemptReport(pid, "skipped", reason=f"cooling down ({int(cooldown)}s left)")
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
            text, model = adapter(effective_provider, wav_path, lang, timeout, model_override)
            elapsed_ms = int((time.monotonic() - t0) * 1000)
            attempts.append(AttemptReport(pid, "ok", model=model, latency_ms=elapsed_ms))
            return TranscriptionResult(text=text, provider_id=pid, model=model, attempts=attempts)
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

    return TranscriptionResult(text="", provider_id=None, model=None, attempts=attempts)


# ---------------------------------------------------------------------------
# CLI Entrypoint
# ---------------------------------------------------------------------------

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
            }
        )

    if as_json:
        print(json.dumps(rows, indent=2))
    else:
        for r in rows:
            ready = r["enabled"] and r["adapter_supported"] and r["configured"] and r["cooldown_seconds"] == 0
            flag = "READY" if ready else "SKIP "
            detail = (
                f"cooldown={r['cooldown_seconds']}s"
                if r["cooldown_seconds"] > 0
                else (r["missing"] or ("disabled" if not r["enabled"] else ("no-adapter" if not r["adapter_supported"] else "ok")))
            )
            print(f"[{flag}] #{r['priority']:>2} {r['id']:<22} ({detail})")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Schema-driven STT provider facade")
    parser.add_argument("--catalog", type=Path, default=DEFAULT_CATALOG_PATH)
    parser.add_argument("--state", type=Path, default=STATE_FILE)
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_status = sub.add_parser("status", help="Show provider readiness and cooldowns")
    p_status.add_argument("--json", action="store_true")

    sub.add_parser("reset", help="Clear all provider cooldowns")

    p_trans = sub.add_parser("transcribe", help="Transcribe a WAV file using failover chain")
    p_trans.add_argument("wav", type=Path)
    p_trans.add_argument("--lang", default="en")
    p_trans.add_argument("--timeout", type=float, default=DEFAULT_TIMEOUT_SECONDS)
    p_trans.add_argument("--json", action="store_true", help="Output full JSON report")
    p_trans.add_argument("--providers", nargs="*", default=None, help="Restrict to specific provider IDs")

    args = parser.parse_args()

    if args.cmd == "status":
        return cmd_status(args.catalog, args.state, args.json)
    if args.cmd == "reset":
        args.state.unlink(missing_ok=True)
        print("Cleared provider cooldown state.")
        return 0
    if args.cmd == "transcribe":
        if not args.wav.is_file():
            print(f"Audio file not found: {args.wav}", file=sys.stderr)
            return 1
        result = transcribe_with_failover(
            args.wav,
            lang=args.lang,
            catalog_path=args.catalog,
            state_path=args.state,
            timeout=args.timeout,
            only_providers=args.providers,
        )
        if args.json:
            print(json.dumps(result.to_dict(), indent=2))
        else:
            for a in result.attempts:
                if a.status != "ok":
                    print(f"[stt_providers] {a.provider_id}: {a.status} ({a.reason})", file=sys.stderr)
            if result.provider_id:
                print(f"[stt_providers] used {result.provider_id} ({result.model})", file=sys.stderr)
                print(result.text)
            else:
                print("[stt_providers] all providers failed or skipped", file=sys.stderr)
                return 1
        return 0
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
