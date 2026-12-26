#!/usr/bin/env python3
"""Universal file detector & converter for Noon Pie Menu."""

import json
import os
import pathlib
import shutil
import subprocess
import sys
import urllib.parse

IMAGE_EXTS = {"png", "jpg", "jpeg", "webp", "bmp", "tiff", "tif", "gif", "avif", "heic", "ico", "svg"}
VIDEO_EXTS = {"mp4", "mkv", "webm", "mov", "avi", "flv", "m4v"}
AUDIO_EXTS = {"mp3", "wav", "flac", "ogg", "opus", "m4a", "aac"}
DOC_EXTS = {"md", "html", "docx", "odt", "txt", "rst", "epub"}

TARGETS = {
    "image": ["png", "jpg", "webp", "svg", "avif", "pdf", "ico"],
    "video": ["mp4", "webm", "mkv", "gif", "mp3", "wav"],
    "audio": ["mp3", "wav", "flac", "ogg", "opus", "m4a"],
    "doc": ["pdf", "docx", "html", "md", "txt"],
}


def read_clipboard_file():
    candidates = []
    for args in (["wl-paste", "--type", "text/uri-list"], ["wl-paste", "--no-newline"]):
        try:
            out = subprocess.check_output(args, stderr=subprocess.DEVNULL, timeout=2.0).decode("utf-8", "ignore")
            for line in out.splitlines():
                line = line.strip()
                if not line or line.startswith("#"):
                    continue
                if line.startswith("file://"):
                    p = urllib.parse.unquote(urllib.parse.urlparse(line).path)
                else:
                    p = os.path.expanduser(line)
                if os.path.isfile(p):
                    candidates.append(p)
            if candidates:
                break
        except Exception:
            continue
    return candidates[0] if candidates else None


def classify(path_str):
    ext = pathlib.Path(path_str).suffix.lstrip(".").lower()
    if ext in IMAGE_EXTS:
        cat = "image"
    elif ext in VIDEO_EXTS:
        cat = "video"
    elif ext in AUDIO_EXTS:
        cat = "audio"
    elif ext in DOC_EXTS and (shutil.which("pandoc") or shutil.which("libreoffice")):
        cat = "doc"
    else:
        return {
            "path": path_str,
            "name": pathlib.Path(path_str).name,
            "ext": ext,
            "category": "other",
            "targets": [],
        }
    norm_ext = "jpg" if ext == "jpeg" else ext
    targets = [t for t in TARGETS[cat] if t != norm_ext]
    return {
        "path": path_str,
        "name": pathlib.Path(path_str).name,
        "ext": norm_ext,
        "category": cat,
        "targets": targets,
    }


def unique_out(src_path, target_ext):
    p = pathlib.Path(src_path)
    out = p.with_suffix("." + target_ext)
    i = 1
    while out.exists():
        out = p.with_name(f"{p.stem}_{i}.{target_ext}")
        i += 1
    return str(out)


def convert(src_path, target_ext):
    info = classify(src_path)
    if not info:
        sys.stderr.write(f"Unsupported file type: {src_path}\n")
        return 1
    out_path = unique_out(src_path, target_ext)
    cat = info["category"]

    if cat == "image":
        tool = shutil.which("magick") or shutil.which("convert")
        if not tool:
            sys.stderr.write("ImageMagick (magick/convert) not found\n")
            return 1
        cmd = [tool, src_path, out_path]
    elif cat in ("video", "audio"):
        ffmpeg = shutil.which("ffmpeg")
        if not ffmpeg:
            sys.stderr.write("ffmpeg not found\n")
            return 1
        if target_ext == "gif":
            cmd = [ffmpeg, "-y", "-i", src_path, "-vf", "fps=15,scale=720:-1:flags=lanczos", out_path]
        elif cat == "video" and target_ext in ("mp3", "wav"):
            cmd = [ffmpeg, "-y", "-i", src_path, "-vn", out_path]
        else:
            cmd = [ffmpeg, "-y", "-i", src_path, out_path]
    elif cat == "doc":
        if shutil.which("pandoc"):
            cmd = ["pandoc", src_path, "-o", out_path]
        else:
            cmd = ["libreoffice", "--headless", "--convert-to", target_ext, "--outdir", str(pathlib.Path(out_path).parent), src_path]
    else:
        return 1

    res = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    if res.returncode != 0:
        sys.stderr.write(res.stderr.strip()[:240] + "\n")
        return res.returncode
    print(out_path)
    return 0


def main():
    if len(sys.argv) == 2 and sys.argv[1] == "--detect":
        f = read_clipboard_file()
        info = classify(f) if f else None
        print(json.dumps(info or {}))
        return 0
    if len(sys.argv) == 3:
        return convert(sys.argv[1], sys.argv[2].lower().lstrip("."))
    sys.stderr.write("Usage: pie_convert.py --detect | <input_path> <target_ext>\n")
    return 2


if __name__ == "__main__":
    sys.exit(main())
