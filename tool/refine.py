#!/usr/bin/env python3
"""Offline render -> compare -> refine loop for screenshot-derived screens.

The generator makes one guess at a screen's presentation values. This loop
checks that guess against the reference by actually rendering it, then tries a
bounded set of alternatives and keeps only those that measurably improve the
result.

Refinement operates on PRESENTATION KNOBS -- spacing, radii, grid gaps,
breakpoints -- and regenerates the screen from them. It never edits generated
source text. That distinction is what makes the loop safe: every candidate is
produced by the same generator from the same IR, so a candidate cannot
introduce a syntax error, drop a widget or rewrite a binding. The worst a bad
candidate can do is look wrong, and the metrics catch that.

Fully offline: Apple Vision (or tesseract) for text, Flutter's own test
renderer for pixels, nothing else.

Usage:
    python3 tool/refine.py example/test/screenshots/12_....png
    python3 tool/refine.py ref.png --iterations 3 --budget 300
    python3 tool/refine.py ref.png --apply -o lib/ui
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import _img                       # noqa: E402
import _metrics                   # noqa: E402
import _ocr                       # noqa: E402
import _semantics                 # noqa: E402
import _snapshot                  # noqa: E402
from _analyze import analyze      # noqa: E402
from _generate import generate    # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
EXAMPLE = os.path.join(ROOT, "example")
SUBJECT = os.path.join(EXAMPLE, "lib", "gen_check", "refine_subject.dart")
SHOTS = os.path.join(EXAMPLE, "test", "screenshots")
HARNESS = os.path.join("test", "gen_check", "refine_capture_test.dart")

# Candidate values per knob, in deterministic order. The first entry of each
# list is never assumed to be the default; the loop starts from whatever the
# generator chose and only moves when a move measures better.
KNOB_SPACE = {
    "radius": [0, 2, 4, 6, 8, 10, 12, 16, 20, 24],
    "padding": [8, 12, 16, 20, 24, 32],
    "grid_spacing": [8, 12, 16, 20, 24],
    "column_gap": [8, 12, 16, 20, 24],
    "section_gap": [16, 24, 32, 40],
    "min_item": [180, 220, 260, 300, 340, 380],
    "collapse_breakpoint": [480, 560, 720, 900],
}

# Order matters: geometry first, then rhythm, then breakpoints. A radius change
# is cheap to judge; a breakpoint change only shows up at some widths.
KNOB_ORDER = [
    "radius",
    "min_item",
    "padding",
    "grid_spacing",
    "column_gap",
    "section_gap",
    "collapse_breakpoint",
]


class Renderer:
    """Writes a candidate, renders it through Flutter, reads back the PNG."""

    def __init__(self, viewport, quiet=False, extra_viewports=()):
        self.w, self.h = viewport
        # Fidelity can only be judged against the reference, which exists at
        # one size. These extra sizes are rendered to check that a candidate
        # does not fix the reference viewport by breaking every other one.
        self.extra_viewports = list(extra_viewports)
        self.quiet = quiet
        self.renders = 0
        self.cache_hits = 0
        self._backup = None

    def __enter__(self):
        if os.path.exists(SUBJECT):
            self._backup = open(SUBJECT, "r").read()
        return self

    def __exit__(self, *exc):
        # The subject file is scratch space inside the example app. Whatever
        # was there before the run goes back, accepted candidate or not.
        if self._backup is not None:
            with open(SUBJECT, "w") as fh:
                fh.write(self._backup)

    def responsive_check(self, dart: str):
        """Renders at the extra viewports; returns a reason to reject, or "".

        Run only on a candidate that already improved the reference viewport,
        so the cost is a couple of renders per accepted move rather than per
        candidate.
        """
        for (w, h) in self.extra_viewports:
            img, overflow, ok = self.render(dart, "refine_responsive", (w, h))
            if not ok:
                return f"does not build at {w}x{h}"
            if overflow:
                return f"overflows at {w}x{h} ({overflow})"
        return ""

    def render(self, dart: str, out_name: str, size=None):
        """Returns (image, overflow, ok). `ok` is False if it did not build."""
        os.makedirs(os.path.dirname(SUBJECT), exist_ok=True)
        with open(SUBJECT, "w") as fh:
            fh.write(dart)
        w, h = size or (self.w, self.h)

        env = dict(os.environ)
        env.update({
            "MAGIC_REFINE_W": str(w),
            "MAGIC_REFINE_H": str(h),
            "MAGIC_REFINE_OUT": out_name,
        })
        proc = subprocess.run(
            ["flutter", "test", HARNESS, "--update-goldens"],
            cwd=EXAMPLE, capture_output=True, text=True, env=env, timeout=600,
        )
        self.renders += 1

        overflow = 0
        for line in proc.stdout.splitlines():
            if line.startswith("MAGIC_REFINE_RESULT"):
                for part in line.split():
                    if part.startswith("overflow="):
                        overflow = int(part.split("=", 1)[1])

        if proc.returncode != 0:
            if not self.quiet:
                tail = (proc.stdout + proc.stderr).strip().splitlines()[-3:]
                print("      render failed: " + " / ".join(tail))
            return None, overflow, False

        png = os.path.join(SHOTS, out_name + ".png")
        if not os.path.exists(png):
            return None, overflow, False
        return _img.load(png), overflow, True


def measure(ref, cand_img, overflow, ok):
    """Compare a candidate render against the reference bundle."""
    if cand_img is None or not ok:
        bad = _metrics.Metrics(overflow=overflow, analysis_ok=False)
        bad.ssim = 0.0
        bad.text_placement = 1.0
        return bad
    cand_spec = analyze(cand_img, ref["cand_png"])
    cand_ocr = _ocr.recognize(ref["cand_png"])
    # Regions have to come from the same detector on both sides. Comparing
    # the reference's text-derived regions against the candidate's
    # colour-detected ones scored a constant zero on every borderless
    # screenshot, because one side had no colour-detected cards at all.
    cand_sem = _semantics.derive(cand_spec, cand_ocr, img=cand_img)
    return _metrics.compare(
        ref["img"], ref["spec"], ref["ocr"],
        cand_img, cand_spec, cand_ocr,
        overflow=overflow, analysis_ok=ok,
        ref_regions=ref["regions"], cand_regions=cand_sem.elements,
    )


# A candidate may shift text slightly if it buys a real structural gain, but
# never just to tidy spacing. Without this a run traded a measurable placement
# regression for an SSIM gain it could have had anyway.
PLACEMENT_TOLERANCE = 0.005
PLACEMENT_PAYS_FOR_ITSELF = 0.02  # required SSIM gain to allow the shift

# Likewise in the other direction: similarity may be traded away, but only
# for structure that is worth more than the pixels. The IoU figure is the
# bar a real reflow clears (screenshots 06, 11, 13 and 15 all gained 0.25 or
# more); the placement figure is the bar a real re-alignment clears.
SSIM_TOLERANCE = 0.002
SSIM_PAYS_FOR_ITSELF_IOU = 0.05
SSIM_PAYS_FOR_ITSELF_PLACE = 0.01


def gates(base: _metrics.Metrics, cand: _metrics.Metrics) -> str:
    """Reasons to reject a candidate outright. Empty string means accepted."""
    if not cand.analysis_ok:
        return "did not build"
    if cand.overflow > base.overflow:
        return f"introduces overflow ({base.overflow} -> {cand.overflow})"
    if cand.text_coverage < base.text_coverage - 1e-9:
        return (
            f"loses text ({base.text_coverage:.2f} -> {cand.text_coverage:.2f})"
        )
    if cand.region_count_delta > base.region_count_delta + 2:
        return "component count drifts too far from the reference"

    drift = cand.text_placement - base.text_placement
    if drift > PLACEMENT_TOLERANCE:
        if cand.ssim - base.ssim < PLACEMENT_PAYS_FOR_ITSELF:
            return (
                f"moves text ({base.text_placement:.3f} -> "
                f"{cand.text_placement:.3f}) without a structural gain"
            )

    # The mirror of the rule above, and the reason screenshot 10 regressed in
    # the previous run. A single scalar cost lets a gain in a cheap term pay
    # for a loss in an expensive one, and the loss never appears in the log.
    # A candidate may give up pixel similarity, but only to buy structure:
    # either the regions line up materially better, or the text does.
    drop = base.ssim - cand.ssim
    if drop > SSIM_TOLERANCE:
        iou_gain = cand.region_iou - base.region_iou
        place_gain = base.text_placement - cand.text_placement
        if iou_gain < SSIM_PAYS_FOR_ITSELF_IOU \
                and place_gain < SSIM_PAYS_FOR_ITSELF_PLACE:
            return (
                f"loses similarity ({base.ssim:.3f} -> {cand.ssim:.3f}) "
                f"for no structural gain (iou {iou_gain:+.3f}, "
                f"place {place_gain:+.3f})"
            )
    return ""


def analyze_ok() -> bool:
    proc = subprocess.run(
        ["flutter", "analyze", "lib/gen_check"],
        cwd=EXAMPLE, capture_output=True, text=True, timeout=600,
    )
    return proc.returncode == 0


# Checked for responsiveness on every accepted candidate: a phone, a tablet
# and a desktop window. Narrow catches overflow, wide catches orphaned
# layouts.
RESPONSIVE_VIEWPORTS = [(320, 568), (768, 1024), (1440, 900)]


def refine(reference: str, class_name: str, viewport, iterations: int,
           budget: float, quiet: bool, responsive: bool = True):
    img = _img.load(reference)
    spec = analyze(img, reference)
    ocr = _ocr.recognize(reference)
    sem = _semantics.derive(spec, ocr, img=img)

    out_name = "refine_candidate"
    ref = {
        "img": img, "spec": spec, "ocr": ocr,
        "regions": list(sem.elements),
        "cand_png": os.path.join(SHOTS, out_name + ".png"),
    }

    started = time.time()
    history = []
    accepted, rejected = [], []

    extra = [v for v in RESPONSIVE_VIEWPORTS if v != tuple(viewport)] \
        if responsive else []
    with Renderer(viewport, quiet=quiet, extra_viewports=extra) as renderer:
        # Different knob values often produce byte-identical source: a knob
        # that only applies to an IR node this screen does not contain changes
        # nothing. Measured across three references, 7 to 10 of 21 candidates
        # were duplicates, and rendering them again cost about 40% of the run
        # for no information. Keyed on the source itself, so the cache can
        # never return a result for code that differs.
        seen = {}

        def score(knobs):
            dart = generate(spec, class_name, sem, knobs)
            key = hashlib.sha1(dart.encode("utf-8")).hexdigest()
            if key in seen:
                renderer.cache_hits += 1
                return seen[key], dart
            cimg, overflow, ok = renderer.render(dart, out_name)
            m = measure(ref, cimg, overflow, ok)
            seen[key] = m
            return m, dart

        best_knobs = {}
        best, best_dart = score(best_knobs)
        history.append(("baseline", dict(best_knobs), best))
        if not quiet:
            print(f"  baseline   {best.header()}")
            print(f"             {best.row()}   cost {best.cost():.4f}")

        for it in range(1, iterations + 1):
            if time.time() - started > budget:
                if not quiet:
                    print(f"  stopping: time budget {budget:.0f}s reached")
                break

            improved = False
            for knob in KNOB_ORDER:
                current = best_knobs.get(knob)
                for value in KNOB_SPACE[knob]:
                    if value == current:
                        continue
                    if time.time() - started > budget:
                        break
                    trial = dict(best_knobs)
                    trial[knob] = value
                    m, dart = score(trial)
                    why = gates(best, m)
                    if why:
                        rejected.append((knob, value, why))
                        if not quiet:
                            print(f"    {knob}={value:<4} rejected: {why}")
                        continue
                    if m.cost() < best.cost() - 1e-6:
                        why = renderer.responsive_check(dart)
                        if why:
                            rejected.append((knob, value, why))
                            if not quiet:
                                print(f"    {knob}={value:<4} rejected: {why}")
                            continue
                        if not quiet:
                            print(f"    {knob}={value:<4} ACCEPT  "
                                  f"{m.row()}  cost {m.cost():.4f}")
                        accepted.append((knob, value, best.cost(), m.cost()))
                        best, best_knobs, best_dart = m, trial, dart
                        improved = True
                    else:
                        rejected.append(
                            (knob, value, f"no gain ({m.cost():.4f})")
                        )
            history.append((f"iteration {it}", dict(best_knobs), best))
            if not improved:
                if not quiet:
                    print(f"  converged after iteration {it}")
                break

        # Leave the winning candidate rendered so its PNG matches the report.
        final_img, final_overflow, final_ok = renderer.render(best_dart, out_name)
        final = measure(ref, final_img, final_overflow, final_ok)
        lint_ok = analyze_ok()

    return {
        "reference": reference,
        "viewport": list(viewport),
        "renders": renderer.renders,
        "cache_hits": renderer.cache_hits,
        "seconds": round(time.time() - started, 1),
        "knobs": best_knobs,
        "baseline": history[0][2].to_dict(),
        "final": final.to_dict(),
        "responsive_viewports": extra,
        "accepted": accepted,
        "rejected_count": len(rejected),
        "analysis_ok": lint_ok,
        "dart": best_dart,
    }


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(
        prog="refine",
        description="Render, compare and refine a screenshot-derived screen.",
    )
    ap.add_argument("reference")
    ap.add_argument("--class", dest="cls", default="RefineSubject",
                    help="class name used while refining (default RefineSubject)")
    ap.add_argument("--width", type=int, default=0)
    ap.add_argument("--height", type=int, default=0)
    ap.add_argument("--iterations", type=int, default=2)
    ap.add_argument("--budget", type=float, default=900.0,
                    help="wall-clock seconds before stopping (default 900)")
    ap.add_argument("-o", "--out-dir", default=None,
                    help="write the refined screen here (no snapshot)")
    ap.add_argument("--apply", metavar="PATH", default=None,
                    help="write the refined screen to this project-relative "
                         "path, taking a snapshot first so the existing "
                         "`revert` and `history` commands can undo it")
    ap.add_argument("--project-root", default=os.getcwd(),
                    help="root that --apply paths are relative to")
    ap.add_argument("--preview", action="store_true",
                    help="with --apply, print the diff and write nothing")
    ap.add_argument("--json", default=None, help="write the report here")
    ap.add_argument("--fast", action="store_true",
                    help="trim each knob to three candidates, for sweeps")
    ap.add_argument("--no-responsive", action="store_true",
                    help="skip the extra viewport checks (faster, less safe)")
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args(argv)

    if not os.path.isfile(a.reference):
        print(f"error: no such file: {a.reference}", file=sys.stderr)
        return 2

    if a.fast:
        # A coarse pass over the same ordered space: first, middle and last of
        # each knob. Enough to show whether a knob matters at all, which is
        # what a 16-reference sweep needs; a focused run uses the full space.
        for k, values in list(KNOB_SPACE.items()):
            if len(values) > 3:
                KNOB_SPACE[k] = [values[0], values[len(values) // 2], values[-1]]

    probe = _img.load(a.reference)
    viewport = (a.width or probe.w, a.height or probe.h)

    if not a.quiet:
        print(f"Refining {os.path.basename(a.reference)} "
              f"at {viewport[0]}x{viewport[1]}")

    report = refine(a.reference, a.cls, viewport, a.iterations, a.budget,
                    a.quiet, responsive=not a.no_responsive)

    if not a.quiet:
        b, f = report["baseline"], report["final"]
        print()
        print("  metric            before      after")
        for key in ("ssim", "region_iou", "text_coverage", "text_placement",
                    "type_size_delta", "bg_delta", "surface_delta",
                    "radius_delta", "overflow"):
            bv, fv = b[key], f[key]
            arrow = ""
            if isinstance(bv, (int, float)) and abs(fv - bv) > 1e-9:
                better = fv > bv if key in ("ssim", "region_iou",
                                            "text_coverage") else fv < bv
                arrow = "  better" if better else "  WORSE"
            print(f"  {key:16s} {bv:9.3f}  {fv:9.3f}{arrow}")
        print()
        print(f"  knobs changed: {report['knobs'] or 'none'}")
        print(f"  renders {report['renders']} "
              f"(+{report['cache_hits']} served from cache), "
              f"{report['seconds']}s, {len(report['accepted'])} accepted, "
              f"{report['rejected_count']} rejected")
        print(f"  flutter analyze: {'clean' if report['analysis_ok'] else 'FAILED'}")

    if a.apply:
        target = os.path.join(a.project_root, a.apply)
        before = ""
        if os.path.exists(target):
            with open(target, "r") as fh:
                before = fh.read()
        if a.preview:
            print()
            print(_snapshot.unified_diff(before, report["dart"], a.apply))
            print("preview only; nothing was written")
        else:
            txn = _snapshot.commit(
                a.project_root,
                {a.apply: report["dart"]},
                screens=[a.cls],
                reference=os.path.abspath(a.reference),
                validation={
                    "ssim_before": report["baseline"]["ssim"],
                    "ssim_after": report["final"]["ssim"],
                    "knobs": report["knobs"],
                    "analysis_ok": report["analysis_ok"],
                },
            )
            print(f"applied to {a.apply}")
            print(f"transaction {txn['id']}")
            print("revert with: dart run magic_adaptive_ui_cli:revert "
                  f"{txn['id']}")

    if a.out_dir:
        os.makedirs(a.out_dir, exist_ok=True)
        path = os.path.join(a.out_dir, _snake(a.cls) + ".dart")
        with open(path, "w") as fh:
            fh.write(report["dart"])
        if shutil.which("dart"):
            subprocess.run(["dart", "format", path], capture_output=True)
        print(f"wrote {path}")

    if a.json:
        payload = {k: v for k, v in report.items() if k != "dart"}
        with open(a.json, "w") as fh:
            json.dump(payload, fh, indent=2)
        print(f"wrote {a.json}")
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
