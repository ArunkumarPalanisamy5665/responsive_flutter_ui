"""Text recognition for screenshot analysis.

The analyzer measures colour and geometry from pixels; this module supplies the
other half, the words. Without it every label in the generated code is
fabricated, which is the single largest source of wrong output.

Three backends, tried in order:

  apple-vision  macOS only. Compiles a small Swift helper against the Vision
                framework that ships with the OS. No install, no model
                download, no network. Best accuracy on UI chrome.
  tesseract     Any platform, if `tesseract` is on PATH.
  none          Reports why it is unavailable. The caller must degrade to
                placeholder labels and say so in the generated file.

All coordinates returned are pixels in the source image, origin top-left.
"""

from __future__ import annotations

import hashlib
import json
import os
import platform
import re
import shutil
import subprocess
import sys
from dataclasses import dataclass, field, asdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
SWIFT_SOURCE = HERE / "native" / "vision_ocr.swift"


@dataclass
class Word:
    text: str
    x: int
    y: int
    w: int
    h: int


@dataclass
class TextLine:
    """One recognised line of text, in source-image pixels."""

    text: str
    x: int
    y: int
    w: int
    h: int
    confidence: float = 1.0
    words: list = field(default_factory=list)
    raw: str = ""

    @property
    def cx(self) -> int:
        return self.x + self.w // 2

    @property
    def cy(self) -> int:
        return self.y + self.h // 2

    @property
    def bottom(self) -> int:
        return self.y + self.h

    @property
    def right(self) -> int:
        return self.x + self.w

    def inside(self, rx: int, ry: int, rw: int, rh: int, pad: int = 2) -> bool:
        """True when this line's centre falls within the given rect."""
        return (rx - pad) <= self.cx <= (rx + rw + pad) and (
            ry - pad
        ) <= self.cy <= (ry + rh + pad)


@dataclass
class OcrResult:
    engine: str
    available: bool
    lines: list = field(default_factory=list)
    reason: str = ""

    def to_dict(self):
        return {
            "engine": self.engine,
            "available": self.available,
            "reason": self.reason,
            "lines": [asdict(l) for l in self.lines],
        }

    def within(self, rx, ry, rw, rh, pad: int = 2):
        """Lines whose centre lies inside a rect, in reading order."""
        hits = [l for l in self.lines if l.inside(rx, ry, rw, rh, pad)]
        return sorted(hits, key=lambda l: (l.y, l.x))

    def in_band(self, y0: int, y1: int):
        hits = [l for l in self.lines if y0 <= l.cy <= y1]
        return sorted(hits, key=lambda l: (l.y, l.x))


# ---------------------------------------------------------------- text hygiene

# Vision transcribes icon glyphs as whatever character they resemble, so a row
# rendered as [funnel] Filters arrives as "# Filters" and [tray] Export as
# "L Export". A single leading character followed by a space, where the rest of
# the line is a real word, is a glyph in every sample we have.
_ICON_PREFIX = re.compile(r"^[^\w\s]{1,2}\s+(?=\S)")
# A glyph read as a numbered-list marker: "9. Members", "2) Inbox".
_NUMBER_PREFIX = re.compile(r"^\d{1,2}[.)]\s+(?=[A-Za-z])")
_LETTER_PREFIX = re.compile(r"^[A-Z]\s+(?=[A-Z][a-z]|[a-z])")
_GLYPH_ONLY = re.compile(r"^[^\w\s]{1,2}$")


def clean_text(s: str) -> str:
    """Strip recognised icon artefacts from the start of a line."""
    out = s.strip()
    before = None
    while before != out:
        before = out
        out = _ICON_PREFIX.sub("", out, count=1)
        out = _NUMBER_PREFIX.sub("", out, count=1)
        out = _LETTER_PREFIX.sub("", out, count=1)
    return out.strip()


def is_noise(s: str) -> bool:
    """True for lines that carry no label content at all."""
    t = s.strip()
    return not t or bool(_GLYPH_ONLY.match(t))


# --------------------------------------------------------------- apple vision


def _cache_dir() -> Path:
    base = os.environ.get("MAGIC_OCR_CACHE")
    if base:
        return Path(base)
    if sys.platform == "darwin":
        return Path.home() / "Library" / "Caches" / "magic_adaptive_ui" / "ocr"
    return Path(
        os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")
    ) / "magic_adaptive_ui" / "ocr"


def _swift_version() -> str:
    try:
        out = subprocess.run(
            ["swiftc", "--version"], capture_output=True, text=True, timeout=30
        )
        return out.stdout.strip().splitlines()[0] if out.stdout else "unknown"
    except Exception:
        return "unknown"


def _vision_binary(verbose: bool = False):
    """Return a path to the compiled helper, building it once and caching it.

    Keyed on the source hash plus the toolchain version, so editing the Swift
    file or upgrading Xcode triggers a rebuild rather than running a stale
    binary.
    """
    if sys.platform != "darwin":
        return None, f"Apple Vision needs macOS (this is {sys.platform})"
    if not SWIFT_SOURCE.exists():
        return None, f"missing helper source {SWIFT_SOURCE}"
    if not shutil.which("swiftc"):
        return None, (
            "swiftc not found. Install Xcode command line tools: "
            "xcode-select --install"
        )

    key = hashlib.sha256(
        SWIFT_SOURCE.read_bytes() + _swift_version().encode()
    ).hexdigest()[:16]
    out_dir = _cache_dir() / key
    binary = out_dir / "vision_ocr"
    if binary.exists():
        return binary, ""

    out_dir.mkdir(parents=True, exist_ok=True)
    if verbose:
        print(f"  building OCR helper (first run only) -> {binary}", flush=True)
    proc = subprocess.run(
        ["swiftc", "-O", "-o", str(binary), str(SWIFT_SOURCE)],
        capture_output=True,
        text=True,
        timeout=300,
    )
    if proc.returncode != 0 or not binary.exists():
        tail = (proc.stderr or proc.stdout or "").strip().splitlines()[-6:]
        return None, "swiftc failed: " + " / ".join(tail)
    return binary, ""


def _run_vision(image_path: Path, fast: bool, verbose: bool) -> OcrResult:
    binary, why = _vision_binary(verbose=verbose)
    if binary is None:
        return OcrResult("apple-vision", False, reason=why)

    cmd = [str(binary), str(image_path)] + (["--fast"] if fast else [])
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=180)
    if proc.returncode != 0:
        return OcrResult(
            "apple-vision", False, reason=(proc.stderr or "helper failed").strip()
        )
    try:
        data = json.loads(proc.stdout)
    except json.JSONDecodeError as e:
        return OcrResult("apple-vision", False, reason=f"bad helper output: {e}")

    lines = []
    for raw in data.get("lines", []):
        cleaned = clean_text(raw.get("text", ""))
        if is_noise(cleaned):
            continue
        words = [
            Word(w["text"], w["x"], w["y"], w["w"], w["h"])
            for w in raw.get("words", [])
            if not is_noise(w.get("text", ""))
        ]
        lines.append(
            TextLine(
                text=cleaned,
                x=raw["x"],
                y=raw["y"],
                w=raw["w"],
                h=raw["h"],
                confidence=float(raw.get("confidence", 1.0)),
                words=words,
                raw=raw.get("text", ""),
            )
        )
    lines.sort(key=lambda l: (l.y, l.x))
    return OcrResult("apple-vision", True, lines=lines)


# ------------------------------------------------------------------ tesseract


# Tesseract's TSV columns, fixed across 4.x and 5.x.
_TSV_LEFT, _TSV_TOP, _TSV_W, _TSV_H, _TSV_CONF, _TSV_TEXT = 6, 7, 8, 9, 10, 11

# Below this the recogniser is guessing. Tesseract reports -1 for layout rows
# that carry no text at all, which this also discards.
_TSV_MIN_CONFIDENCE = 40.0


def parse_tesseract_tsv(tsv: str) -> list:
    """Normalise Tesseract TSV into the same TextLine shape Vision produces.

    Split out from the subprocess call on purpose: it is the only part of the
    Windows and Linux path that can be exercised on a machine that has neither
    installed, and it is where every format assumption lives. Tests feed it
    recorded output.
    """
    by_line = {}
    for row in tsv.splitlines()[1:]:
        parts = row.rstrip("\r").split("\t")
        if len(parts) <= _TSV_TEXT:
            continue
        try:
            block, par, ln = parts[2], parts[3], parts[4]
            left = int(parts[_TSV_LEFT])
            top = int(parts[_TSV_TOP])
            width = int(parts[_TSV_W])
            height = int(parts[_TSV_H])
            conf = float(parts[_TSV_CONF])
        except ValueError:
            continue
        text = parts[_TSV_TEXT].strip()
        if not text or conf < _TSV_MIN_CONFIDENCE:
            continue
        by_line.setdefault((block, par, ln), []).append(
            (left, top, width, height, conf, text)
        )

    lines = []
    for words in by_line.values():
        words.sort(key=lambda w: w[0])
        x = min(w[0] for w in words)
        y = min(w[1] for w in words)
        right = max(w[0] + w[2] for w in words)
        bottom = max(w[1] + w[3] for w in words)
        raw = " ".join(w[5] for w in words)
        joined = clean_text(raw)
        if is_noise(joined):
            continue
        lines.append(
            TextLine(
                text=joined,
                x=x,
                y=y,
                w=right - x,
                h=bottom - y,
                confidence=min(w[4] for w in words) / 100.0,
                words=[Word(w[5], w[0], w[1], w[2], w[3]) for w in words],
                raw=raw,
            )
        )
    lines.sort(key=lambda l: (l.y, l.x))
    return lines


def tesseract_install_hint() -> str:
    """Platform-appropriate guidance for a missing recogniser."""
    if sys.platform == "win32":
        return (
            "tesseract not found. Install it offline from the UB-Mannheim "
            "build (https://github.com/UB-Mannheim/tesseract/wiki) and ensure "
            "tesseract.exe is on PATH, or set MAGIC_TESSERACT to its full path."
        )
    if sys.platform == "darwin":
        return "tesseract not found. Install with: brew install tesseract"
    return (
        "tesseract not found. Install with your package manager, for example: "
        "apt install tesseract-ocr  |  dnf install tesseract  |  "
        "pacman -S tesseract"
    )


def _tesseract_exe():
    """The recogniser binary, honouring an explicit override.

    MAGIC_TESSERACT exists for Windows, where the installer commonly leaves
    the executable off PATH.
    """
    override = os.environ.get("MAGIC_TESSERACT")
    if override:
        return override if os.path.exists(override) else None
    return shutil.which("tesseract")


def _run_tesseract(image_path: Path, verbose: bool) -> OcrResult:
    exe = _tesseract_exe()
    if not exe:
        return OcrResult("tesseract", False, reason=tesseract_install_hint())

    # str(Path) keeps separators native on Windows, and passing a list means
    # no shell is involved -- spaces and non-ASCII characters in the path need
    # no quoting and cannot be reinterpreted.
    cmd = [exe, str(image_path), "stdout", "--psm", "11", "tsv"]
    try:
        proc = subprocess.run(
            cmd, capture_output=True, text=True, timeout=180,
            encoding="utf-8", errors="replace",
        )
    except FileNotFoundError:
        return OcrResult("tesseract", False, reason=tesseract_install_hint())
    except subprocess.TimeoutExpired:
        return OcrResult(
            "tesseract", False,
            reason=f"tesseract timed out on {image_path.name}",
        )
    except OSError as exc:
        return OcrResult("tesseract", False, reason=f"could not run {exe}: {exc}")

    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout or "").strip().splitlines()
        return OcrResult(
            "tesseract", False,
            reason="tesseract failed: " + (" / ".join(detail[-3:]) or "no output"),
        )

    return OcrResult("tesseract", True, lines=parse_tesseract_tsv(proc.stdout))


# ----------------------------------------------------------------- public API

BACKENDS = ("auto", "vision", "tesseract", "none")


def recognize(
    image_path, backend: str = "auto", fast: bool = False, verbose: bool = False
) -> OcrResult:
    """Recognise text in an image. Never raises; reports unavailability instead."""
    path = Path(image_path)
    if not path.exists():
        return OcrResult("none", False, reason=f"no such image {path}")
    if backend == "none":
        return OcrResult("none", False, reason="OCR disabled by --no-ocr")

    attempts = []
    if backend in ("auto", "vision"):
        res = _run_vision(path, fast=fast, verbose=verbose)
        if res.available:
            return res
        attempts.append(f"apple-vision: {res.reason}")
        if backend == "vision":
            return res
    if backend in ("auto", "tesseract"):
        res = _run_tesseract(path, verbose=verbose)
        if res.available:
            return res
        attempts.append(f"tesseract: {res.reason}")
        if backend == "tesseract":
            return res

    return OcrResult("none", False, reason="; ".join(attempts))


def describe_availability() -> str:
    """A report on this HOST's recognisers.

    This concerns the machine running the conversion tools, not the platforms
    a generated Flutter app can target: the generated code has no OCR
    dependency at all and runs anywhere Flutter does.
    """
    lines = [f"host: {platform.system()} ({sys.platform})"]
    binary, why = _vision_binary()
    if binary is not None:
        lines.append(f"  apple-vision  READY   {binary}")
    else:
        lines.append(f"  apple-vision  no      {why}")
    tess = _tesseract_exe()
    if tess:
        version = "unknown"
        try:
            out = subprocess.run([tess, "--version"], capture_output=True,
                                 text=True, timeout=30)
            if out.stdout:
                version = out.stdout.strip().splitlines()[0]
        except Exception:
            pass
        lines.append(f"  tesseract     READY   {tess} ({version})")
    else:
        lines.append(f"  tesseract     no      {tesseract_install_hint()}")
    if binary is None and not tess:
        lines.append("")
        lines.append("  No recogniser available. Conversion still runs, but "
                     "every label will be a placeholder.")
    return "\n".join(lines)


if __name__ == "__main__":
    import argparse

    ap = argparse.ArgumentParser(description="Recognise text in a screenshot.")
    ap.add_argument("image", nargs="?")
    ap.add_argument("--backend", choices=BACKENDS, default="auto")
    ap.add_argument("--fast", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--check", action="store_true", help="report backend availability")
    a = ap.parse_args()

    if a.check or not a.image:
        print(describe_availability())
        raise SystemExit(0)

    r = recognize(a.image, backend=a.backend, fast=a.fast, verbose=True)
    if a.json:
        print(json.dumps(r.to_dict(), indent=2))
    elif not r.available:
        print(f"OCR unavailable: {r.reason}")
        raise SystemExit(1)
    else:
        print(f"{r.engine}: {len(r.lines)} line(s)")
        for l in r.lines:
            flag = "" if l.text == l.raw else f"   (raw {l.raw!r})"
            print(f"  y={l.y:4d} x={l.x:4d} {l.w:3d}x{l.h:2d} {l.text!r}{flag}")
