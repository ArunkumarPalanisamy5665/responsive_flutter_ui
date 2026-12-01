#!/usr/bin/env python3
"""Assemble the walkthrough frames into an MP4.

The frames are golden files produced by `example/test/walkthrough_test.dart`,
which renders them from real artefacts on disk. This script only sequences
them; it does not generate or alter content.

Usage:
  cd example
  flutter test test/walkthrough_test.dart --tags walkthrough --update-goldens
  cd .. && python3 tool/make_video.py
"""
from __future__ import annotations

import argparse
import glob
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, ".."))
FRAMES = os.path.join(ROOT, "example", "test", "walkthrough")
OUT = os.path.join(ROOT, "benchmark", "results", "walkthrough.mp4")

# Seconds each frame stays on screen. The title is short; the tables need
# long enough to actually read.
HOLD = {
    "title": 3.5,
    "overview": 8.0,
    "detection": 10.0,
    "benchmark": 11.0,
    "holdout": 9.0,
    "live_model": 10.0,
    "generated": 9.0,
    "responsive": 9.0,
    "tests": 7.0,
    "limits": 10.0,
}
DEFAULT_HOLD = 8.0
FPS = 30


def hold_for(path: str) -> float:
    name = os.path.basename(path)[:-4]
    key = name.split("_", 1)[1] if "_" in name else name
    return HOLD.get(key, DEFAULT_HOLD)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(prog="make_video")
    ap.add_argument("--out", default=OUT)
    ap.add_argument("--fps", type=int, default=FPS)
    a = ap.parse_args(argv)

    if shutil.which("ffmpeg") is None:
        print("ffmpeg is not installed. brew install ffmpeg", file=sys.stderr)
        return 1

    frames = sorted(glob.glob(os.path.join(FRAMES, "*.png")))
    if not frames:
        print(
            "No frames. Generate them first:\n"
            "  cd example && flutter test test/walkthrough_test.dart "
            "--tags walkthrough --update-goldens",
            file=sys.stderr,
        )
        return 1

    total = sum(hold_for(f) for f in frames)
    print(f"{len(frames)} frames, {total:.0f}s")

    # A concat demuxer script: each frame, then its duration. The last entry
    # is repeated because ffmpeg ignores the final duration otherwise.
    with tempfile.NamedTemporaryFile(
        "w", suffix=".txt", delete=False, dir=FRAMES
    ) as fh:
        script = fh.name
        for f in frames:
            fh.write(f"file '{os.path.basename(f)}'\n")
            fh.write(f"duration {hold_for(f):.2f}\n")
        fh.write(f"file '{os.path.basename(frames[-1])}'\n")

    os.makedirs(os.path.dirname(a.out), exist_ok=True)
    cmd = [
        "ffmpeg", "-y",
        "-f", "concat", "-safe", "0", "-i", script,
        "-vf", f"fps={a.fps},format=yuv420p,"
               f"scale=trunc(iw/2)*2:trunc(ih/2)*2",
        "-c:v", "libx264", "-preset", "medium", "-crf", "20",
        "-movflags", "+faststart",
        a.out,
    ]
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True)
    finally:
        os.unlink(script)

    if proc.returncode != 0:
        print(proc.stderr[-2500:], file=sys.stderr)
        return proc.returncode

    size = os.path.getsize(a.out) / 1_000_000
    print(f"wrote {a.out}  ({size:.1f} MB, {total:.0f}s, {a.fps} fps)")
    for f in frames:
        print(f"  {hold_for(f):5.1f}s  {os.path.basename(f)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
