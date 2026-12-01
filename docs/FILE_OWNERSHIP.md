# File Ownership (Agent 1 ↔ Agent 2)

Mapped to the actual repository layout of `magic_adaptive_ui`.

## Agent 1 — Core Engine, Architecture & Performance

| Domain | Actual Paths in Repository | Notes |
| :--- | :--- | :--- |
| **Core engine** | `lib/src/core/` | `breakpoints.dart`, `config.dart`, `inherited_magic.dart`, `magic_adaptive.dart`, `magic_adaptive_app.dart`, `magic_adaptive_registry.dart`, `metrics.dart`, `scale_engine.dart` |
| **Sizing** | `lib/src/extensions/` | `context_extensions.dart`, `num_extensions.dart`, `mg_num_extensions.dart`, `widget_extensions.dart` |
| **Layouts** | `lib/src/layouts/` | `adaptive_container.dart`, `adaptive_dialog.dart`, `adaptive_foldable.dart`, `adaptive_master_detail.dart`, `adaptive_scaffold.dart`, `magic_scaled_box.dart`, `magic_split_view.dart`, `responsive_layout.dart`, `responsive_visibility.dart`, `smart_flex.dart`, `smart_grid.dart`, `smart_masonry_grid.dart`, `smart_overflow_guard.dart` |
| **Diagnostics** | `lib/src/debug/` | `debug_overlay.dart` |
| **Experimental** | `lib/src/ai/`, `lib/src/genui/`, `lib/src/mcp/` | Isolated behind `lib/ai.dart`, `lib/genui.dart`, `lib/mcp.dart` |
| **Core testing utilities** | `lib/src/testing/`, `lib/testing.dart` | `testAdaptiveWidgets` and viewport harness |
| **Public entrypoints & package config** | `lib/*.dart`, `pubspec.yaml`, `analysis_options.yaml`, `dart_test.yaml` | Shared public exports coordinated with Agent 2 |
| **Core tests** | `test/core/`, `test/extensions/`, `test/layouts/`, `test/performance/`, `test/accessibility/`, `test/ai/`, `test/genui/`, `test/mcp/` | Regression, rebuild-scoping, and sizing tests |
| **CLI & Lint tools** | `cli/`, `lint/`, `tool/` | Migration CLI and static lint scanner |
| **Benchmarks** | `benchmark/` | Performance benchmarks |
| **Shared docs** | `docs/BASELINE.md`, `docs/SHARED_API_CONTRACT.md`, `docs/CORE_PROGRESS.md`, `docs/FILE_OWNERSHIP.md`, `docs/ARCHITECTURE.md`, `MIGRATION.md` | — |

---

## Agent 2 — UI Components, Design System, Templates & Playground

| Domain | Actual Paths in Repository | Notes |
| :--- | :--- | :--- |
| **Components** | `lib/src/components/` | All `Adaptive*`, `Magic*`, and `MG*` alias UI widgets (`mg_aliases.dart` coordinated with Agent 1) |
| **Theme & Design Tokens** | `lib/src/design/`, `lib/src/typography/` | `design_tokens.dart`, `design_presets.dart`, `tone.dart`, `fluid_typography.dart`, `fluid_text_theme.dart`, `typography_tokens.dart` |
| **Component & Design tests** | `test/components/`, `test/design/` | Unit, widget, contrast, and state tests |
| **Templates & Playground** | `example/`, `templates/` (when created) | Copy-and-edit template screens and component gallery |
| **A11y & API docs** | `docs/ACCESSIBILITY.md`, `docs/API.md` | Coordinated with Agent 1 for layout/nav widgets |

---

## Shared / Coordinated Boundaries
- `lib/src/layouts/adaptive_scaffold.dart`, `smart_grid.dart`, and future `MGListView`/`MGGridView`: Agent 1 owns responsive layout/scrolling/sliver policies; Agent 2 owns visual styling and tokens.
- `lib/magic_adaptive_ui.dart` and `lib/mg.dart`: Agent 1 maintains export structure; new component exports are coordinated with Agent 2.
