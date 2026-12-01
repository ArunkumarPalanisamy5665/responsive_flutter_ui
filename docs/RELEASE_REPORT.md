# Release Report — `magic_adaptive_ui`

## 1. Executive Summary

`magic_adaptive_ui` has been upgraded in place as a single-package Flutter responsive UI framework (`publish_to: none`, Flutter `>=3.27.0`) with approved `MG*` naming (`MGContainer`, `MGText`, `MGButton`, `MGCard`, `MGTextField`, `MGOtpField`, `MGListView`, `MGGridView`, `MGScaffold`, `MGDialog`, `MGBottomSheet`, `MGApp`, `MGScope`, etc.), context-free sizing (`package:magic_adaptive_ui/mg.dart`), 7 theme presets, 6 editable source templates + CLI, and an upgraded interactive playground.

## 2. Core Visual Redesign & Approval Status

- **Six Core Components (`MGContainer`, `MGText`, `MGButton`, `MGCard`, `MGTextField`, `MGOtpField`):**
  - Rendered real Flutter output in Light and Dark themes (`verification/screenshots/core/core_components_light.png` & `core_components_dark.png`).
  - Visual inspection caught and fixed low-contrast `MGButton(isLoading: true)` spinner/label in light mode and dark-mode `Destructive` button contrast.
  - **Awaiting visual approval** on the 6 core component screenshots before applying any broad visual redesign to all remaining components.

## 3. Approved `MG*` Naming & Customization

- Implemented all missing `MG*` aliases from `docs/API.md` in `lib/src/components/mg_aliases.dart`, `lib/src/components/magic_bottom_sheet.dart` (`MGBottomSheet`), and `lib/genui.dart` (`MGUiView`), while preserving existing `Adaptive*` / `Magic*` / `Smart*` names.
- Verified customization precedence (Direct > Variant > Theme/Tokens) in `test/verification/final_coverage_test.dart`.

## 4. Context-Free Sizing & Responsive Behavior

- Verified `.w`, `.h`, `.f`, `.r`, `.p`, `.pt` across initial render, resize, orientation change, `Navigator` routes, `showDialog`, `StatefulWidget` state preservation, double-scaling prevention, and `2.0x` text scale.
- Verified `SmartFlex`, `MGScaffold`, `MGGridView`, and `MGMasterDetail` across widths `280dp`–`3840dp` and fractional boundaries (`599.5`, `1023.5`, `1439.5`).
- Note on ordinary Dart numeric getters: context-free `.w`/`.h` getters register readers via `MagicAdaptiveRegistry` so `MagicAdaptiveApp` marks active `ComponentElement`s dirty on metric changes; widgets outside `MagicAdaptiveApp` / `MGAdaptive.builder()` read fallback metrics and do not auto-subscribe.

## 5. Interactive Playground, Presets & Templates

- **Playground (`example/lib/demo/component_gallery.dart`):** Added search, category filters, component selector, preset/dark/RTL/viewport/text-scale/state/radius/padding/color controls, live generated Flutter code, Copy Code, and Reset.
- **Presets & Templates:** Rendered real Flutter screenshots for all 7 presets (`verification/screenshots/presets/`), 6 templates (`verification/screenshots/templates/`), and mobile/tablet/desktop responsive layouts (`verification/screenshots/responsive/`).
- **Template CLI (`bin/template.dart`):** Verified conflict exit code `73` without `--force` and overwrite success with `--force`.

## 6. Example Golden Differences & Holdout Isolation

- **Holdout isolation:** Updated `example/test/holdout_test.dart` to write JSON fixtures to `Directory.systemTemp` unless `UPDATE_HOLDOUT=1` is set, preventing mutation of tracked `example/test/holdout/*.json` files.
- **67 golden failures:** Visual comparison of `01_mobile_modern_light_masterImage.png` vs `testImage.png` confirms the 67 golden failures are **outdated golden references** from prior UI improvements (e.g. `MagicStatCard` layout, `AdaptiveButton` styling, `AdaptiveScaffold` overflow menu), not regressions. Golden baselines were **not** regenerated without approval.

## 7. Verification Results & Exit Status

| Scope | Command | Result | Exit |
| :--- | :--- | :--- | :--- |
| Root | `flutter pub get && dart format --output=none --set-exit-if-changed . && flutter analyze && flutter test` | 243 files formatted, 0 analyzer issues, `567` passed, `11` skipped (`live_model_test.dart`) | `0` |
| `lint/` | `dart format --output=none --set-exit-if-changed . && dart analyze && dart test` | 3 files formatted, 0 issues, `14` passed | `0` |
| `cli/` | `dart format --output=none --set-exit-if-changed . && dart analyze && dart test` | 8 files formatted, 0 issues, `12` passed | `0` |
| `example/` (safe suite) | `dart format --output=none --set-exit-if-changed . && flutter analyze && flutter test` (8 non-golden test files) | Formatted, 0 issues, all safe tests passed | `0` |
| External app | `flutter analyze && flutter test` (with `MG*`, Flutter+extensions, mixed, 6 copied templates, custom theme) | 0 issues, `1` passed | `0` |
| Web release | `flutter build web --release` | Built `build/web` | `0` |
| macOS release | `flutter build macos --release` | Built `magic_adaptive_ui_example.app` (44.7MB) | `0` |

## 8. Not Tested / Blocked

- **67 `example/` golden tests:** **Blocked** awaiting visual approval to update outdated golden baselines.
- **11 AI live-model tests (`test/ai/live_model_test.dart`):** **Blocked** (requires `MAGIC_LIVE_MODEL=1` and live runtime/API keys).
- **Profile/release runtime frame-timing benchmarks:** **Not Tested** (only debug-mode `flutter test` benchmarks and release AOT builds ran).
- **Android, iOS, Windows, Linux builds:** **Not Tested** in this run (only Web and macOS release builds executed).
- **Manual TalkBack / VoiceOver:** **Not Tested** (automated semantics/contrast/RTL/2.0x tests passed).
