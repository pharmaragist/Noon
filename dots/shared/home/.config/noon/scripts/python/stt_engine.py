import argparse
import os
import signal
import socket
import subprocess
import sys
import time
from pathlib import Path

RUNTIME_DIR = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
PID_FILE = RUNTIME_DIR / "noon-stt.pid"
SERVER_PID_FILE = RUNTIME_DIR / "noon-whisper-server.pid"
SERVER_LOG_FILE = RUNTIME_DIR / "noon-whisper-server.log"
WAV_FILE = RUNTIME_DIR / "noon-stt.wav"
DEFAULT_SERVER = str(Path.home() / ".local/bin/whisper-server")
DEFAULT_MODEL = str(Path.home() / ".local/share/noon/models/ggml-small.en-q5_1.bin")
DEFAULT_PORT = 8178
DEFAULT_VK_DEVICE = "0"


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


def transcribe(server_bin, model, lang, port, vk_device, copy=False, type_text=False):
    if not WAV_FILE.exists():
        return
    try:
        ensure_server(server_bin, model, lang, port, vk_device)
        res = subprocess.run(
            [
                "curl", "-sS",
                "-F", f"file=@{WAV_FILE}",
                "-F", "response_format=text",
                "-F", "temperature=0.0",
                "-F", "no_timestamps=true",
                "-F", "no_context=true",
                f"http://127.0.0.1:{port}/inference",
            ],
            capture_output=True,
            text=True,
            check=False,
        )
        if res.returncode != 0:
            fail(res.stderr.strip() or "curl inference failed")
        text = res.stdout.strip()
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
    parser.add_argument("action", choices=["start", "stop", "toggle", "cancel", "ensure-server", "stop-server"])
    parser.add_argument("--source", default=None)
    parser.add_argument("--server", default=DEFAULT_SERVER)
    parser.add_argument("--model", default=DEFAULT_MODEL)
    parser.add_argument("--lang", default="en")
    parser.add_argument("--port", type=int, default=DEFAULT_PORT)
    parser.add_argument("--vk-device", default=DEFAULT_VK_DEVICE)
    parser.add_argument("--copy", action="store_true")
    parser.add_argument("--type", action="store_true")
    args = parser.parse_args()

    if args.action == "ensure-server":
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
        transcribe(args.server, args.model, args.lang, args.port, args.vk_device, args.copy, args.type)
    elif args.action == "toggle":
        if read_pid(PID_FILE) is not None:
            stop_pid(PID_FILE, signal.SIGINT, wait=1.0)
            transcribe(args.server, args.model, args.lang, args.port, args.vk_device, args.copy, args.type)
        else:
            start_recording(args.source)


if __name__ == "__main__":
    main()
