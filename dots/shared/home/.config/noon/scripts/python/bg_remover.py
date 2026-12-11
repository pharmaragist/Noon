#!/usr/bin/env python3
import argparse
import os
import shutil
import subprocess
import sys
import venv
from pathlib import Path

VENV_DIR = Path.home() / ".cache" / "rembg-cutout" / "venv"


def ensure_deps() -> None:
    try:
        import onnxruntime  # noqa: F401
        import rembg  # noqa: F401
        return
    except ImportError:
        pass

    venv_py = VENV_DIR / "bin" / "python"

    if not venv_py.exists():
        print(f"Setting up environment in {VENV_DIR}...", file=sys.stderr)
        venv.create(VENV_DIR, with_pip=True)

        has_nvidia = (
            shutil.which("nvidia-smi") is not None
            and subprocess.run(
                ["nvidia-smi"],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            ).returncode
            == 0
        )
        pkg = "rembg[gpu]" if has_nvidia else "rembg[cpu]"
        print(f"Installing {pkg}...", file=sys.stderr)
        subprocess.check_call([str(venv_py), "-m", "pip", "install", "-q", pkg])

    if Path(sys.prefix).resolve() != VENV_DIR.resolve():
        os.execv(str(venv_py), [str(venv_py), __file__, *sys.argv[1:]])


def main() -> None:
    p = argparse.ArgumentParser(description="Foreground cutout / mask via rembg")
    p.add_argument("input", type=Path, help="Input image path")
    p.add_argument("output", type=Path, help="Output PNG path")
    p.add_argument(
        "-m",
        "--model",
        default="birefnet-general-lite",
        help="rembg model (default: birefnet-general-lite)",
    )
    p.add_argument(
        "--mask",
        action="store_true",
        help="Output grayscale alpha mask instead of RGBA cutout",
    )
    p.add_argument(
        "--cpu",
        action="store_true",
        help="Force CPU execution even if CUDA is available",
    )
    p.add_argument(
        "-f",
        "--force",
        action="store_true",
        help="Overwrite output even if it already exists",
    )
    args = p.parse_args()

    if not args.force and args.output.is_file() and args.output.stat().st_size > 0:
        return

    ensure_deps()

    import onnxruntime as ort
    from rembg import new_session, remove

    available = ort.get_available_providers()
    if not args.cpu and "CUDAExecutionProvider" in available:
        providers = ["CUDAExecutionProvider", "CPUExecutionProvider"]
    else:
        providers = ["CPUExecutionProvider"]

    session = new_session(args.model, providers=providers)
    result = remove(args.input.read_bytes(), session=session, only_mask=args.mask)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(result)


if __name__ == "__main__":
    main()
