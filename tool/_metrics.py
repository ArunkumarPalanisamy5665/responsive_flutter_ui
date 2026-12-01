"""Visual comparison metrics for the refinement loop.

Every metric is reported separately and on its own scale. Rolling them into
one score would let a candidate that fixed a colour hide the fact that it
wrecked the layout, which is precisely the failure this loop has to avoid.

All metrics are computed offline from two images plus the measurements already
produced by the analysis pipeline. Lower is better for every `*_delta`;
higher is better for every `*_similarity`.
"""

from __future__ import annotations

import math
import os
import sys
from dataclasses import dataclass, field, asdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from _analyze import dist2  # noqa: E402


def _rgb(hexstr):
    h = hexstr.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# ----------------------------------------------------------------- structure


def gray(img, width=128):
    im = img.resized(width)
    out = []
    for i in range(im.w * im.h):
        o = i * 3
        out.append(
            0.299 * im.px[o] + 0.587 * im.px[o + 1] + 0.114 * im.px[o + 2]
        )
    return out, im.w, im.h


def ssim(a_img, b_img, width=128, win=8, stride=4) -> float:
    """Windowed SSIM over the luma channel."""
    a, w, h = gray(a_img, width)
    b, w2, h2 = gray(b_img, width)
    if (w, h) != (w2, h2):
        # Compare on shared geometry rather than refusing: a candidate render
        # may differ by a pixel after rounding.
        h = min(h, h2)
    c1, c2 = (0.01 * 255) ** 2, (0.03 * 255) ** 2
    total, n = 0.0, 0
    for y in range(0, max(1, h - win), stride):
        for x in range(0, max(1, w - win), stride):
            sa = sb = saa = sbb = sab = 0.0
            for j in range(win):
                row = (y + j) * w
                for i in range(win):
                    va, vb = a[row + x + i], b[row + x + i]
                    sa += va
                    sb += vb
                    saa += va * va
                    sbb += vb * vb
                    sab += va * vb
            m = win * win
            ma, mb = sa / m, sb / m
            va = saa / m - ma * ma
            vb = sbb / m - mb * mb
            cov = sab / m - ma * mb
            total += ((2 * ma * mb + c1) * (2 * cov + c2)) / (
                (ma * ma + mb * mb + c1) * (va + vb + c2)
            )
            n += 1
    return total / n if n else 0.0


# -------------------------------------------------------------- text metrics


def _norm(s: str) -> str:
    return "".join(ch for ch in s.lower() if ch.isalnum())


def text_metrics(ref_lines, cand_lines, ref_w, ref_h, cand_w, cand_h):
    """Coverage, placement and type-size agreement for recognised text.

    Text is the one element whose identity is known on both sides, so it is
    the most direct evidence of whether the layout matches: if "Total revenue"
    sits a third of the way down the reference and near the bottom of the
    candidate, the structure is wrong however similar the pixels are.
    """
    ref_by = {}
    for l in ref_lines:
        ref_by.setdefault(_norm(l.text), []).append(l)
    cand_by = {}
    for l in cand_lines:
        cand_by.setdefault(_norm(l.text), []).append(l)

    shared = [k for k in ref_by if k and k in cand_by]
    coverage = len(shared) / len(ref_by) if ref_by else 0.0

    if not shared:
        return coverage, 1.0, 1.0

    place, size = [], []
    for k in shared:
        r, c = ref_by[k][0], cand_by[k][0]
        rx, ry = r.cx / max(ref_w, 1), r.cy / max(ref_h, 1)
        cx, cy = c.cx / max(cand_w, 1), c.cy / max(cand_h, 1)
        place.append(math.hypot(rx - cx, ry - cy))
        rh = r.h / max(ref_h, 1)
        ch = c.h / max(cand_h, 1)
        size.append(abs(rh - ch) / max(rh, 1e-6))

    return coverage, sum(place) / len(place), sum(size) / len(size)


# ------------------------------------------------------------ region metrics


def _iou(a, b) -> float:
    ax0, ay0, ax1, ay1 = a.x, a.y, a.x + a.w, a.y + a.h
    bx0, by0, bx1, by1 = b.x, b.y, b.x + b.w, b.y + b.h
    ix = max(0, min(ax1, bx1) - max(ax0, bx0))
    iy = max(0, min(ay1, by1) - max(ay0, by0))
    inter = ix * iy
    union = a.w * a.h + b.w * b.h - inter
    return inter / union if union > 0 else 0.0


def region_similarity(ref_regions, cand_regions, ref_w, ref_h, cand_w, cand_h):
    """Mean IoU of greedily matched regions, plus the count difference.

    Regions are normalised to a common box first, so a desktop render and its
    reference are compared on proportion rather than raw pixels.
    """
    if not ref_regions or not cand_regions:
        return 0.0, abs(len(ref_regions) - len(cand_regions))

    class _R:
        __slots__ = ("x", "y", "w", "h")

        def __init__(self, r, sw, sh):
            self.x = r.x / sw
            self.y = r.y / sh
            self.w = r.w / sw
            self.h = r.h / sh

    a = [_R(r, max(ref_w, 1), max(ref_h, 1)) for r in ref_regions]
    b = [_R(r, max(cand_w, 1), max(cand_h, 1)) for r in cand_regions]

    taken, total = set(), 0.0
    for r in a:
        best, best_j = 0.0, -1
        for j, c in enumerate(b):
            if j in taken:
                continue
            v = _iou(r, c)
            if v > best:
                best, best_j = v, j
        if best_j >= 0:
            taken.add(best_j)
        total += best
    return total / len(a), abs(len(ref_regions) - len(cand_regions))


# ------------------------------------------------------------------ bundling


@dataclass
class Metrics:
    ssim: float = 0.0
    bg_delta: float = 0.0
    surface_delta: float = 0.0
    accent_delta: float = 0.0
    radius_delta: float = 0.0
    treatment_match: bool = True
    region_iou: float = 0.0
    region_count_delta: int = 0
    text_coverage: float = 0.0
    text_placement: float = 1.0
    type_size_delta: float = 1.0
    overflow: int = 0
    analysis_ok: bool = True

    def to_dict(self):
        return asdict(self)

    def header(self) -> str:
        return (
            f"{'ssim':>6s} {'iou':>5s} {'cover':>5s} {'place':>5s} "
            f"{'type':>5s} {'bgD':>5s} {'surfD':>6s} {'radD':>4s} {'ovf':>3s}"
        )

    def row(self) -> str:
        return (
            f"{self.ssim:6.3f} {self.region_iou:5.3f} {self.text_coverage:5.2f} "
            f"{self.text_placement:5.3f} {self.type_size_delta:5.2f} "
            f"{self.bg_delta:5.1f} {self.surface_delta:6.1f} "
            f"{self.radius_delta:4.0f} {self.overflow:3d}"
        )

    # Lower is better.
    def cost(self) -> float:
        """A single ordering key, used ONLY to rank candidates.

        Reported metrics are never collapsed into this; it exists so the loop
        has a deterministic preference when two candidates each improve
        something different. Placement and structure dominate, because a
        colour tweak must never outrank a layout fix.
        """
        return (
            (1.0 - self.ssim) * 2.0
            + (1.0 - self.region_iou) * 2.0
            + self.text_placement * 3.0
            + (1.0 - self.text_coverage) * 1.5
            + self.type_size_delta * 0.5
            + math.sqrt(self.bg_delta) * 0.02
            + math.sqrt(self.surface_delta) * 0.02
            + self.radius_delta * 0.01
            + self.overflow * 1.0
        )


def compare(ref_img, ref_spec, ref_ocr, cand_img, cand_spec, cand_ocr,
            overflow: int = 0, analysis_ok: bool = True,
            ref_regions=None, cand_regions=None) -> Metrics:
    cov, place, size = text_metrics(
        ref_ocr.lines, cand_ocr.lines,
        ref_img.w, ref_img.h, cand_img.w, cand_img.h,
    )
    iou, cdelta = region_similarity(
        ref_regions if ref_regions is not None else ref_spec.cards,
        cand_regions if cand_regions is not None else cand_spec.cards,
        ref_img.w, ref_img.h, cand_img.w, cand_img.h,
    )
    return Metrics(
        ssim=ssim(ref_img, cand_img),
        bg_delta=math.sqrt(dist2(_rgb(ref_spec.background), _rgb(cand_spec.background))),
        surface_delta=math.sqrt(dist2(_rgb(ref_spec.surface), _rgb(cand_spec.surface))),
        accent_delta=math.sqrt(dist2(_rgb(ref_spec.accent), _rgb(cand_spec.accent))),
        radius_delta=abs(ref_spec.radius - cand_spec.radius),
        treatment_match=ref_spec.outlined_surfaces == cand_spec.outlined_surfaces,
        region_iou=iou,
        region_count_delta=cdelta,
        text_coverage=cov,
        text_placement=place,
        type_size_delta=size,
        overflow=overflow,
        analysis_ok=analysis_ok,
    )
