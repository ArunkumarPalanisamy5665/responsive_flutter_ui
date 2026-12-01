# Contributing to `magic_adaptive_ui`

Thank you for contributing! Please follow the project rules in [AGENTS.md](AGENTS.md).

## Prerequisites

- Flutter `>=3.27.0`
- Dart SDK matching the Flutter toolchain

## Local Verification

Run these checks at the repository root before opening a pull request:

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

For subpackages (`lint/` and `cli/`):

```bash
(cd lint && dart format --output=none --set-exit-if-changed . && dart analyze && dart test)
(cd cli && dart format --output=none --set-exit-if-changed . && dart analyze && dart test)
```

For `example/`:

```bash
(cd example && dart format --output=none --set-exit-if-changed . && flutter analyze)
```

> **Note:** Do not run `flutter test` in `example/` or update goldens unless explicitly updating golden baselines (see `docs/BASELINE.md`).

## Code & Accessibility Standards

- Every public API change requires a Dartdoc comment (`///`).
- Breaking changes must be recorded in `MIGRATION.md` (with before/after examples) and `CHANGELOG.md`.
- User-visible text must be overridable for localization.
- Interactive widgets must support screen readers, keyboard navigation, visible focus, `>=48x48dp` touch targets on touch devices, `320dp–1920dp` widths, `2.0x` text scale, light/dark themes, and LTR/RTL.
- Do not add new dependencies without prior approval.
