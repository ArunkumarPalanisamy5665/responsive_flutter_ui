#!/usr/bin/env python3
"""Screenshot -> Flutter design spec and styled scaffold.

Offline, deterministic, no API key, no model. It MEASURES a reference
screenshot (colours, corner radii, card regions, sidebar, bottom navigation)
and emits:

  1. a JSON design specification, and
  2. a Flutter file that applies those measurements through magic_adaptive_ui.

Geometry is measured from pixels; text is read by an on-device recogniser
(Apple Vision on macOS, or tesseract if installed). Together these let it say
"this 320x180 region is a metric tile labelled Total revenue" rather than only
"there is a rounded white region here".

The two kinds of recognised text are treated differently on purpose. Headings,
metric labels and navigation names are design chrome and are reproduced. Metric
values and deltas are application data: they are emitted as placeholder fields
marked `TODO: bind`, never written into the widget tree, so a number copied off
an image cannot end up shipped as live content.

Usage:
    python3 tool/screenshot_to_flutter.py design.png
    python3 tool/screenshot_to_flutter.py design.png --class HomeScreen -o lib/ui
    python3 tool/screenshot_to_flutter.py design.png --json-only
    python3 tool/screenshot_to_flutter.py --ocr-check

PNG works with no dependencies at all. JPG and WebP need Pillow.
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import _img          # noqa: E402
import _ocr          # noqa: E402
import _semantics    # noqa: E402
from _analyze import analyze  # noqa: E402
from _generate import generate, pick_preset  # noqa: E402


def human(spec) -> str:
    L = []
    L.append(f"  source          {os.path.basename(spec.source)}  "
             f"{spec.width}x{spec.height} ({spec.orientation})")
    L.append(f"  background      {spec.background}")
    L.append(f"  card surface    {spec.surface}")
    L.append(f"  accent          {spec.accent}")
    L.append(f"  corner radius   ~{spec.radius}px")
    L.append(f"  surfaces        {'outlined (hairline)' if spec.outlined_surfaces else 'shadowed'}")
    L.append(f"  sidebar         {'yes, %dpx' % spec.sidebar_width if spec.has_sidebar else 'no'}")
    L.append(f"  bottom nav      {'yes, ~%d items -> %s' % (spec.bottom_nav_items, spec.bottom_nav_style) if spec.has_bottom_nav else 'no'}")
    L.append(f"  card regions    {len(spec.cards)} (about {spec.card_columns} per row)")
    L.append(f"  matched preset  MagicPreset.{pick_preset(spec)}")
    if spec.palette:
        top = "  ".join(f"{e['hex']} {int(e['share']*100)}%" for e in spec.palette[:5])
        L.append(f"  palette         {top}")
    return "\n".join(L)


def dart_format(path: str) -> str:
    """Format generated source in place with the Dart SDK, if it is available.

    The generator emits valid but unformatted source. Running the real
    formatter means the file drops into a repository that enforces
    `dart format --set-exit-if-changed` without a manual pass.
    """
    exe = shutil.which("dart") or shutil.which("flutter")
    if not exe:
        return "dart not on PATH; output left unformatted"
    cmd = [exe, "format", path] if exe.endswith("dart") else [exe, "format", path]
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
    except Exception as exc:
        return f"could not run dart format: {exc}"
    if proc.returncode != 0:
        return (proc.stderr or proc.stdout or "dart format failed").strip()[:200]
    return ""


def human_text(sem) -> str:
    if not sem.ocr_available:
        return (f"  text            UNAVAILABLE ({sem.ocr_engine})\n"
                f"                  {sem.ocr_reason}")
    kinds = {}
    for e in sem.elements:
        kinds[e.kind] = kinds.get(e.kind, 0) + 1
    L = [f"  engine          {sem.ocr_engine}"]
    L.append(f"  page title      {sem.title or '(none read)'}")
    if sem.subtitle:
        L.append(f"  subtitle        {sem.subtitle}")
    if sem.actions:
        L.append(f"  header actions  {', '.join(sem.actions)}")
    if sem.nav_labels:
        L.append(f"  destinations    {', '.join(sem.nav_labels)}")
    for s in sem.sections:
        L.append(f"  section         {s['title']}"
                 + (f"   [{s['action']}]" if s.get('action') else ""))
    L.append("  region roles    " +
             (", ".join(f"{v} {k}" for k, v in sorted(kinds.items())) or "none"))
    for e in sem.elements:
        if e.kind == "stat":
            d = f"  delta {e.delta}" if e.delta else ""
            L.append(f"    stat          {e.label!r} = {e.value!r}{d}")
        elif e.kind == "list":
            L.append(f"    list          {len(e.items)} row(s): "
                     + ", ".join(e.items[:3]) + (" ..." if len(e.items) > 3 else ""))
        elif e.kind == "panel":
            L.append(f"    panel         {e.title!r}")
        else:
            L.append(f"    unclassified  {e.w}x{e.h} at ({e.x},{e.y}) - {e.why}")
    return "\n".join(L)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(
        prog="screenshot_to_flutter",
        description="Measure a reference screenshot and emit a Flutter scaffold.",
    )
    ap.add_argument("image", nargs="?",
                    help="reference screenshot (.png, or .jpg/.webp with Pillow)")
    ap.add_argument("--class", dest="cls", default="GeneratedScreen",
                    help="generated Dart class name (default: GeneratedScreen)")
    ap.add_argument("-o", "--out-dir", default=None,
                    help="write files here instead of printing to stdout")
    ap.add_argument("--json-only", action="store_true",
                    help="emit only the design specification")
    ap.add_argument("--quiet", action="store_true", help="suppress the summary")
    ap.add_argument("--ocr", choices=_ocr.BACKENDS, default="auto",
                    help="text recognition backend (default: auto)")
    ap.add_argument("--no-ocr", action="store_true",
                    help="skip text recognition; all labels become placeholders")
    ap.add_argument("--ocr-fast", action="store_true",
                    help="trade accuracy for speed in the recogniser")
    ap.add_argument("--ocr-check", action="store_true",
                    help="report which recognition backend is available, then exit")
    args = ap.parse_args(argv)

    if args.ocr_check:
        print(_ocr.describe_availability())
        return 0

    if not args.image:
        ap.error("an image is required (or pass --ocr-check)")

    if not os.path.isfile(args.image):
        print(f"error: no such file: {args.image}", file=sys.stderr)
        return 2

    try:
        img = _img.load(args.image)
    except SystemExit:
        raise
    except Exception as exc:
        print(f"error: could not read {args.image}: {exc}", file=sys.stderr)
        return 2

    spec = analyze(img, args.image)

    ocr = _ocr.recognize(
        args.image,
        backend="none" if args.no_ocr else args.ocr,
        fast=args.ocr_fast,
        verbose=not args.quiet,
    )
    sem = _semantics.derive(spec, ocr, img=img)

    if not args.quiet:
        print("Measured design specification")
        print(human(spec))
        print()
        print("Recognised content")
        print(human_text(sem))
        print()
        for n in list(spec.notes) + list(sem.notes):
            print(f"  note: {n}")
        print()

    payload = spec.to_dict()
    payload["semantics"] = sem.to_dict()
    spec_json = json.dumps(payload, indent=2)

    if args.json_only:
        if args.out_dir:
            os.makedirs(args.out_dir, exist_ok=True)
            p = os.path.join(args.out_dir, "design_spec.json")
            with open(p, "w") as fh:
                fh.write(spec_json + "\n")
            print(f"wrote {p}")
        else:
            print(spec_json)
        return 0

    dart = generate(spec, args.cls, sem)

    if args.out_dir:
        os.makedirs(args.out_dir, exist_ok=True)
        jp = os.path.join(args.out_dir, "design_spec.json")
        dp = os.path.join(args.out_dir, _snake(args.cls) + ".dart")
        with open(jp, "w") as fh:
            fh.write(spec_json + "\n")
        with open(dp, "w") as fh:
            fh.write(dart)
        fmt_err = dart_format(dp)
        print(f"wrote {jp}")
        print(f"wrote {dp}" + ("" if not fmt_err else f"  (note: {fmt_err})"))
    else:
        print(dart)
    return 0


def _snake(name: str) -> str:
    out = []
    for i, ch in enumerate(name):
        if ch.isupper() and i:
            out.append("_")
        out.append(ch.lower())
    return "".join(out)


if __name__ == "__main__":
    raise SystemExit(main())
