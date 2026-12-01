# Agent 1 Core Progress

Last updated: 2026-12-01

> **Blocking Notice:** `MASTER_PLAN.md` is not present in the repository root, so phase-by-phase mapping to `MASTER_PLAN.md` phases (`1, 2, 3, 4, 5, 10, 13, 15, 16, 17, 18, 19, 20`) cannot be verified until `MASTER_PLAN.md` is provided.

## Completed in Agent 1 Domain

| Area | Status | Evidence / Files |
| :--- | :--- | :--- |
| Baseline audit | Done | [docs/BASELINE.md](BASELINE.md) (`root`, `example/`, `lint/`, `cli/` audited) |
| Shared contract docs | Done | [docs/SHARED_API_CONTRACT.md](SHARED_API_CONTRACT.md), [docs/FILE_OWNERSHIP.md](FILE_OWNERSHIP.md), [docs/ARCHITECTURE.md](ARCHITECTURE.md) |
| Breakpoint exclusive bounds | Done | `BreakpointConfig` (`600.0`, `1024.0`, `1440.0`, `<`) + `AdaptiveMasterDetail` alignment + [breakpoints_test.dart](../test/core/breakpoints_test.dart) |
| Context-free sizing (`mg.dart`) | Done | `.w`/`.h` always scale pixels; `.vw`/`.vh`, `.wp`/`.hp`, `.f`, `.r`, `.p`..`.pe` with `+`; live resize/rotation without losing `State`; [mg_sizing_test.dart](../test/extensions/mg_sizing_test.dart), [mg_sizing_perf_test.dart](../test/extensions/mg_sizing_perf_test.dart) |
| `AdaptiveScaffold` rail overflow | Done | Scrollable `NavigationRail` at `800x360` with `LayoutBuilder` & `AdaptiveButton(expand: true)` + [adaptive_scaffold_test.dart](../test/layouts/adaptive_scaffold_test.dart) |
| `AdaptiveCard` state stability | Done | Always-present `MouseRegion` + directional `PositionedDirectional` accent bar + [adaptive_card_state_test.dart](../test/components/adaptive_card_state_test.dart), [directional_and_a11y_test.dart](../test/accessibility/directional_and_a11y_test.dart) |
| `AdaptiveButton(expand: true)` | Done | `_ExpandIfBounded` `RenderProxyBox` supporting `Row`, `AlertDialog`, `IntrinsicWidth`/`IntrinsicHeight`, and bounded parents + [adaptive_button_expand_test.dart](../test/components/adaptive_button_expand_test.dart) |
| Latest root checks | Passing | `dart format`: 228 files (0 changed); `flutter analyze`: 0 issues; `flutter test`: `+550 ~11` (11 live-model skips) |

## Pending / Blocked

| Item | Blocker / Next Action |
| :--- | :--- |
| `MASTER_PLAN.md` phase verification | `MASTER_PLAN.md` missing from repo — need file or phase definitions |
| `pubspec.yaml` (`publish_to: none`, dependency wording) & external path-dep app test | Awaiting approval on [docs/ARCHITECTURE.md](ARCHITECTURE.md) |
| Public `MG*` renames / `MGListView` / `MGGridView` | Awaiting approval on [docs/API.md](API.md) |
| CI configuration (`.github/workflows/`) | Not present yet; queued once `MASTER_PLAN.md` / scope is confirmed |
| Phase 20 final integration (`docs/RELEASE_REPORT.md`) | Waiting on Agent 2 completion and approval of pending changes |
