#!/usr/bin/env python3
"""Compares a rendered screen against a reference screenshot.

Reports two very different things, deliberately:

  * SSIM, a pixel-structure score. It is only meaningful when the two images
    show the SAME CONTENT. Comparing an orders list against a dashboard
    reference gives a low score no matter how good the redesign is, so SSIM
    alone is a misleading success metric.

  * Design-token distance: how far the rendered screen's measured background,
    surface, accent and corner radius sit from the reference's. This is the
    metric that actually tracks "did the design language move closer", and it
    is comparable across different content.
"""
from __future__ import annotations

import argparse
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import _img                       # noqa: E402
from _analyze import analyze, dist2  # noqa: E402
import _ocr          # noqa: E402
import _semantics    # noqa: E402


def gray(img, width=128):
    im = img.resized(width)
    out, w, h = [], im.w, im.h
    for y in range(h):
        row = []
        for x in range(w):
            r, g, b = im.get(x, y)
            row.append(0.299 * r + 0.587 * g + 0.114 * b)
        out.append(row)
    return out, w, h


def ssim(a, b):
    """Windowed SSIM (8x8, stride 4) on equal-sized grayscale matrices."""
    C1, C2 = (0.01 * 255) ** 2, (0.03 * 255) ** 2
    h = min(len(a), len(b))
    w = min(len(a[0]), len(b[0]))
    scores = []
    for y0 in range(0, h - 7, 4):
        for x0 in range(0, w - 7, 4):
            xs, ys = [], []
            for dy in range(8):
                for dx in range(8):
                    xs.append(a[y0 + dy][x0 + dx])
                    ys.append(b[y0 + dy][x0 + dx])
            n = len(xs)
            mx, my = sum(xs) / n, sum(ys) / n
            vx = sum((v - mx) ** 2 for v in xs) / (n - 1)
            vy = sum((v - my) ** 2 for v in ys) / (n - 1)
            cov = sum((xs[i] - mx) * (ys[i] - my) for i in range(n)) / (n - 1)
            scores.append(
                ((2 * mx * my + C1) * (2 * cov + C2))
                / ((mx * mx + my * my + C1) * (vx + vy + C2))
            )
    return sum(scores) / len(scores) if scores else 0.0


def _rgb(hexstr):
    h = hexstr.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def token_distance(spec, ref):
    """0 = identical design language. Lower is closer."""
    d_bg = math.sqrt(dist2(_rgb(spec.background), _rgb(ref.background)))
    d_sf = math.sqrt(dist2(_rgb(spec.surface), _rgb(ref.surface)))
    d_ac = math.sqrt(dist2(_rgb(spec.accent), _rgb(ref.accent)))
    d_r = abs(spec.radius - ref.radius)
    d_o = 0 if spec.outlined_surfaces == ref.outlined_surfaces else 25
    total = (d_bg + d_sf) / 2 * 0.35 + d_ac * 0.15 + d_r * 2.0 + d_o
    return {
        "background": round(d_bg, 1),
        "surface": round(d_sf, 1),
        "accent": round(d_ac, 1),
        "radius": d_r,
        "surface_treatment": "match" if d_o == 0 else "differs",
        "total": round(total, 1),
    }


def _measure(img, path):
    """Measure an image the same way the generator does.

    Running bare `analyze` on one side and the full pipeline on the other made
    the token distance meaningless: the reference's card fill was still the
    colour the pixel pass guessed, while the candidate was built from the
    fill re-measured inside the recovered regions. Both sides go through the
    same path here, so the numbers are comparable.
    """
    spec = analyze(img, path)
    try:
        _semantics.derive(spec, _ocr.recognize(path), img=img)
    except Exception:
        pass  # measurement must never fail a comparison
    return spec


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("reference")
    ap.add_argument("candidates", nargs="+")
    args = ap.parse_args(argv)

    ref_img = _img.load(args.reference)
    ref = _measure(ref_img, args.reference)
    rg, rw, rh = gray(ref_img)

    print(f"reference  {os.path.basename(args.reference)}  "
          f"bg {ref.background} surface {ref.surface} accent {ref.accent} "
          f"radius {ref.radius} "
          f"{'outlined' if ref.outlined_surfaces else 'shadowed'}")
    print()
    rows = []
    for c in args.candidates:
        cim = _img.load(c)
        cs = _measure(cim, c)
        cg, _, _ = gray(cim)
        s = ssim(rg, cg)
        td = token_distance(cs, ref)
        rows.append((os.path.basename(c), s, td, cs))

    name_w = max(len(r[0]) for r in rows)
    print(f"{'candidate'.ljust(name_w)}  {'SSIM':>6}  {'tokenΔ':>7}  "
          f"{'bg':>6} {'surf':>6} {'radius':>6}  treatment")
    for name, s, td, cs in rows:
        print(f"{name.ljust(name_w)}  {s:6.3f}  {td['total']:7.1f}  "
              f"{td['background']:6.1f} {td['surface']:6.1f} "
              f"{td['radius']:6d}  {td['surface_treatment']}")
    print()
    if len(rows) == 2:
        a, b = rows[0], rows[1]
        delta = a[2]["total"] - b[2]["total"]
        verdict = ("closer to the reference" if delta > 0
                   else "no closer" if delta == 0 else "further away")
        print(f"token distance moved {a[2]['total']:.1f} -> {b[2]['total']:.1f} "
              f"({verdict})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
