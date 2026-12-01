#!/usr/bin/env python3
"""Runs the refinement loop over every reference and tabulates the results.

One row per screenshot, every metric shown separately, improvements and
regressions separated at the end. Nothing here averages a regression away.

Usage:
    python3 tool/benchmark.py                 # all references, fast sweep
    python3 tool/benchmark.py --full          # full knob space (slow)
    python3 tool/benchmark.py --only 02 04
"""

from __future__ import annotations

import argparse
import glob
import json
import os
import re
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import _img          # noqa: E402
import _ocr          # noqa: E402
import _semantics    # noqa: E402
import refine as _refine  # noqa: E402
from _analyze import analyze  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, ".."))
SHOTS = os.path.join(HERE, "..", "example", "test", "screenshots")

# A sweep costs around half an hour. Writing it only to a temp directory means
# the next reboot takes the evidence with it, so results land in the
# repository by default and a baseline can be kept alongside them.
RESULTS = os.path.join(ROOT, "benchmark", "results")
DEFAULT_JSON = os.path.join(RESULTS, "latest.json")
DEFAULT_DETECT_JSON = os.path.join(RESULTS, "detection.json")
BASELINE_JSON = os.path.join(RESULTS, "baseline.json")

BETTER_IF_HIGHER = {"ssim", "region_iou", "text_coverage"}


# The benchmark set is the numbered references and nothing else.
#
# It used to be "every PNG in the directory that is not obviously scratch",
# which quietly grew the set the moment anyone dropped an image in there --
# three unrelated files appeared mid-run and turned a 16-reference sweep
# into 19, making it incomparable with the stored baseline. A reference is
# now explicitly one of the numbered files, so the set only changes when
# someone means to change it.
_REFERENCE_RE = re.compile(r"^\d{2}_")


def references(only):
    out = []
    for path in sorted(glob.glob(os.path.join(SHOTS, "*.png"))):
        name = os.path.basename(path)[:-4]
        if not _REFERENCE_RE.match(name):
            continue
        if only and not any(name.startswith(o) for o in only):
            continue
        out.append(path)
    return out


def _detect_only(paths, json_path):
    """Detection accounting with no rendering.

    The refinement sweep is minutes per reference; this is the part of the
    report that only needs analysis, so it can be re-run cheaply whenever the
    detectors change.
    """
    rows = []
    print(f"{'screenshot':32s} {'size':>9s} {'src':>5s} {'cards':>5s} "
          f"{'grid':>4s} {'row':>4s} {'img':>4s} {'icon':>4s} {'uns':>4s} "
          f"{'nav':>5s} {'depth':>5s} {'valid':>5s}")
    print("-" * 104)
    for path in paths:
        name = os.path.basename(path)[:-4]
        img = _img.load(path)
        spec = analyze(img, path)
        ocr = _ocr.recognize(path)
        sem = _semantics.derive(spec, ocr, img=img)
        ir = sem.ir
        import _ir as _irmod
        problems = _irmod.validate(ir)
        nav = len(sem.nav_labels)
        nav_s = f"{nav}{'' if getattr(sem, 'nav_labels_measured', True) else '*'}"
        row = {
            "name": name, "size": [img.w, img.h],
            "region_source": sem.region_source,
            "cards": ir.count("card"), "grid": ir.count("grid"),
            "row": ir.count("row"), "image": ir.count("image"),
            "icon": ir.count("icon"), "unsupported": ir.count("unsupported"),
            "nav": nav,
            "nav_measured": getattr(sem, "nav_labels_measured", True),
            "depth": ir.depth(), "ir_valid": not problems,
            "ocr_lines": len(ocr.lines),
        }
        rows.append(row)
        print(f"{name:32s} {img.w:4d}x{img.h:<4d} {sem.region_source:>5s} "
              f"{row['cards']:5d} {row['grid']:4d} {row['row']:4d} "
              f"{row['image']:4d} {row['icon']:4d} {row['unsupported']:4d} "
              f"{nav_s:>5s} {row['depth']:5d} "
              f"{'ok' if row['ir_valid'] else 'BAD':>5s}")
    print("-" * 104)
    tot = lambda k: sum(r[k] for r in rows)  # noqa: E731
    print(f"totals: cards {tot('cards')}  grids {tot('grid')}  "
          f"rows {tot('row')}  image {tot('image')}  icon {tot('icon')}  "
          f"unsupported {tot('unsupported')}  "
          f"with navigation {sum(1 for r in rows if r['nav'])}/{len(rows)}  "
          f"valid trees {sum(1 for r in rows if r['ir_valid'])}/{len(rows)}")
    print("  * destination count measured; labels not read from the image")
    if json_path:
        with open(json_path, "w") as fh:
            json.dump(rows, fh, indent=2)
        print(f"wrote {json_path}")
    return 0


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(prog="benchmark")
    ap.add_argument("--only", nargs="*", default=None)
    ap.add_argument("--full", action="store_true")
    ap.add_argument("--iterations", type=int, default=1)
    ap.add_argument("--budget", type=float, default=240.0)
    ap.add_argument("--json", default=None,
                    help="where to write the machine-readable results; "
                         f"defaults to {os.path.relpath(DEFAULT_JSON, ROOT)} "
                         "so a sweep is never left only in a temp directory")
    ap.add_argument("--checkpoint", default=None,
                    help="persist each reference as it finishes and skip "
                         "those already recorded on a later run")
    ap.add_argument("--detect-only", action="store_true",
                    help="report detection per reference without rendering; "
                         "seconds rather than minutes")
    ap.add_argument("--restart", action="store_true",
                    help="ignore an existing checkpoint and start over")
    a = ap.parse_args(argv)
    if a.json is None:
        a.json = DEFAULT_DETECT_JSON if a.detect_only else DEFAULT_JSON
    os.makedirs(os.path.dirname(a.json), exist_ok=True)

    if not a.full:
        for k, values in list(_refine.KNOB_SPACE.items()):
            if len(values) > 3:
                _refine.KNOB_SPACE[k] = [
                    values[0], values[len(values) // 2], values[-1]
                ]

    # A sweep is long enough that losing it to an interruption matters. Each
    # reference is appended as it finishes, and a later run skips what is
    # already recorded rather than repeating it.
    if a.detect_only:
        return _detect_only(references(a.only), a.json)

    rows = []
    done = set()
    if a.checkpoint and os.path.exists(a.checkpoint) and not a.restart:
        try:
            with open(a.checkpoint) as fh:
                rows = json.load(fh)
            done = {r["name"] for r in rows}
            print(f"resuming: {len(done)} reference(s) already recorded")
        except (json.JSONDecodeError, OSError, KeyError):
            rows, done = [], set()

    def checkpoint():
        if a.checkpoint:
            with open(a.checkpoint, "w") as fh:
                json.dump(rows, fh, indent=2)

    started = time.time()
    for path in references(a.only):
        name = os.path.basename(path)[:-4]
        if name in done:
            continue
        img = _img.load(path)
        spec = analyze(img, path)
        ocr = _ocr.recognize(path)
        sem = _semantics.derive(spec, ocr, img=img)
        ir = sem.ir

        print(f"[{len(rows) + 1}] {name}  {img.w}x{img.h}", flush=True)
        try:
            rep = _refine.refine(
                path, "RefineSubject", (img.w, img.h),
                a.iterations, a.budget, quiet=True, responsive=True,
            )
        except Exception as exc:  # a failing reference must not stop the sweep
            print(f"    FAILED: {exc}", flush=True)
            rows.append({"name": name, "error": str(exc)})
            checkpoint()
            continue

        row = {
            "name": name,
            "size": [img.w, img.h],
            "components": ir.count("card") + ir.count("grid") + ir.count("row"),
            "cards": ir.count("card"),
            "nested": ir.count("grid") + ir.count("row"),
            "unsupported": ir.count("unsupported"),
            "nav": len(sem.nav_labels),
            "nav_measured": getattr(sem, "nav_labels_measured", True),
            "region_source": sem.region_source,
            "before": rep["baseline"],
            "after": rep["final"],
            "knobs": rep["knobs"],
            "accepted": len(rep["accepted"]),
            "rejected": rep["rejected_count"],
            "renders": rep["renders"],
            "cache_hits": rep.get("cache_hits", 0),
            "analysis_ok": rep["analysis_ok"],
            "seconds": rep["seconds"],
        }
        rows.append(row)
        checkpoint()
        b, f = row["before"], row["after"]
        print(f"    ssim {b['ssim']:.3f} -> {f['ssim']:.3f}   "
              f"iou {b['region_iou']:.3f} -> {f['region_iou']:.3f}   "
              f"place {b['text_placement']:.3f} -> {f['text_placement']:.3f}   "
              f"knobs {row['knobs'] or '-'}", flush=True)

    print()
    print("=" * 118)
    print(f"{'screenshot':32s} {'size':>9s} {'cards':>5s} {'nest':>4s} "
          f"{'uns':>3s} {'nav':>4s} {'ssim before':>11s} {'after':>7s} "
          f"{'iou':>6s} {'place':>6s} {'ok':>3s}")
    print("-" * 118)
    improved, unchanged, regressed, failed = [], [], [], []
    for r in rows:
        if "error" in r:
            failed.append(r["name"])
            print(f"{r['name']:32s} {'FAILED':>9s}  {r['error'][:60]}")
            continue
        b, f = r["before"], r["after"]
        d = f["ssim"] - b["ssim"]
        bucket = improved if d > 1e-4 else (regressed if d < -1e-4 else unchanged)
        bucket.append((r["name"], d))
        nav = f"{r['nav']}{'' if r['nav_measured'] else '*'}"
        print(f"{r['name']:32s} {r['size'][0]:4d}x{r['size'][1]:<4d} "
              f"{r['cards']:5d} {r['nested']:4d} {r['unsupported']:3d} "
              f"{nav:>4s} {b['ssim']:11.3f} {f['ssim']:7.3f} "
              f"{f['region_iou']:6.3f} {f['text_placement']:6.3f} "
              f"{'y' if r['analysis_ok'] else 'N':>3s}")
    print("-" * 118)
    print(f"improved {len(improved)}   unchanged {len(unchanged)}   "
          f"regressed {len(regressed)}   failed {len(failed)}")
    if improved:
        print("  improved:  " + ", ".join(f"{n} +{d:.3f}" for n, d in improved))
    if regressed:
        print("  REGRESSED: " + ", ".join(f"{n} {d:.3f}" for n, d in regressed))
    if unchanged:
        print("  unchanged: " + ", ".join(n for n, _ in unchanged))
    cached = sum(r.get("cache_hits", 0) for r in rows if "error" not in r)
    renders = sum(r.get("renders", 0) for r in rows if "error" not in r)
    print(f"total {time.time() - started:.0f}s   "
          f"{renders} renders, {cached} candidates served from cache")
    print("  * navigation label count measured, labels not read from the image")

    if a.json:
        with open(a.json, "w") as fh:
            json.dump(rows, fh, indent=2)
        print(f"wrote {a.json}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
