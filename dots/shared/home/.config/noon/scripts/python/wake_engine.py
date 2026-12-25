#!/usr/bin/env python3
import argparse
import array
from collections import deque
import ctypes
import fcntl
import json
import math
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import wave
from pathlib import Path

RUNTIME_DIR = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
PID_FILE = RUNTIME_DIR / "noon-wake.pid"
REC_PID_FILE = RUNTIME_DIR / "noon-wake-rec.pid"
CHIME_WAV = RUNTIME_DIR / "noon-wake-chime.wav"
EXIT_CHIME_WAV = RUNTIME_DIR / "noon-exit-chime.wav"
DEFAULT_VENV_PYTHON = Path.home() / ".local/share/noon/wake-venv/bin/python"
DEFAULT_MODEL_DIR = Path.home() / ".local/share/noon/models/sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01"
DEFAULT_KEYWORDS = "hey noon,ok noon,okay noon"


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


def acquire_pid_lock(path):
    """Acquire an exclusive kernel flock on path, write our PID, and return the open fd (or None if locked)."""
    fd = os.open(str(path), os.O_CREAT | os.O_RDWR, 0o600)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        os.close(fd)
        return None
    os.ftruncate(fd, 0)
    os.lseek(fd, 0, os.SEEK_SET)
    os.write(fd, f"{os.getpid()}\n".encode("ascii"))
    os.fsync(fd)
    return fd


def release_pid_lock(fd, path):
    if fd is None:
        return
    try:
        if read_pid(path) == os.getpid():
            path.unlink(missing_ok=True)
    finally:
        try:
            fcntl.flock(fd, fcntl.LOCK_UN)
        except OSError:
            pass
        try:
            os.close(fd)
        except OSError:
            pass


def stop_pid(path, sig, wait=0.5):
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


def ensure_chime_wav(down=False):
    """Generate a subtle two-tone chime (rising C5->G5 for wake, descending G5->C5 for bye)."""
    path = EXIT_CHIME_WAV if down else CHIME_WAV
    if path.is_file() and path.stat().st_size > 1000:
        return path

    sr = 24000
    notes = (
        [
            (783.99, 0.000, 0.110, 0.20),  # G5
            (523.25, 0.080, 0.175, 0.20),  # C5
        ]
        if down
        else [
            (523.25, 0.000, 0.115, 0.22),  # C5
            (783.99, 0.085, 0.170, 0.20),  # G5
        ]
    )
    total_samples = int(sr * 0.28)
    buf = [0.0] * total_samples

    for freq, start_s, dur_s, amp in notes:
        start_i = int(start_s * sr)
        n_samp = int(dur_s * sr)
        attack = max(1, int(0.012 * sr))
        for i in range(n_samp):
            idx = start_i + i
            if idx >= total_samples:
                break
            t = i / sr
            if i < attack:
                env = 0.5 * (1.0 - math.cos(math.pi * i / attack))
            else:
                decay_frac = (i - attack) / max(1, n_samp - attack)
                env = math.pow(1.0 - decay_frac, 1.8)
            val = (math.sin(2.0 * math.pi * freq * t) + 0.15 * math.sin(4.0 * math.pi * freq * t)) * amp * env
            buf[idx] += val

    pcm = array.array("h", (max(-32767, min(32767, int(v * 32767))) for v in buf))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())
    return path


def play_chime(wait=False, down=False):
    wav = ensure_chime_wav(down=down)
    for player in ("pw-play", "paplay", "aplay"):
        if shutil.which(player):
            cmd = [player, "-q", str(wav)] if player == "aplay" else [player, str(wav)]
            proc = subprocess.Popen(
                cmd,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                start_new_session=True,
            )
            if wait:
                proc.wait()
            return True
    return False


def ensure_venv_exec():
    """Re-exec under isolated wake-venv when sherpa_onnx is not available in current Python."""
    try:
        import sentencepiece  # noqa: F401
        import sherpa_onnx  # noqa: F401
        return
    except ImportError:
        pass
    venv_py = Path(os.environ.get("NOON_WAKE_VENV_PYTHON", str(DEFAULT_VENV_PYTHON)))
    if not venv_py.is_file():
        fail(f"wake-word venv not found at {venv_py} (install sherpa-onnx + sentencepiece)")
    if os.path.abspath(sys.executable) == os.path.abspath(str(venv_py)):
        fail("sherpa-onnx or sentencepiece missing inside wake-venv")
    os.execv(str(venv_py), [str(venv_py), *sys.argv])


def model_files(model_dir):
    d = Path(model_dir)
    files = {
        "encoder": d / "encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx",
        "decoder": d / "decoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx",
        "joiner": d / "joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx",
        "tokens": d / "tokens.txt",
        "bpe": d / "bpe.model",
    }
    missing = [k for k, p in files.items() if not p.is_file()]
    return files, missing


def build_keywords_file(bpe_path, phrases, boost, threshold):
    import sentencepiece as spm

    sp = spm.SentencePieceProcessor(model_file=str(bpe_path))
    lines = []
    for raw in phrases:
        phrase = raw.strip()
        if not phrase:
            continue
        pieces = sp.encode(phrase.upper(), out_type=str)
        if not pieces:
            continue
        label = "_".join(phrase.lower().split())
        lines.append(f"{' '.join(pieces)} :{boost:.2f} #{threshold:.2f} @{label}")
    if not lines:
        fail("no valid wake-word phrases provided")
    tmp = tempfile.NamedTemporaryFile("w", encoding="utf-8", prefix="noon-kws-", suffix=".txt", delete=False)
    tmp.write("\n".join(lines) + "\n")
    tmp.close()
    return Path(tmp.name)


def create_spotter(model_dir, phrases, boost, threshold, num_threads=1):
    import sherpa_onnx

    files, missing = model_files(model_dir)
    if missing:
        fail(f"missing KWS model files in {model_dir}: {', '.join(missing)}")

    kw_file = build_keywords_file(files["bpe"], phrases, boost, threshold)
    spotter = sherpa_onnx.KeywordSpotter(
        tokens=str(files["tokens"]),
        encoder=str(files["encoder"]),
        decoder=str(files["decoder"]),
        joiner=str(files["joiner"]),
        num_threads=num_threads,
        keywords_file=str(kw_file),
        keywords_score=boost,
        keywords_threshold=threshold,
        provider="cpu",
    )
    return spotter, kw_file


def _set_pdeathsig(sig=signal.SIGTERM):
    try:
        ctypes.CDLL("libc.so.6").prctl(1, int(sig))
    except Exception:
        pass


def cmd_listen(args):
    ensure_venv_exec()
    _set_pdeathsig(signal.SIGTERM)
    lock_fd = acquire_pid_lock(PID_FILE)
    if lock_fd is None:
        if args.replace:
            stop_pid(PID_FILE, signal.SIGTERM, wait=1.0)
            stop_pid(REC_PID_FILE, signal.SIGINT, wait=0.5)
            lock_fd = acquire_pid_lock(PID_FILE)
        if lock_fd is None:
            print("[wake_engine] already running (pid locked)", file=sys.stderr, flush=True)
            return
    stop_pid(REC_PID_FILE, signal.SIGINT, wait=0.5)

    running = True

    def _handle_stop(signum, frame):
        nonlocal running
        running = False
        stop_pid(REC_PID_FILE, signal.SIGINT, wait=0.3)

    signal.signal(signal.SIGTERM, _handle_stop)
    signal.signal(signal.SIGINT, _handle_stop)

    phrases = [p.strip() for p in args.keywords.split(",") if p.strip()]
    spotter, kw_file = create_spotter(
        args.model_dir, phrases, args.boost, args.threshold, num_threads=args.threads
    )
    if not running:
        kw_file.unlink(missing_ok=True)
        release_pid_lock(lock_fd, PID_FILE)
        return
    stream = spotter.create_stream()

    sample_rate = 16000
    chunk_ms = 100
    chunk_samples = sample_rate * chunk_ms // 1000  # 1600
    chunk_bytes = chunk_samples * 2  # 3200

    cmd = [
        "pw-record",
        f"--rate={sample_rate}",
        "--channels=1",
        "--format=s16",
        "--raw",
        f"--latency={chunk_ms}ms",
    ]
    if args.source:
        cmd += ["--target", args.source]
    cmd.append("-")

    proc = subprocess.Popen(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        preexec_fn=_set_pdeathsig,
    )
    REC_PID_FILE.write_text(str(proc.pid))

    # High-pass filter (~310 Hz cutoff at 16 kHz) + silence-gated inference so idle CPU stays near 0%.
    alpha = 0.88
    alpha_probe = 0.60  # ~310 Hz cutoff at 4 kHz strided probe rate
    prev_x = 0.0
    prev_y = 0.0
    probe_x = 0.0
    probe_y = 0.0
    last_trigger = 0.0
    noise_floor = 0.004
    pre_roll = deque(maxlen=4)  # 400 ms pre-speech context
    active_chunks = 0
    awake = False
    chunk_idx = 0

    print("[wake_engine] listening", file=sys.stderr, flush=True)

    try:
        while running:
            buf = proc.stdout.read(chunk_bytes)
            if not buf or len(buf) < chunk_bytes:
                break
            pcm = array.array("h")
            pcm.frombytes(buf)
            chunk_idx += 1

            # Skip initial 300 ms mic-open transient
            if chunk_idx <= 3:
                continue

            # Fast 1-in-4 strided HPF energy probe while sleeping to minimize idle Python loop cost
            if active_chunks == 0:
                sq = 0.0
                for s in pcm[::4]:
                    x = s / 32768.0
                    y = alpha_probe * (probe_y + x - probe_x)
                    probe_x = x
                    probe_y = y
                    sq += y * y
                probe_rms = math.sqrt(sq / (chunk_samples // 4))
                if chunk_idx <= 5:
                    noise_floor = max(0.0015, min(0.04, probe_rms))
                    pre_roll.append(pcm)
                    continue
                thresh = max(0.012, noise_floor * 2.8)
                if probe_rms < thresh:
                    if probe_rms < noise_floor:
                        noise_floor = max(0.0015, 0.90 * noise_floor + 0.10 * probe_rms)
                    else:
                        noise_floor = min(0.04, 0.985 * noise_floor + 0.015 * probe_rms)
                    pre_roll.append(pcm)
                    if awake:
                        spotter.reset_stream(stream)
                        awake = False
                    continue

            # Speech detected or in hangover window: run full-rate HPF + sherpa-onnx decoding
            if not awake:
                awake = True
                for prev_pcm in pre_roll:
                    pf = [0.0] * len(prev_pcm)
                    for i, s in enumerate(prev_pcm):
                        x = s / 32768.0
                        y = alpha * (prev_y + x - prev_x)
                        prev_x = x
                        prev_y = y
                        pf[i] = y
                    stream.accept_waveform(sample_rate, pf)
                pre_roll.clear()

            floats = [0.0] * chunk_samples
            sq = 0.0
            for i, s in enumerate(pcm):
                x = s / 32768.0
                y = alpha * (prev_y + x - prev_x)
                prev_x = x
                prev_y = y
                floats[i] = y
                sq += y * y
            rms = math.sqrt(sq / chunk_samples)
            if rms >= max(0.010, noise_floor * 2.5):
                active_chunks = 20  # 2.0 s hangover after speech
            elif active_chunks > 0:
                active_chunks -= 1

            stream.accept_waveform(sample_rate, floats)
            while spotter.is_ready(stream):
                spotter.decode_stream(stream)
            result = spotter.get_result(stream).strip().replace("_", " ")
            if result:
                now = time.monotonic()
                spotter.reset_stream(stream)
                active_chunks = 0
                awake = False
                if now - last_trigger >= args.cooldown:
                    last_trigger = now
                    if args.chime:
                        play_chime(wait=False)
                    print(
                        json.dumps({"event": "wake", "keyword": result, "ts": time.time()}),
                        flush=True,
                    )
                    if args.once:
                        break
    finally:
        stop_pid(REC_PID_FILE, signal.SIGINT, wait=0.5)
        if proc.stdout:
            try:
                proc.stdout.close()
            except OSError:
                pass
        try:
            proc.wait(timeout=0.5)
        except subprocess.TimeoutExpired:
            proc.kill()
        release_pid_lock(lock_fd, PID_FILE)
        kw_file.unlink(missing_ok=True)


def cmd_test_wav(args):
    ensure_venv_exec()
    phrases = [p.strip() for p in args.keywords.split(",") if p.strip()]
    spotter, kw_file = create_spotter(args.model_dir, phrases, args.boost, args.threshold)
    try:
        with wave.open(args.wav, "rb") as wf:
            sr = wf.getframerate()
            n_ch = wf.getnchannels()
            raw = wf.readframes(wf.getnframes())
        pcm = array.array("h")
        pcm.frombytes(raw)
        if n_ch > 1:
            pcm = pcm[::n_ch]
        floats = [s / 32768.0 for s in pcm]
        stream = spotter.create_stream()
        stream.accept_waveform(sr, floats)
        # Pad 0.5s silence tail so transducer flushes final tokens
        stream.accept_waveform(sr, [0.0] * (sr // 2))
        stream.input_finished()
        hits = []
        while spotter.is_ready(stream):
            spotter.decode_stream(stream)
            r = spotter.get_result(stream).strip().replace("_", " ")
            if r:
                hits.append(r)
                spotter.reset_stream(stream)
        print(json.dumps({"wav": args.wav, "hits": hits}))
    finally:
        kw_file.unlink(missing_ok=True)


def cmd_status(args):
    venv_py = Path(os.environ.get("NOON_WAKE_VENV_PYTHON", str(DEFAULT_VENV_PYTHON)))
    _, missing = model_files(args.model_dir)
    info = {
        "venv_ready": venv_py.is_file(),
        "model_dir": str(args.model_dir),
        "model_ready": len(missing) == 0,
        "missing_files": missing,
        "running_pid": read_pid(PID_FILE),
        "keywords": [p.strip() for p in args.keywords.split(",") if p.strip()],
    }
    print(json.dumps(info, indent=2))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=["listen", "stop", "chime", "status", "test-wav"])
    parser.add_argument("wav", nargs="?", default=None)
    parser.add_argument("--source", default=None)
    parser.add_argument("--model-dir", default=os.environ.get("NOON_WAKE_MODEL_DIR", str(DEFAULT_MODEL_DIR)))
    parser.add_argument("--keywords", default=DEFAULT_KEYWORDS)
    parser.add_argument("--threshold", type=float, default=0.12)
    parser.add_argument("--boost", type=float, default=2.4)
    parser.add_argument("--cooldown", type=float, default=2.5)
    parser.add_argument("--threads", type=int, default=1)
    parser.add_argument("--chime", action="store_true")
    parser.add_argument("--down", action="store_true")
    parser.add_argument("--once", action="store_true")
    parser.add_argument("--replace", action="store_true", help="Stop any existing locked listener before starting")
    args = parser.parse_args()

    if args.action == "status":
        cmd_status(args)
    elif args.action == "stop":
        stop_pid(PID_FILE, signal.SIGTERM, wait=0.5)
        stop_pid(REC_PID_FILE, signal.SIGINT, wait=0.5)
    elif args.action == "chime":
        play_chime(wait=True, down=args.down)
    elif args.action == "test-wav":
        if not args.wav:
            fail("test-wav requires a path to a 16kHz WAV file")
        cmd_test_wav(args)
    elif args.action == "listen":
        cmd_listen(args)


if __name__ == "__main__":
    main()
