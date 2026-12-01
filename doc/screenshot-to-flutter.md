# Screenshot to Flutter

Convert a reference screenshot into a responsive Flutter screen, entirely on
your own machine. No API keys, no cloud service, no model downloads, no
network access at any point.

The tooling lives in `tool/` and is plain Python 3 using only the standard
library. It is a development-time toolchain: the Flutter code it generates has
no dependency on it and runs wherever Flutter runs.

---

## 1. What it does

```
screenshot
   -> text recognition          (Apple Vision, or Tesseract)
   -> geometry analysis         (colours, radii, card regions, sidebar, nav)
   -> recursive XY-cut          (layout hierarchy from whitespace)
   -> nested layout IR          (typed tree: screen/header/grid/card/text/...)
   -> Flutter generation        (SmartGrid, SmartFlex, AdaptiveScaffold, FluidText)
   -> render / compare / refine (optional, measured against the reference)
   -> reviewable Dart
```

Two rules shape every output:

- **Design chrome is reproduced.** Headings, metric labels, navigation names
  and button captions come from the image.
- **Application data is not.** Metric values and deltas become fields marked
  `TODO: bind`. A number read off a screenshot never ends up inlined in a
  widget tree.

---

## 2. Requirements

| | Requirement |
|---|---|
| Python | 3.9 or newer, standard library only |
| Flutter | Required only for the refinement loop, which renders candidates |
| Text recognition | See below — optional, but without it every label is a placeholder |

### Text recognition by host

| Host | Backend | Setup |
|---|---|---|
| macOS | Apple Vision | None. A small Swift helper is compiled once on first use and cached. Needs the Xcode command line tools (`xcode-select --install`). |
| Windows | Tesseract | Install the UB-Mannheim build and put `tesseract.exe` on `PATH`, or set `MAGIC_TESSERACT` to its full path. |
| Linux | Tesseract | `apt install tesseract-ocr`, `dnf install tesseract`, or `pacman -S tesseract`. |

Check what the current host has:

```bash
python3 tool/_ocr.py --check
```

```
host: Darwin (darwin)
  apple-vision  READY   ~/Library/Caches/magic_adaptive_ui/ocr/<hash>/vision_ocr
  tesseract     no      tesseract not found. Install with: brew install tesseract
```

Both backends normalise to the same line and bounding-box schema, so the rest
of the pipeline cannot tell which produced a result.

**Verification status:** Apple Vision is exercised continuously on macOS. The
Tesseract path's parsing and normalisation are covered by tests against
recorded output, but it has **not been executed on Windows or Linux**. Treat
those as implemented and unverified.

---

## 3. Converting a screenshot

```bash
python3 tool/screenshot_to_flutter.py design.png --class DashboardScreen -o lib/ui
```

Writes `lib/ui/dashboard_screen.dart` and `lib/ui/design_spec.json`, and runs
`dart format` on the result.

Useful flags:

| Flag | Effect |
|---|---|
| `--json-only` | Emit the measured specification, no Dart |
| `--no-ocr` | Skip recognition; every label becomes a placeholder |
| `--ocr {auto,vision,tesseract,none}` | Force a backend |
| `--ocr-fast` | Trade recognition accuracy for speed |
| `--ocr-check` | Report backend availability and exit |
| `--quiet` | Suppress the summary |

PNG needs no dependencies at all. JPG and WebP need Pillow if you have it.

### Reading the summary

```
Measured design specification
  background      #F7F8FA
  card surface    #FFFFFF
  corner radius   ~16px
  matched preset  MagicPreset.premiumSaaS

Recognised content
  page title      Overview
  destinations    Overview, Catalog, Reports, Inbox, Design
  region roles    4 stat
    stat          'Total revenue' = '$48,260'  delta +12.4%
```

Anything the tooling could not resolve is reported rather than guessed.
Regions with no readable text are emitted as `// UNSUPPORTED region ...`
comments, not as plausible-looking cards.

---

## 4. Refining against the reference

The generator makes one guess at spacing, radii and grid proportions. The
refinement loop checks that guess by rendering the screen and comparing it to
the reference, then tries a bounded set of alternatives.

```bash
python3 tool/refine.py design.png --iterations 2
```

```
  metric            before      after
  ssim                 0.584      0.661  better
  region_iou           0.848      0.882  better
  text_coverage        0.917      0.917
  text_placement       0.023      0.029  WORSE
  radius_delta         6.000      0.000  better

  knobs changed: {'padding': 16}
  renders 42 (+9 served from cache), 154.7s, 1 accepted, 39 rejected
  flutter analyze: clean
```

Every metric is reported separately. None is folded into a single headline
number, so a candidate that fixed a colour cannot hide a layout it broke.

### What it may change

Presentation only: radius, padding, grid spacing, column and section gaps,
minimum item width, responsive breakpoints. Candidates are **regenerated
through the normal generator**, never patched into generated source, so a
candidate cannot introduce a syntax error, drop a widget or alter a binding.

### What rejects a candidate

- Fails to build, or `flutter analyze` is not clean
- Introduces overflow at the reference viewport or at 320x568, 768x1024 or
  1440x900
- Loses recognised text
- Drifts the component count far from the reference
- Moves text without a structural gain to pay for it

### Applying the result

```bash
# See the diff, change nothing
python3 tool/refine.py design.png --apply lib/ui/dashboard_screen.dart --preview

# Write it, with a snapshot taken first
python3 tool/refine.py design.png --apply lib/ui/dashboard_screen.dart
```

```
applied to lib/ui/dashboard_screen.dart
transaction txn_2026-11-20T17-48-32-679113
revert with: dart run magic_adaptive_ui_cli:revert txn_2026-11-20T17-48-32-679113
```

The transaction is written in the same format the Dart CLI uses, so
refinements and AST upgrades share one history and one revert.

---

## 5. Upgrading an existing screen

To restyle a screen you already have, without touching how it works:

```bash
dart run magic_adaptive_ui_cli:upgrade lib/ui/orders_screen.dart          # preview
dart run magic_adaptive_ui_cli:upgrade lib/ui/orders_screen.dart --apply
dart run magic_adaptive_ui_cli:history
dart run magic_adaptive_ui_cli:revert <transaction-id>
```

Preview is the default; nothing is written without `--apply`.

A **logic guard** compares the file before and after and refuses the change if
anything functional moved: awaited calls, non-widget invocations, callback
targets, field declarations, control flow, navigation or string literals. The
guard is a hard gate, not a warning. In practice it refuses more often than it
accepts, which is the intended bias.

Transformations are offset-based edits to the original source, so comments and
formatting survive. Snapshots are flushed to disk **before** any project file
is written, and a revert stages every file and commits only if no file has
changed since the snapshot.

---

## 6. Benchmarking

```bash
python3 tool/benchmark.py --checkpoint .bench.json
```

Runs the loop over every reference in `example/test/screenshots/` and prints a
row per screenshot, separating improvements from regressions. Each reference
is checkpointed as it finishes, so an interrupted sweep resumes rather than
repeating completed work.

To compare two images directly:

```bash
python3 tool/compare.py reference.png candidate.png
```

---

## 7. Troubleshooting

**"No OCR backend"** — run `python3 tool/_ocr.py --check`. On macOS the usual
cause is missing command line tools (`xcode-select --install`). Conversion
still works; every label becomes a placeholder and the generated file says so
at the top.

**Labels look like `Item 1`, `Item 2`** — an icon-only navigation rail was
measured. The destination *count* is real; the names are not, because there
was no text to read and the icons were not identified.

**A line is missing its first letters** — the reference itself clips the text.
The line is kept as recognised and flagged with a comment. The missing
characters are deliberately not invented.

**`UNSUPPORTED region` comments** — a region was found but could not be
classified. Move your existing widget subtree there.

**The refinement loop is slow** — each candidate is a real Flutter render.
Identical candidates are cached, and `--no-responsive` skips the extra
viewport checks at the cost of some safety.

**Generated screen looks phone-sized on desktop** — the screen must be below
`MagicAdaptiveApp` for fluid typography to resolve. Generated screens wrap
themselves; hand-written ones need `builder: MagicAdaptive.builder()`.

---

## 8. Known limitations

Measured, not estimated:

- **Image and chart regions are not detected.** Icon chip *colour* is measured
  for metric tiles; general icon and image identification is not implemented.
- **Icon identity is never recognised.** Icons in generated code are guessed
  from each label's wording and are expected to be corrected.
- **Two of sixteen references yield no navigation** — icon-only tablet rails
  with too few icon bands to be confident.
- **Nesting depth is bounded** at four cut levels.
- **Windows and Linux are unverified**, as described above.
- **SSIM is reported but is a weak proxy** for layout quality. A screen can
  improve structurally while SSIM barely moves; that is why region IoU, text
  coverage and text placement are reported alongside it.
- **The reference is one viewport.** Fidelity is measured at that size;
  other sizes are checked for safety, not likeness.
