#!/usr/bin/env python3
"""Score the detector against holdout layouts with known ground truth.

The 16 reference screenshots have been used to tune detection. Scores
against them therefore say less about generalisation every time something
changes. The holdout layouts are different shapes with different content,
and nothing is tuned on them.

Their ground truth is exact: `example/test/holdout_test.dart` reads each
card's rectangle out of the render tree after layout and writes it beside
the PNG, so this compares detected regions against where the cards actually
are, not against another guess.

Reported per layout:
  matched   how many ground-truth cards were found, at IoU >= 0.5
  mean IoU  over ground-truth cards, counting a miss as 0
  spurious  detected regions that matched no card

Usage:
  python3 tool/holdout.py            # score
  python3 tool/holdout.py --json out.json
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.normpath(os.path.join(HERE, ".."))
HOLDOUT = os.path.join(ROOT, "example", "test", "holdout")

import _analyze  # noqa: E402
import _img  # noqa: E402
import _ocr  # noqa: E402
import _semantics  # noqa: E402

MATCH_IOU = 0.5


def iou(a, b) -> float:
    ax0, ay0, ax1, ay1 = a["x"], a["y"], a["x"] + a["w"], a["y"] + a["h"]
    bx0, by0, bx1, by1 = b["x"], b["y"], b["x"] + b["w"], b["y"] + b["h"]
    ix = max(0, min(ax1, bx1) - max(ax0, bx0))
    iy = max(0, min(ay1, by1) - max(ay0, by0))
    inter = ix * iy
    union = a["w"] * a["h"] + b["w"] * b["h"] - inter
    return inter / union if union > 0 else 0.0


def drop_nested(cards):
    """A panel inside a panel is one card for scoring purposes.

    The render tree reports both, and counting the outer and the inner as
    separate ground truth would penalise a detector that correctly reports
    one card.
    """
    out = []
    for c in sorted(cards, key=lambda r: -(r["w"] * r["h"])):
        if any(iou(c, k) > 0.6 for k in out):
            continue
        out.append(c)
    return out


def score(png: str):
    name = os.path.basename(png)[:-4]
    truth_path = os.path.join(HOLDOUT, name + ".json")
    if not os.path.exists(truth_path):
        return None
    with open(truth_path) as fh:
        truth = json.load(fh)
    cards = drop_nested(truth["cards"])
    if not cards:
        return None

    img = _img.load(png)
    spec = _analyze.analyze(img, png)
    ocr = _ocr.recognize(png)
    sem = _semantics.derive(spec, ocr, img=img)
    found = [
        {"x": e.x, "y": e.y, "w": e.w, "h": e.h} for e in sem.elements
    ]

    taken = set()
    total, matched = 0.0, 0
    for c in cards:
        best, best_j = 0.0, -1
        for j, f in enumerate(found):
            if j in taken:
                continue
            v = iou(c, f)
            if v > best:
                best, best_j = v, j
        if best >= MATCH_IOU:
            taken.add(best_j)
            matched += 1
        total += best
    return {
        "name": name,
        "size": f"{truth['width']}x{truth['height']}",
        "truth": len(cards),
        "found": len(found),
        "matched": matched,
        "mean_iou": total / len(cards),
        "spurious": len(found) - len(taken),
        "source": sem.region_source,
    }


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(prog="holdout")
    ap.add_argument("--json", default=None)
    a = ap.parse_args(argv)

    pngs = sorted(glob.glob(os.path.join(HOLDOUT, "*.png")))
    if not pngs:
        print(
            "No holdout screenshots. Generate them first:\n"
            "  cd example && flutter test test/holdout_test.dart "
            "--tags holdout --update-goldens"
        )
        return 1

    rows = [r for r in (score(p) for p in pngs) if r]
    if not rows:
        print("Holdout PNGs exist but no ground-truth JSON beside them.")
        return 1

    head = (
        f"{'layout':28s} {'size':>10s} {'src':>5s} "
        f"{'truth':>5s} {'found':>5s} {'match':>5s} {'meanIoU':>8s} {'spur':>4s}"
    )
    print(head)
    print("-" * len(head))
    for r in rows:
        print(
            f"{r['name']:28s} {r['size']:>10s} {r['source']:>5s} "
            f"{r['truth']:5d} {r['found']:5d} {r['matched']:5d} "
            f"{r['mean_iou']:8.3f} {r['spurious']:4d}"
        )
    print("-" * len(head))
    truth = sum(r["truth"] for r in rows)
    matched = sum(r["matched"] for r in rows)
    mean = sum(r["mean_iou"] for r in rows) / len(rows)
    print(
        f"{'total':28s} {'':>10s} {'':>5s} {truth:5d} "
        f"{sum(r['found'] for r in rows):5d} {matched:5d} {mean:8.3f} "
        f"{sum(r['spurious'] for r in rows):4d}"
    )
    print(f"\nrecall at IoU>={MATCH_IOU}: {matched}/{truth} "
          f"({100.0 * matched / truth:.0f}%)")

    if a.json:
        os.makedirs(os.path.dirname(a.json) or ".", exist_ok=True)
        with open(a.json, "w") as fh:
            json.dump(rows, fh, indent=2)
        print(f"wrote {a.json}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
