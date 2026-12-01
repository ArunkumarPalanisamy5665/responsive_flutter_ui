# Baseline Audit

Audit date: 2026-12-01  
Repository: `magic_adaptive_ui`

> **Notes & Corrections:**
> - `AGENTS.md` was missing at the repository root during the first audit run (created before the cleanup run).
> - **Correction to initial audit claim:** Test files **were** modified — running `example/test/holdout_test.dart` during the initial audit overwrote 5 tracked ground-truth JSON files in `example/test/holdout/*.json` and created untracked failure artifacts in `example/test/failures/` and `example/test/gen_check/failures/`. Additionally, the subsequent cleanup step formatted the 15 unformatted Dart files (including `example/test/component_gifs_test.dart`).
> - **Flutter `3.27.0` was NOT tested:** All checks ran on Flutter `3.47.5` / Dart `3.13.4` on macOS.

---

## 1. Flutter & Dart Version

Command: `flutter --version` (exit code `0`)

```text
Flutter 3.47.5 • channel stable • https://github.com/flutter/flutter.git
Framework • revision 6a19cca564 (3 months ago) • 2026-09-17 14:13:22 -0400
Engine • hash ab598368592da0064197e2bc15c7f5b0a2c6bb1f (revision af7e796e16) (2 months ago) • 2026-09-16 18:35:09.000Z
Tools • Dart 3.13.4 • DevTools 2.60.0
```

---

## 2. Check Results Summary

| Package | `pub get` | Format Check | Analyze | Tests |
| :--- | :--- | :--- | :--- | :--- |
| Root (`.`) | Pass (exit `0`) | **Fail** (exit `1`, 15/217 files) | Pass (exit `0`, 0 issues) | Pass (exit `0`, +511, ~11 skipped) |
| `example/` | Pass (exit `0`) | **Fail** (exit `1`, 6/68 files) | Pass (exit `0`, 0 issues) | **Fail** (exit `1`, +79, ~1 skipped, -67 failed) |
| `lint/` | Pass (exit `0`) | Pass (exit `0`, 0/3 files) | Pass (exit `0`, 0 issues) | Pass (exit `0`, +14 passed) |
| `cli/` | Pass (exit `0`) | Pass (exit `0`, 0/8 files) | Pass (exit `0`, 0 issues) | Pass (exit `0`, +12 passed) |

---

## 3. Exact Command Outputs & Failures

### 3.1 Root (`.`)

#### `flutter pub get`
- **Exit code:** `0`
- **Result:** Resolved dependencies in `.` and `./example` (`6 packages have newer versions incompatible with dependency constraints`).

#### `dart format --output=none --set-exit-if-changed .`
- **Exit code:** `1` (FAIL)
- **Output:**
```text
Changed example/lib/demo/ev_charger_demo.dart
Changed example/lib/demo/meter_desktop.dart
Changed example/lib/demo/meter_mobile.dart
Changed example/lib/demo/meter_tablet.dart
Changed example/lib/demo/taxi_booking_demo.dart
Changed example/test/component_gifs_test.dart
Changed lib/src/components/adaptive_button.dart
Changed lib/src/components/magic_chip.dart
Changed lib/src/components/magic_device_tile.dart
Changed lib/src/components/magic_donut_chart.dart
Changed lib/src/components/magic_energy_meter.dart
Changed lib/src/components/magic_icon_button.dart
Changed lib/src/components/magic_trend_chart.dart
Changed lib/src/design/design_presets.dart
Changed lib/src/layouts/adaptive_scaffold.dart
Formatted 217 files (15 changed) in 0.27 seconds.
```
- **Likely cause:** Recent edits across `lib/src/` and `example/` were not formatted with `dart format` before committing/saving.

#### `flutter analyze`
- **Exit code:** `0`
- **Output:** `Analyzing magic_adaptive_ui... No issues found! (ran in 2.3s)`

#### `flutter test`
- **Exit code:** `0`
- **Output:** `00:12 +511 ~11: All tests passed!`
- **Skipped tests (11):** All 11 skipped tests are in `test/ai/live_model_test.dart` with reason:
  `Skip: set MAGIC_LIVE_MODEL=1 with a runtime available`.
- **Notable warning during passing run:**
  `test/accessibility/accessibility_and_edge_cases_test.dart` logs:
  `magic_adaptive_ui: MagicTypographyPolicy.fluid was requested but no ancestor Theme was found, so fluid typography is inactive.`

---

### 3.2 `example/`

#### `flutter pub get`
- **Exit code:** `0`

#### `dart format --output=none --set-exit-if-changed .`
- **Exit code:** `1` (FAIL)
- **Output:**
```text
Changed lib/demo/ev_charger_demo.dart
Changed lib/demo/meter_desktop.dart
Changed lib/demo/meter_mobile.dart
Changed lib/demo/meter_tablet.dart
Changed lib/demo/taxi_booking_demo.dart
Changed test/component_gifs_test.dart
Formatted 68 files (6 changed) in 0.30 seconds.
```
- **Likely cause:** Same unformatted `example/` files reported by the root format check.

#### `flutter analyze`
- **Exit code:** `0`
- **Output:** `Analyzing example... No issues found! (ran in 1.5s)`

#### `flutter test`
- **Exit code:** `1` (FAIL)
- **Summary:** `00:20 +79 ~1 -67: Some tests failed.`
- **Failure breakdown by test file (67 failing test cases, 77 golden pixel diff assertions):**
  1. `test/design_overhaul_screenshots_test.dart` — 4 failures (`capture gallery light desktop & mobile`, `capture gallery dark desktop`, `capture gallery light mobile`, `capture templates`)
  2. `test/ecommerce_render_test.dart` — 3 failures (`render EcommerceStoreScreen mobile`, `tablet`, `desktop`)
  3. `test/enhanced_orders_render_test.dart` — 1 failure (`render EnhancedOrdersScreen mobile`)
  4. `test/food_delivery_render_test.dart` — 5 failures (`render FoodHomeScreen`, `tablet`, `desktop`, `FoodDetailScreen`, `FoodCartScreen`)
  5. `test/gen_check/capture_fintech_full_test.dart` — 2 failures (`capture full fintech app flow`, `capture fintech tablet and desktop`)
  6. `test/gen_check/capture_fintech_test.dart` — 2 failures (`capture fintech mobile`, `capture fintech desktop`)
  7. `test/gen_check/capture_food_test.dart` — 2 failures (`capture food detail mobile`, `capture food detail desktop`)
  8. `test/gen_check/gen_borderless_test.dart` — 1 failure (`screen generated from a borderless reference renders`)
  9. `test/gen_check/gen_capture_test.dart` — 1 failure (`capture generated screen`)
  10. `test/gen_check/gen_desktop_test.dart` — 1 failure (`same generated screen at a desktop viewport`)
  11. `test/gen_check/gen_flat_ab_test.dart` — 1 failure (`flat baseline for the same desktop reference`)
  12. `test/gen_check/gen_nested_test.dart` — 2 failures (`nested desktop screen renders at its reference viewport`, `the same nested screen collapses on a phone`)
  13. `test/holdout_test.dart` — 5 failures (`h1_mobile_contact_list`, `h2_desktop_kanban`, `h3_tablet_settings_form`, `h4_mobile_feed_dark`, `h5_desktop_report_rows`)
  14. `test/readme_gifs_test.dart` — 10 failures (`render gallery responsive frames`, `tablet frame`, `desktop light frame`, `desktop dark frame`, `saas responsive frames`, etc.)
  15. `test/screenshots_test.dart` — 16 failures (`screenshot 01_mobile_modern_light` through `16_*`)
  16. `test/upgrade_render_test.dart` — 1 failure (`render BasicOrdersScreen`)
  17. `test/walkthrough_test.dart` — 10 failures (`01 title` through `10 limits`)
- **Likely cause:** All 67 failures are `Golden "...": Pixel test failed` (`matchesGoldenFile`) mismatches (0 missing assets, 0 layout overflows). The stored reference PNGs are stale relative to current Flutter 3.47.5 / macOS rendering or recent component/preset/demo UI changes. Additionally, `test/holdout_test.dart` emits a tag warning (`holdout` tag not declared in `dart_test.yaml`) and writes to `example/test/holdout/*.json` during test execution.

---

### 3.3 `lint/`

- `dart pub get`: Pass (exit `0`)
- `dart format --output=none --set-exit-if-changed .`: Pass (exit `0`, `Formatted 3 files (0 changed) in 0.03 seconds.`)
- `dart analyze`: Pass (exit `0`, `Analyzing lint... No issues found!`)
- `dart test`: Pass (exit `0`, `00:00 +14: All tests passed!`)

---

### 3.4 `cli/`

- `dart pub get`: Pass (exit `0`)
- `dart format --output=none --set-exit-if-changed .`: Pass (exit `0`, `Formatted 8 files (0 changed) in 0.02 seconds.`)
- `dart analyze`: Pass (exit `0`, `Analyzing cli... No issues found!`)
- `dart test`: Pass (exit `0`, `00:00 +12: All tests passed!`)

---

## 4. Public Widgets With No Direct Tests

Out of **72** public `Widget` subclasses in `lib/`, **10** have no direct references or tests in `test/` or `example/test/` (including via their `MG*` aliases in `lib/src/components/mg_aliases.dart`):

| Widget Class | Base Class | Source File | Notes |
| :--- | :--- | :--- | :--- |
| `MagicDebugOverlay` | `StatefulWidget` | `lib/src/debug/debug_overlay.dart` | Also aliased as `MGDebugOverlay` |
| `MagicDeviceTile` | `StatelessWidget` | `lib/src/components/magic_device_tile.dart` | Unformatted in `dart format` |
| `MagicDonutChart` | `StatefulWidget` | `lib/src/components/magic_donut_chart.dart` | Unformatted in `dart format` |
| `MagicEnergyFlow` | `StatefulWidget` | `lib/src/components/magic_energy_flow.dart` | — |
| `MagicEnergyMeter` | `StatefulWidget` | `lib/src/components/magic_energy_meter.dart` | Unformatted in `dart format` |
| `MagicEntrance` | `StatefulWidget` | `lib/src/components/magic_animations.dart` | Also aliased as `MGEntrance` |
| `MagicPageHeader` | `StatelessWidget` | `lib/src/components/magic_page_header.dart` | Also aliased as `MGPageHeader` |
| `MagicResponsiveHero` | `StatelessWidget` | `lib/src/components/magic_responsive_hero.dart` | Also aliased as `MGHero` |
| `MagicTrendChart` | `StatefulWidget` | `lib/src/components/magic_trend_chart.dart` | Unformatted in `dart format` |
| `MagicAdaptiveScope` | `InheritedModel` | `lib/src/core/inherited_magic.dart` | Exported by `lib/magic_adaptive_ui.dart`; exercised indirectly via `MagicAdaptiveApp` |

---

## 5. Cleanup & Golden Failure Investigation

### 5.1 Git Status Before Cleanup
- **Modified (tracked):**
  - `example/test/holdout/h1_mobile_contact_list.json`
  - `example/test/holdout/h2_desktop_kanban.json`
  - `example/test/holdout/h3_tablet_settings_form.json`
  - `example/test/holdout/h4_mobile_feed_dark.json`
  - `example/test/holdout/h5_desktop_report_rows.json`
- **Untracked:**
  - `AGENTS.md` (created prior to cleanup)
  - `docs/` (`docs/BASELINE.md`)
  - `example/test/failures/` (236 PNGs)
  - `example/test/gen_check/failures/` (72 PNGs)

### 5.2 Holdout JSON Diffs (`example/test/holdout/*.json`)
Confirmed caused by running `example/test/holdout_test.dart` (lines 79–87 unconditionally overwrite `test/holdout/<name>.json` with render-tree `RenderBox` bounding boxes on every run):
- `h1_mobile_contact_list.json`: `y` shifted `-1px` on all 5 cards (`w: 358, h: 101` unchanged).
- `h2_desktop_kanban.json`: card `h` shrank `66 -> 58` (`-8px`), `w` shifted `1–4px`, `y` shifted accordingly.
- `h3_tablet_settings_form.json`: card `h` changed (`181 -> 192`, `155 -> 160`, `118 -> 117`), `y` shifted accordingly.
- `h4_mobile_feed_dark.json`: card `h` shrank `85 -> 82` (`-3px`), `y` shifted (`56 -> 55`, `155 -> 151`, `254 -> 247`).
- `h5_desktop_report_rows.json`: top 6 `MagicStatCard`s shrank `h: 112 -> 78` (`-34px`), bottom `MagicPanel` moved `y: 211 -> 176` (`-35px`) and `h: 158 -> 160`.

### 5.3 Formatting Cleanup & Re-verification
Formatted the 15 failing Dart files with `dart format` (no manual code edits), then re-ran:
- **Root `dart format --output=none --set-exit-if-changed .`**: Pass (exit `0`, `Formatted 217 files (0 changed) in 0.26 seconds.`)
- **Root `flutter analyze`**: Pass (exit `0`, `No issues found! (ran in 2.8s)`)
- **Root `flutter test`**: Pass (exit `0`, `00:11 +511 ~11: All tests passed!`, same 11 skips in `test/ai/live_model_test.dart`)
- **`example/` `dart format --output=none --set-exit-if-changed .`**: Pass (exit `0`, `Formatted 68 files (0 changed) in 0.08 seconds.`)
- **`example/` `flutter analyze`**: Pass (exit `0`, `No issues found! (ran in 2.5s)`)
- **`example/` `flutter test`**: Not re-run (to avoid regenerating/mutating `example/test/holdout/*.json` and failure PNGs).

### 5.4 Golden Failure Image Investigation (Grouped Causes)

1. **Real UI, Component & Theme Changes (Proven — primary cause of 14%–100% diffs)**
   - **Evidence from `02_mobile_modern_dark_{master,test}Image.png` (100.00% diff), `h5_desktop_report_rows_{master,test}Image.png` (79.12% diff), and `fintech_step1_home_{master,test}Image.png` (69.15% diff):**
     - `MagicStatCard` was redesigned: `masterImage` placed `[icon badge (top-left), trend (top-right)]`, large value, and label below; `testImage` places `[label (top-left), icon badge (top-right)]`, value, and a pill-shaped trend badge at bottom-right, with smaller corner radius (~12dp vs ~24dp) and shorter card height (`112px -> 78px` confirmed in `h5_desktop_report_rows.json`).
     - `MagicPreset.modern` and `modernFintech` colors/surfaces changed: dark background shifted from neutral dark grey to deep blue-slate; primary CTA button changed from lavender-periwinkle to saturated blue; light background in `h5_desktop_report_rows` shifted from lavender-tinted off-white to pure white.
     - Bottom navigation bar changed from Material 3 pill-shaped active indicator (with 5th tab `Design`) to a flat top-bordered bar without a pill indicator (and 5th tab `More` in `02_mobile_modern_dark`).
   - **Scope:** Accounts for `screenshots/*`, `holdout/*`, `gen_check/*`, `ecommerce_render_test`, `enhanced_orders_render_test`, `food_delivery_render_test`, `upgrade_render_test`, `design_overhaul_screenshots_test`, and `readme_gifs_test`.

2. **Font Metrics / Text-Positioning Shift (Partially proven — `walkthrough/*`, 1.48%–7.55% diffs)**
   - **Evidence from `01_title_isolatedDiff.png` (2.51% diff):** The diff image of a text-only slide shows crisp glyph outlines and slight horizontal/vertical character offsets between `masterImage` and `testImage` across the title and subtitle lines.
   - **Unproven:** Whether the 1.48%–7.55% text-metric shift in `walkthrough/*` is caused by Flutter `3.47.5` / macOS Skia/Impeller font rendering differences vs. the original environment where the goldens were generated, or by a minor typography/theme change.

3. **Flutter Version / OS Differences (Unproven)**
   - The original Flutter version and OS used to generate the committed goldens are not recorded in the repository, and Flutter `3.27.0` was not tested here, so any pure Flutter-version or OS-level rendering delta cannot be isolated from the real UI/theme changes above.
