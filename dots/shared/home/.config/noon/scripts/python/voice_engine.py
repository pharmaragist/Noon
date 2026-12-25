#!/usr/bin/env python3
"""Unified PID-locked Unix socket daemon for Noon STT + TTS + PCM VAD."""

import argparse
import array
from collections import deque
from contextlib import contextmanager, redirect_stdout
import ctypes
import fcntl
import io
import json
import math
import os
from pathlib import Path
import selectors
import shutil
import signal
import socket
import subprocess
import sys
import threading
import time
import wave

import stt_providers
import tts_providers

RUNTIME_DIR = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
SOCK_PATH = RUNTIME_DIR / "noon-voice.sock"
LOCK_FILE = RUNTIME_DIR / "noon-voice.lock"
SERVER_PID_FILE = RUNTIME_DIR / "noon-whisper-server.pid"
SERVER_LOG_FILE = RUNTIME_DIR / "noon-whisper-server.log"
WAV_FILE = RUNTIME_DIR / "noon-stt.wav"
TTS_AUDIO_BASE = RUNTIME_DIR / "noon-tts"

DEFAULT_SERVER = str(Path.home() / ".local/bin/whisper-server")
DEFAULT_MODEL = str(Path.home() / ".local/share/noon/models/ggml-small.en-q5_1.bin")
DEFAULT_PORT = 8178
DEFAULT_VK_DEVICE = "0"


def is_alive(pid: int) -> bool:
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


def read_pid(path: Path) -> int | None:
    try:
        pid = int(path.read_text().strip())
        return pid if is_alive(pid) else None
    except (OSError, ValueError):
        return None


def stop_pid(path: Path, sig: int, wait: float = 0.5) -> bool:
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


def _read_lock_pid(path: Path) -> int | None:
    try:
        pid = int(path.read_text().strip())
        return pid if pid != os.getpid() and is_alive(pid) else None
    except (OSError, ValueError):
        return None


@contextmanager
def pid_lock(path: Path = LOCK_FILE, *, preempt: bool = True, timeout: float = 1.5):
    """Exclusive flock-based PID lock. Preempts any existing daemon via SIGTERM."""
    path.parent.mkdir(parents=True, exist_ok=True)
    fd = os.open(str(path), os.O_CREAT | os.O_RDWR, 0o600)
    acquired = False
    try:
        deadline = time.monotonic() + timeout
        escalated = False
        while True:
            try:
                fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                acquired = True
                break
            except BlockingIOError:
                owner = _read_lock_pid(path)
                if preempt and owner is not None:
                    sig = signal.SIGKILL if escalated else signal.SIGTERM
                    try:
                        os.kill(owner, sig)
                    except OSError:
                        pass
                if time.monotonic() >= deadline:
                    if preempt and not escalated and owner is not None:
                        escalated = True
                        deadline = time.monotonic() + 0.5
                        continue
                    raise SystemExit(f"failed to acquire lock {path} (held by pid {owner})")
                time.sleep(0.02)

        os.ftruncate(fd, 0)
        os.lseek(fd, 0, os.SEEK_SET)
        os.write(fd, f"{os.getpid()}\n".encode("ascii"))
        os.fsync(fd)
        yield
    finally:
        if acquired:
            try:
                os.ftruncate(fd, 0)
            except OSError:
                pass
            try:
                fcntl.flock(fd, fcntl.LOCK_UN)
            except OSError:
                pass
        os.close(fd)


def _set_pdeathsig(sig: int = signal.SIGTERM) -> None:
    """Ask the Linux kernel to deliver `sig` to this process if its parent dies."""
    try:
        libc = ctypes.CDLL("libc.so.6")
        libc.prctl(1, int(sig))  # PR_SET_PDEATHSIG = 1
    except Exception:
        pass


def _terminate_proc(proc: subprocess.Popen | None, sig: int = signal.SIGTERM, wait: float = 0.5) -> None:
    if proc is None or proc.poll() is not None:
        return
    try:
        proc.send_signal(sig)
    except OSError:
        return
    try:
        proc.wait(timeout=wait)
    except subprocess.TimeoutExpired:
        try:
            proc.kill()
            proc.wait(timeout=0.3)
        except (OSError, subprocess.TimeoutExpired):
            pass


def _cleanup_tts_audio() -> None:
    for ext in ("wav", "mp3", "ogg", "opus", "flac"):
        (RUNTIME_DIR / f"noon-tts.{ext}").unlink(missing_ok=True)


def _build_player_cmd(audio_path: Path, audio_format: str, sink: str | None = None) -> list[str]:
    fmt = audio_format.lower().lstrip(".")
    candidates = ["pw-play", "paplay", "ffplay", "aplay"] if fmt == "wav" else ["pw-play", "paplay", "ffplay"]
    for player in candidates:
        if shutil.which(player) is None:
            continue
        if player == "pw-play":
            cmd = ["pw-play"]
            if sink:
                cmd += ["--target", sink]
            return cmd + [str(audio_path)]
        if player == "paplay":
            cmd = ["paplay"]
            if sink:
                cmd += ["--device", sink]
            return cmd + [str(audio_path)]
        if player == "ffplay":
            return ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", str(audio_path)]
        if player == "aplay":
            return ["aplay", "-q", str(audio_path)]
    raise RuntimeError(f"no audio player found for format '{fmt}'")


def _server_ready(port: int) -> bool:
    try:
        with socket.create_connection(("127.0.0.1", port), timeout=0.25):
            return True
    except OSError:
        return False


def _ensure_whisper_server(server_bin: str, model: str, lang: str, port: int, vk_device: str) -> None:
    if _server_ready(port):
        return
    if not Path(server_bin).is_file():
        raise RuntimeError(f"whisper-server not found: {server_bin}")
    if not Path(model).is_file():
        raise RuntimeError(f"model not found: {model}")

    env = os.environ.copy()
    if vk_device != "":
        env["GGML_VK_VISIBLE_DEVICES"] = str(vk_device)

    with SERVER_LOG_FILE.open("w") as log:
        proc = subprocess.Popen(
            [
                server_bin,
                "-m", model,
                "-l", lang,
                "--host", "127.0.0.1",
                "--port", str(port),
                "-fa", "-bs", "1", "-bo", "1", "-nt",
            ],
            env=env,
            stdout=log,
            stderr=subprocess.STDOUT,
            start_new_session=True,
        )
    SERVER_PID_FILE.write_text(str(proc.pid))

    for _ in range(150):
        if _server_ready(port):
            return
        if proc.poll() is not None:
            SERVER_PID_FILE.unlink(missing_ok=True)
            raise RuntimeError(f"whisper-server exited during startup (see {SERVER_LOG_FILE})")
        time.sleep(0.05)
    raise RuntimeError(f"whisper-server timed out waiting for port (see {SERVER_LOG_FILE})")


def _provider_rows_json(module, catalog_env: str, catalog_name: str, state_name: str) -> list[dict]:
    catalog = Path(os.environ.get(catalog_env, str(Path(__file__).resolve().parent / catalog_name)))
    state = RUNTIME_DIR / state_name
    buf = io.StringIO()
    with redirect_stdout(buf):
        module.cmd_status(catalog, state, as_json=True)
    try:
        parsed = json.loads(buf.getvalue())
        return parsed if isinstance(parsed, list) else []
    except Exception:
        return []


class VoiceDaemon:
    """Thread-safe coordinator for STT, PCM VAD, and TTS over a Unix domain socket."""

    def __init__(self, sock_path: Path = SOCK_PATH):
        self.sock_path = sock_path
        self._lock = threading.RLock()
        self._clients_lock = threading.Lock()
        self._clients: list[socket.socket] = []
        self._shutdown = threading.Event()
        self._server_sock: socket.socket | None = None
        self._wake_r, self._wake_w = os.pipe()
        os.set_blocking(self._wake_r, False)
        os.set_blocking(self._wake_w, False)

        # STT state
        self._stt_gen = 0
        self._stt_mode: str = ""  # "" | "manual" | "vad"
        self._stt_rec_proc: subprocess.Popen | None = None
        self._stt_vad_submit = threading.Event()
        self._stt_vad_cancel = threading.Event()
        self._stt_transcribing = False

        # TTS state
        self._tts_gen = 0
        self._tts_play_proc: subprocess.Popen | None = None
        self._tts_synthesizing = False
        self._tts_speaking = False

    def state_snapshot(self) -> dict:
        with self._lock:
            return {
                "recording": self._stt_rec_proc is not None and self._stt_rec_proc.poll() is None,
                "transcribing": self._stt_transcribing,
                "stt_mode": self._stt_mode,
                "synthesizing": self._tts_synthesizing,
                "speaking": self._tts_speaking,
            }

    def _send_sock(self, conn: socket.socket, payload: dict) -> bool:
        data = (json.dumps(payload, separators=(",", ":")) + "\n").encode("utf-8")
        try:
            conn.sendall(data)
            return True
        except OSError:
            return False

    def broadcast(self, payload: dict) -> None:
        dead: list[socket.socket] = []
        with self._clients_lock:
            targets = list(self._clients)
        for conn in targets:
            if not self._send_sock(conn, payload):
                dead.append(conn)
        if dead:
            with self._clients_lock:
                for conn in dead:
                    if conn in self._clients:
                        self._clients.remove(conn)
                    try:
                        conn.close()
                    except OSError:
                        pass

    def _providers_payload(self) -> dict:
        return {
            "event": "providers",
            "stt": _provider_rows_json(stt_providers, "NOON_STT_CATALOG", "stt_providers_catalog.json", "noon-stt-providers-state.json"),
            "tts": _provider_rows_json(tts_providers, "NOON_TTS_CATALOG", "tts_providers_catalog.json", "noon-tts-providers-state.json"),
        }

    # --- STT control ---

    def _cancel_stt_locked(self) -> None:
        self._stt_gen += 1
        self._stt_mode = ""
        self._stt_transcribing = False
        self._stt_vad_cancel.set()
        self._stt_vad_submit.clear()
        proc = self._stt_rec_proc
        self._stt_rec_proc = None
        if proc is not None:
            _terminate_proc(proc, signal.SIGINT, wait=0.5)
        WAV_FILE.unlink(missing_ok=True)

    def stt_start(self, req: dict) -> None:
        with self._lock:
            self._cancel_stt_locked()
            source = str(req.get("source") or "").strip() or None
            cmd = ["pw-record", "--rate=16000", "--channels=1", "--format=s16"]
            if source:
                cmd += ["--target", source]
            cmd.append(str(WAV_FILE))
            try:
                proc = subprocess.Popen(
                cmd,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                preexec_fn=_set_pdeathsig,
            )
            except OSError as exc:
                self.broadcast({"event": "stt.error", "message": f"failed to start pw-record: {exc}"})
                return
            self._stt_rec_proc = proc
            self._stt_mode = "manual"
        self.broadcast({"event": "stt.listening", "mode": "manual"})

    def stt_stop(self, req: dict) -> None:
        with self._lock:
            if self._stt_mode == "vad":
                self._stt_vad_submit.set()
                proc = self._stt_rec_proc
                if proc is not None:
                    _terminate_proc(proc, signal.SIGINT, wait=0.3)
                return
            proc = self._stt_rec_proc
            self._stt_rec_proc = None
            self._stt_mode = ""
            if proc is None:
                return
            gen = self._stt_gen
            self._stt_transcribing = True
        _terminate_proc(proc, signal.SIGINT, wait=1.0)
        self.broadcast({"event": "stt.transcribing"})
        threading.Thread(target=self._transcribe_worker, args=(gen, req), daemon=True).start()

    def stt_submit(self) -> None:
        with self._lock:
            if self._stt_mode != "vad":
                return
            self._stt_vad_submit.set()
            proc = self._stt_rec_proc
            if proc is not None:
                _terminate_proc(proc, signal.SIGINT, wait=0.3)

    def stt_cancel(self) -> None:
        with self._lock:
            was_active = self._stt_rec_proc is not None or self._stt_transcribing or self._stt_mode != ""
            self._cancel_stt_locked()
        if was_active:
            self.broadcast({"event": "stt.cancelled"})

    def stt_listen(self, req: dict) -> None:
        with self._lock:
            self._cancel_stt_locked()
            gen = self._stt_gen
            self._stt_mode = "vad"
            self._stt_vad_cancel.clear()
            self._stt_vad_submit.clear()
        threading.Thread(target=self._vad_worker, args=(gen, req), daemon=True).start()

    def _vad_worker(self, gen: int, req: dict) -> None:
        source = str(req.get("source") or "").strip() or None
        silence_ms = max(250, int(req.get("silence_ms", 950)))
        min_speech_ms = max(60, int(req.get("min_speech_ms", 180)))
        max_speech_ms = max(3000, int(req.get("max_speech_ms", 45000)))
        max_idle_ms = max(5000, int(req.get("max_idle_ms", 60000)))

        sample_rate = 16000
        frame_ms = 20
        frame_samples = sample_rate * frame_ms // 1000
        frame_bytes = frame_samples * 2

        cmd = [
            "pw-record",
            f"--rate={sample_rate}",
            "--channels=1",
            "--format=s16",
            "--raw",
            f"--latency={frame_ms}ms",
        ]
        if source:
            cmd += ["--target", source]
        cmd.append("-")

        try:
            proc = subprocess.Popen(
                cmd,
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL,
                preexec_fn=_set_pdeathsig,
            )
        except OSError as exc:
            with self._lock:
                if self._stt_gen == gen:
                    self._stt_mode = ""
            self.broadcast({"event": "stt.error", "message": f"failed to start pw-record: {exc}"})
            return

        with self._lock:
            if self._stt_gen != gen:
                _terminate_proc(proc, signal.SIGINT, wait=0.3)
                return
            self._stt_rec_proc = proc

        self.broadcast({"event": "stt.listening", "mode": "vad"})

        alpha = 0.88
        prev_x = 0.0
        prev_y = 0.0
        settle_frames = 10
        calib_frames = 10
        pre_roll: deque[bytes] = deque(maxlen=20)
        recorded = bytearray()
        calib_rms: list[float] = []
        noise_floor = 0.004
        speech_started = False
        voiced_streak = 0
        dip_grace = 0
        trailing_silence_ms = 0
        speech_ms = 0
        idle_ms = 0
        frame_idx = 0
        min_voiced_frames = max(2, min_speech_ms // frame_ms)

        try:
            assert proc.stdout is not None
            while not self._stt_vad_cancel.is_set() and not self._stt_vad_submit.is_set():
                if self._stt_gen != gen:
                    break
                buf = proc.stdout.read(frame_bytes)
                if not buf or len(buf) < frame_bytes:
                    break

                samples = array.array("h")
                samples.frombytes(buf)
                hp_sum = 0.0
                for s in samples:
                    x = s / 32768.0
                    y = alpha * (prev_y + x - prev_x)
                    prev_x = x
                    prev_y = y
                    hp_sum += y * y
                hp_rms = math.sqrt(hp_sum / frame_samples)
                frame_idx += 1

                if frame_idx <= settle_frames:
                    continue
                if frame_idx <= settle_frames + calib_frames:
                    calib_rms.append(hp_rms)
                    pre_roll.append(buf)
                    if len(calib_rms) == calib_frames:
                        calib_rms.sort()
                        noise_floor = max(0.0015, min(0.04, calib_rms[len(calib_rms) // 2]))
                    continue

                speech_thresh = max(0.012, noise_floor * 3.0)
                silence_thresh = max(0.007, noise_floor * 1.8)

                if not speech_started:
                    pre_roll.append(buf)
                    idle_ms += frame_ms
                    if hp_rms >= speech_thresh:
                        voiced_streak += 1
                        dip_grace = 0
                        if voiced_streak >= min_voiced_frames:
                            speech_started = True
                            for chunk in pre_roll:
                                recorded.extend(chunk)
                            speech_ms = len(pre_roll) * frame_ms
                            trailing_silence_ms = 0
                            self.broadcast({"event": "stt.speech_start"})
                    else:
                        if voiced_streak > 0 and dip_grace < 2:
                            dip_grace += 1
                        else:
                            voiced_streak = 0
                            dip_grace = 0
                        if hp_rms < noise_floor:
                            noise_floor = max(0.0015, 0.90 * noise_floor + 0.10 * hp_rms)
                        elif hp_rms < speech_thresh:
                            noise_floor = min(0.04, 0.985 * noise_floor + 0.015 * hp_rms)
                    if idle_ms >= max_idle_ms:
                        break
                else:
                    recorded.extend(buf)
                    speech_ms += frame_ms
                    if hp_rms >= silence_thresh:
                        trailing_silence_ms = 0
                    else:
                        trailing_silence_ms += frame_ms
                        if trailing_silence_ms >= silence_ms:
                            break
                    if speech_ms >= max_speech_ms:
                        break
        finally:
            _terminate_proc(proc, signal.SIGINT, wait=0.5)
            if proc.stdout:
                try:
                    proc.stdout.close()
                except OSError:
                    pass
            with self._lock:
                if self._stt_rec_proc is proc:
                    self._stt_rec_proc = None

        with self._lock:
            if self._stt_gen != gen or self._stt_vad_cancel.is_set():
                return
            self._stt_mode = ""

        if not recorded and self._stt_vad_submit.is_set() and pre_roll:
            for chunk in pre_roll:
                recorded.extend(chunk)

        if not recorded:
            self.broadcast({"event": "stt.transcribed", "text": "", "provider": "", "model": ""})
            return

        with wave.open(str(WAV_FILE), "wb") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(sample_rate)
            wf.writeframes(bytes(recorded))

        with self._lock:
            if self._stt_gen != gen:
                WAV_FILE.unlink(missing_ok=True)
                return
            self._stt_transcribing = True

        self.broadcast({"event": "stt.transcribing"})
        self._transcribe_worker(gen, req)

    def _transcribe_worker(self, gen: int, req: dict) -> None:
        try:
            if not WAV_FILE.exists():
                with self._lock:
                    if self._stt_gen != gen:
                        return
                    self._stt_transcribing = False
                self.broadcast({"event": "stt.transcribed", "text": "", "provider": "", "model": ""})
                return

            lang = str(req.get("lang") or "en")
            policy = str(req.get("policy") or "external")
            provider = str(req.get("provider") or "").strip() or None
            provider_model = str(req.get("provider_model") or "").strip() or None
            port = int(req.get("port") or DEFAULT_PORT)
            server_bin = str(req.get("server") or DEFAULT_SERVER)
            model = str(req.get("model") or DEFAULT_MODEL)
            vk_device = str(req.get("vk_device") if req.get("vk_device") is not None else DEFAULT_VK_DEVICE)
            copy = bool(req.get("copy", False))
            type_text = bool(req.get("type", False))
            only_providers = [p.strip() for p in provider.split(",") if p.strip()] if provider else None

            try:
                result = stt_providers.transcribe_with_failover(
                    WAV_FILE,
                    lang=lang,
                    policy=policy,
                    model_override=provider_model,
                    only_providers=only_providers,
                    before_local=lambda: _ensure_whisper_server(server_bin, model, lang, port, vk_device),
                    local_endpoint_override=f"http://127.0.0.1:{port}/inference",
                )
            finally:
                WAV_FILE.unlink(missing_ok=True)

            with self._lock:
                if self._stt_gen != gen:
                    return
                self._stt_transcribing = False

            if not result.provider_id:
                self.broadcast({"event": "stt.error", "message": "all STT providers failed or were skipped"})
                self.broadcast(self._providers_payload())
                return

            text = result.text.strip()
            if text:
                if copy and shutil.which("wl-copy"):
                    subprocess.run(["wl-copy"], input=text, text=True, check=False)
                if type_text and shutil.which("wtype"):
                    subprocess.run(["wtype", text], check=False)

            self.broadcast({
                "event": "stt.transcribed",
                "text": text,
                "provider": result.provider_id,
                "model": result.model,
            })
            self.broadcast(self._providers_payload())
        except Exception as exc:
            with self._lock:
                if self._stt_gen != gen:
                    return
                self._stt_transcribing = False
            self.broadcast({"event": "stt.error", "message": str(exc)})

    def stt_ensure_server(self, req: dict) -> None:
        def _run():
            try:
                policy = str(req.get("policy") or "external")
                if policy == "external":
                    self.broadcast({"event": "stt.server", "ready": True})
                    return
                _ensure_whisper_server(
                    str(req.get("server") or DEFAULT_SERVER),
                    str(req.get("model") or DEFAULT_MODEL),
                    str(req.get("lang") or "en"),
                    int(req.get("port") or DEFAULT_PORT),
                    str(req.get("vk_device") if req.get("vk_device") is not None else DEFAULT_VK_DEVICE),
                )
                self.broadcast({"event": "stt.server", "ready": True})
            except Exception as exc:
                self.broadcast({"event": "stt.server", "ready": False, "error": str(exc)})

        threading.Thread(target=_run, daemon=True).start()

    def stt_stop_server(self) -> None:
        stop_pid(SERVER_PID_FILE, signal.SIGTERM, wait=0.5)
        self.broadcast({"event": "stt.server", "ready": False})

    # --- TTS control ---

    def _stop_tts_locked(self) -> bool:
        was_active = self._tts_synthesizing or self._tts_speaking or self._tts_play_proc is not None
        self._tts_gen += 1
        self._tts_synthesizing = False
        self._tts_speaking = False
        proc = self._tts_play_proc
        self._tts_play_proc = None
        if proc is not None:
            _terminate_proc(proc, signal.SIGTERM, wait=0.5)
        _cleanup_tts_audio()
        return was_active

    def tts_stop(self) -> None:
        with self._lock:
            was_active = self._stop_tts_locked()
        if was_active:
            self.broadcast({"event": "tts.stopped"})

    def tts_speak(self, req: dict) -> None:
        text = str(req.get("text") or "").strip()
        if not text:
            return
        with self._lock:
            self._stop_tts_locked()
            gen = self._tts_gen
            self._tts_synthesizing = True
            self._tts_speaking = False
        self.broadcast({"event": "tts.synthesizing", "text": text})
        threading.Thread(target=self._tts_worker, args=(gen, text, req), daemon=True).start()

    def _tts_worker(self, gen: int, text: str, req: dict) -> None:
        try:
            lang = str(req.get("lang") or "en")
            voice = str(req.get("voice") or "").strip() or None
            speed = float(req.get("speed") if req.get("speed") is not None else 1.0)
            audio_format = str(req.get("format") or "").strip() or None
            policy = str(req.get("policy") or "auto")
            provider = str(req.get("provider") or "").strip() or None
            provider_model = str(req.get("provider_model") or "").strip() or None
            sink = str(req.get("sink") or "").strip() or None
            only_providers = [p.strip() for p in provider.split(",") if p.strip()] if provider else None

            result = tts_providers.synthesize_with_failover(
                text,
                lang=lang,
                voice_override=voice,
                speed=speed,
                response_format=audio_format,
                policy=policy,
                model_override=provider_model,
                only_providers=only_providers,
            )

            with self._lock:
                if self._tts_gen != gen:
                    return
                if not result.provider_id:
                    self._tts_synthesizing = False
                    self._tts_speaking = False
                    self.broadcast({"event": "tts.error", "message": "all TTS providers failed or were skipped"})
                    self.broadcast(self._providers_payload())
                    return

                _cleanup_tts_audio()
                out_path = TTS_AUDIO_BASE.with_suffix(f".{result.audio_format}")
                out_path.write_bytes(result.audio_bytes)
                cmd = _build_player_cmd(out_path, result.audio_format, sink=sink)
                proc = subprocess.Popen(
                cmd,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                preexec_fn=_set_pdeathsig,
            )
                self._tts_play_proc = proc
                self._tts_synthesizing = False
                self._tts_speaking = True

            self.broadcast({
                "event": "tts.speaking",
                "provider": result.provider_id,
                "model": result.model,
                "voice": result.voice,
            })

            rc = proc.wait()

            with self._lock:
                if self._tts_play_proc is proc:
                    self._tts_play_proc = None
                if self._tts_gen != gen:
                    return
                self._tts_speaking = False
                self._tts_synthesizing = False

            if rc == 0:
                self.broadcast({"event": "tts.finished"})
            else:
                self.broadcast({"event": "tts.error", "message": f"audio player exited with code {rc}"})
            self.broadcast(self._providers_payload())
        except Exception as exc:
            with self._lock:
                if self._tts_gen != gen:
                    return
                self._tts_synthesizing = False
                self._tts_speaking = False
            self.broadcast({"event": "tts.error", "message": str(exc)})

    # --- Socket server ---

    def _handle_command(self, conn: socket.socket, req: dict) -> None:
        cmd = str(req.get("cmd") or "").strip()
        if cmd == "ping":
            self._send_sock(conn, {"event": "pong", "state": self.state_snapshot()})
        elif cmd == "status":
            p = self._providers_payload()
            p["event"] = "status"
            p["state"] = self.state_snapshot()
            self._send_sock(conn, p)
        elif cmd == "providers":
            self._send_sock(conn, self._providers_payload())
        elif cmd == "stt.start":
            self.stt_start(req)
        elif cmd == "stt.stop":
            self.stt_stop(req)
        elif cmd == "stt.listen":
            self.stt_listen(req)
        elif cmd == "stt.submit":
            self.stt_submit()
        elif cmd == "stt.cancel":
            self.stt_cancel()
        elif cmd == "stt.ensure_server":
            self.stt_ensure_server(req)
        elif cmd == "stt.stop_server":
            self.stt_stop_server()
        elif cmd == "tts.speak":
            self.tts_speak(req)
        elif cmd == "tts.stop":
            self.tts_stop()
        elif cmd == "stop_all":
            self.stt_cancel()
            self.tts_stop()
        elif cmd == "shutdown":
            self._send_sock(conn, {"event": "bye"})
            self.stop()
        else:
            self._send_sock(conn, {"event": "error", "message": f"unknown cmd: {cmd}"})

    def _client_loop(self, conn: socket.socket) -> None:
        with self._clients_lock:
            self._clients.append(conn)
        self._send_sock(conn, {"event": "ready", "pid": os.getpid(), "state": self.state_snapshot()})
        self._send_sock(conn, self._providers_payload())
        try:
            buf = b""
            while not self._shutdown.is_set():
                chunk = conn.recv(4096)
                if not chunk:
                    break
                buf += chunk
                while b"\n" in buf:
                    raw, buf = buf.split(b"\n", 1)
                    line = raw.decode("utf-8", errors="replace").strip()
                    if not line:
                        continue
                    try:
                        req = json.loads(line)
                    except json.JSONDecodeError as exc:
                        self._send_sock(conn, {"event": "error", "message": f"invalid json: {exc}"})
                        continue
                    if isinstance(req, dict):
                        self._handle_command(conn, req)
        except OSError:
            pass
        finally:
            with self._clients_lock:
                if conn in self._clients:
                    self._clients.remove(conn)
            try:
                conn.close()
            except OSError:
                pass

    def stop(self) -> None:
        self._shutdown.set()
        try:
            os.write(self._wake_w, b"x")
        except OSError:
            pass
        if self._server_sock is not None:
            try:
                self._server_sock.close()
            except OSError:
                pass

    def serve(self) -> None:
        _set_pdeathsig(signal.SIGTERM)

        def _on_sig(signum, frame):
            self.stop()

        signal.signal(signal.SIGTERM, _on_sig)
        signal.signal(signal.SIGINT, _on_sig)

        self.sock_path.unlink(missing_ok=True)
        srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        srv.bind(str(self.sock_path))
        os.chmod(str(self.sock_path), 0o600)
        srv.listen(16)
        srv.setblocking(False)
        self._server_sock = srv

        sel = selectors.DefaultSelector()
        sel.register(srv, selectors.EVENT_READ, data="accept")
        sel.register(self._wake_r, selectors.EVENT_READ, data="wake")

        try:
            while not self._shutdown.is_set():
                try:
                    events = sel.select()  # Zero-CPU blocking wait in kernel epoll
                except InterruptedError:
                    continue
                for key, _ in events:
                    if key.data == "wake":
                        break
                    if key.data == "accept":
                        try:
                            conn, _ = srv.accept()
                        except OSError:
                            continue
                        conn.setblocking(True)
                        threading.Thread(target=self._client_loop, args=(conn,), daemon=True).start()
        finally:
            sel.close()
            for fd in (self._wake_r, self._wake_w):
                try:
                    os.close(fd)
                except OSError:
                    pass
            with self._lock:
                self._cancel_stt_locked()
                self._stop_tts_locked()
            with self._clients_lock:
                for c in list(self._clients):
                    try:
                        c.close()
                    except OSError:
                        pass
                self._clients.clear()
            try:
                srv.close()
            except OSError:
                pass
            self.sock_path.unlink(missing_ok=True)


def cli_send(payload: dict, sock_path: Path = SOCK_PATH) -> int:
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(5.0)
    try:
        s.connect(str(sock_path))
        s.sendall((json.dumps(payload) + "\n").encode("utf-8"))
        buf = b""
        while True:
            chunk = s.recv(4096)
            if not chunk:
                break
            buf += chunk
            while b"\n" in buf:
                line, buf = buf.split(b"\n", 1)
                msg = json.loads(line.decode("utf-8", errors="replace"))
                ev = msg.get("event")
                if ev in ("ready", "providers") and payload.get("cmd") != "providers":
                    continue
                print(json.dumps(msg, indent=2))
                return 0
    finally:
        s.close()
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Noon unified voice socket daemon (STT + TTS + PCM VAD)")
    parser.add_argument("action", choices=["serve", "status", "ping", "stop", "send"])
    parser.add_argument("payload", nargs="?", default=None, help="JSON command for 'send'")
    parser.add_argument("--socket", default=str(SOCK_PATH))
    args = parser.parse_args()
    sock = Path(args.socket)

    if args.action == "serve":
        with pid_lock(LOCK_FILE, preempt=True):
            VoiceDaemon(sock).serve()
        return 0
    if args.action == "status":
        return cli_send({"cmd": "status"}, sock)
    if args.action == "ping":
        return cli_send({"cmd": "ping"}, sock)
    if args.action == "stop":
        return cli_send({"cmd": "stop_all"}, sock)
    if args.action == "send":
        if not args.payload:
            raise SystemExit("send requires a JSON payload")
        return cli_send(json.loads(args.payload), sock)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
