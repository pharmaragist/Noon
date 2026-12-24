import argparse
import os
import signal
import socket
import subprocess
import sys
import time
from pathlib import Path

from stt_providers import cmd_status, transcribe_with_failover

RUNTIME_DIR = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
PID_FILE = RUNTIME_DIR / "noon-stt.pid"
SERVER_PID_FILE = RUNTIME_DIR / "noon-whisper-server.pid"
SERVER_LOG_FILE = RUNTIME_DIR / "noon-whisper-server.log"
WAV_FILE = RUNTIME_DIR / "noon-stt.wav"
DEFAULT_SERVER = str(Path.home() / ".local/bin/whisper-server")
DEFAULT_MODEL = str(Path.home() / ".local/share/noon/models/ggml-small.en-q5_1.bin")
DEFAULT_PORT = 8178
DEFAULT_VK_DEVICE = "0"
DEFAULT_POLICY = os.environ.get("NOON_STT_POLICY", "external").strip().lower() or "external"
DEFAULT_PROVIDER = os.environ.get("NOON_STT_PROVIDER", "").strip() or None
DEFAULT_PROVIDER_MODEL = os.environ.get("NOON_STT_MODEL", "").strip() or None


def fail(msg):
    print(msg, file=sys.stderr, flush=True)
    raise SystemExit(1)


def is_alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


def read_pid(path):
    try:
        pid = int(path.read_text().strip())
        return pid if is_alive(pid) else None
    except (OSError, ValueError):
        return None


def stop_pid(path, sig, wait=0.0):
    pid = read_pid(path)
    path.unlink(missing_ok=True)
    if pid is None:
        return False
    try:
        os.kill(pid, sig)
        deadline = time.monotonic() + wait
        while wait > 0 and is_alive(pid) and time.monotonic() < deadline:
            time.sleep(0.02)
        if wait > 0 and is_alive(pid):
            os.kill(pid, signal.SIGKILL)
    except OSError:
        pass
    return True


def server_ready(port):
    try:
        with socket.create_connection(("127.0.0.1", port), timeout=0.25):
            return True
    except OSError:
        return False


def ensure_server(server_bin, model, lang, port, vk_device):
    if server_ready(port):
        return
    if not Path(server_bin).is_file():
        fail(f"whisper-server not found: {server_bin}")
    if not Path(model).is_file():
        fail(f"model not found: {model}")

    env = os.environ.copy()
    if vk_device != "":
        env["GGML_VK_VISIBLE_DEVICES"] = str(vk_device)

    log = SERVER_LOG_FILE.open("w")
    proc = subprocess.Popen(
        [
            server_bin,
            "-m", model,
            "-l", lang,
            "--host", "127.0.0.1",
            "--port", str(port),
            "-fa",
            "-bs", "1",
            "-bo", "1",
            "-nt",
        ],
        env=env,
        stdout=log,
        stderr=subprocess.STDOUT,
        start_new_session=True,
    )
    log.close()
    SERVER_PID_FILE.write_text(str(proc.pid))

    for _ in range(150):
        if server_ready(port):
            return
        if proc.poll() is not None:
            SERVER_PID_FILE.unlink(missing_ok=True)
            fail(f"whisper-server exited during startup (see {SERVER_LOG_FILE})")
        time.sleep(0.05)
    fail(f"whisper-server timed out waiting for port (see {SERVER_LOG_FILE})")


def start_recording(source=None):
    stop_pid(PID_FILE, signal.SIGINT, wait=1.0)
    WAV_FILE.unlink(missing_ok=True)
    cmd = ["pw-record", "--rate=16000", "--channels=1", "--format=s16"]
    if source:
        cmd += ["--target", source]
    cmd.append(str(WAV_FILE))
    proc = subprocess.Popen(
        cmd,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    PID_FILE.write_text(str(proc.pid))


def transcribe(
    server_bin,
    model,
    lang,
    port,
    vk_device,
    copy=False,
    type_text=False,
    policy=DEFAULT_POLICY,
    provider=DEFAULT_PROVIDER,
    provider_model=DEFAULT_PROVIDER_MODEL,
):
    if not WAV_FILE.exists():
        return
    try:
        only_providers = [p.strip() for p in provider.split(",") if p.strip()] if provider else None
        result = transcribe_with_failover(
            WAV_FILE,
            lang=lang,
            policy=policy,
            model_override=provider_model,
            only_providers=only_providers,
            before_local=lambda: ensure_server(server_bin, model, lang, port, vk_device),
            local_endpoint_override=f"http://127.0.0.1:{port}/inference",
        )
        for attempt in result.attempts:
            if attempt.status in ("rate_limited", "failed"):
                print(
                    f"[stt_engine] {attempt.provider_id}: {attempt.status} ({attempt.reason})",
                    file=sys.stderr,
                    flush=True,
                )
        if not result.provider_id:
            fail("all STT providers failed or were skipped (check `stt_engine.py status`)")
        print(
            f"[stt_engine] transcribed via {result.provider_id} ({result.model})",
            file=sys.stderr,
            flush=True,
        )
        text = result.text.strip()
    finally:
        WAV_FILE.unlink(missing_ok=True)

    if not text:
        return
    if copy:
        subprocess.run(["wl-copy"], input=text, text=True, check=False)
    if type_text:
        subprocess.run(["wtype", text], check=False)
    print(text, flush=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "action",
        choices=["start", "stop", "toggle", "cancel", "ensure-server", "stop-server", "status"],
    )
    parser.add_argument("--source", default=None)
    parser.add_argument("--server", default=DEFAULT_SERVER)
    parser.add_argument("--model", default=DEFAULT_MODEL)
    parser.add_argument("--lang", default="en")
    parser.add_argument("--port", type=int, default=DEFAULT_PORT)
    parser.add_argument("--vk-device", default=DEFAULT_VK_DEVICE)
    parser.add_argument("--policy", choices=["auto", "local", "external"], default=DEFAULT_POLICY)
    parser.add_argument("--provider", default=DEFAULT_PROVIDER, help="Comma-separated provider IDs to restrict to")
    parser.add_argument("--provider-model", default=DEFAULT_PROVIDER_MODEL, help="Override model requested from provider")
    parser.add_argument("--copy", action="store_true")
    parser.add_argument("--type", action="store_true")
    args = parser.parse_args()

    if args.action == "status":
        print(f"Policy: {args.policy} | Provider filter: {args.provider or 'any'} | Model override: {args.provider_model or 'default'}")
        raise SystemExit(cmd_status(
            Path(os.environ.get("NOON_STT_CATALOG", str(Path(__file__).resolve().parent / "stt_providers_catalog.json"))),
            RUNTIME_DIR / "noon-stt-providers-state.json",
            as_json=False,
        ))
    elif args.action == "ensure-server":
        if args.policy == "external":
            print("[stt_engine] skipping whisper-server startup (policy=external)", file=sys.stderr, flush=True)
        else:
            ensure_server(args.server, args.model, args.lang, args.port, args.vk_device)
    elif args.action == "stop-server":
        stop_pid(SERVER_PID_FILE, signal.SIGTERM)
    elif args.action == "start":
        start_recording(args.source)
    elif args.action == "cancel":
        stop_pid(PID_FILE, signal.SIGINT, wait=1.0)
        WAV_FILE.unlink(missing_ok=True)
    elif args.action == "stop":
        stop_pid(PID_FILE, signal.SIGINT, wait=1.0)
        transcribe(
            args.server,
            args.model,
            args.lang,
            args.port,
            args.vk_device,
            args.copy,
            args.type,
            args.policy,
            args.provider,
            args.provider_model,
        )
    elif args.action == "toggle":
        if read_pid(PID_FILE) is not None:
            stop_pid(PID_FILE, signal.SIGINT, wait=1.0)
            transcribe(
                args.server,
                args.model,
                args.lang,
                args.port,
                args.vk_device,
                args.copy,
                args.type,
                args.policy,
                args.provider,
                args.provider_model,
            )
        else:
            start_recording(args.source)


if __name__ == "__main__":
    main()
