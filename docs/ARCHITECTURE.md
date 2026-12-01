# Architecture (`magic_adaptive_ui`)

Status: **Proposed architecture — awaiting approval before modifying `pubspec.yaml` (`publish_to: none`, dependency wording) or verifying with an external path-dependency app.**

## 1. Single-Package Model

`magic_adaptive_ui` is **one package, one install** (`publish_to: none`, installed via GitHub). Optional and experimental features live behind separate library entrypoints rather than separate pub packages.

### Dependencies
- `flutter` (SDK)
- `flutter_test` (SDK — used **only** by `package:magic_adaptive_ui/testing.dart`)
- `meta` (`^1.15.0` — `@immutable`, `@isTestGroup`)

*(Note: `pubspec.yaml` currently describes the package as "Zero-dependency"; this wording will be corrected to "No third-party runtime dependencies beyond Flutter SDK and `meta`" upon approval.)*

---

## 2. Folder Structure & Responsibilities

| Layer | Folder | Responsibility |
| :--- | :--- | :--- |
| **Core** | `lib/src/core/` | `BreakpointConfig`, `MagicAdaptiveConfig`, `MagicMetrics`, `MagicScaleEngine`, `MagicAdaptiveScope`, `MagicAdaptive`, `MagicAdaptiveApp`, `MagicAdaptiveRegistry` |
| **Sizing** | `lib/src/extensions/` | Context-bound (`context_extensions.dart`, `num_extensions.dart`), context-free (`mg_num_extensions.dart`), and widget helpers (`widget_extensions.dart`) |
| **Theme & Typography** | `lib/src/design/`, `lib/src/typography/` | `MagicDesignTokens`, `MagicPreset`, `MagicThemeFactory`, `MagicTone`, `FluidText`, `FluidTextTheme` |
| **Layouts** | `lib/src/layouts/` | `AdaptiveScaffold`, `AdaptiveContainer`, `SmartGrid`, `SmartFlex`, `AdaptiveMasterDetail`, `AdaptiveTwoPane`, `ResponsiveLayout`, `ResponsiveVisibility`, `MagicSplitView`, `MagicScaledBox`, `SmartMasonryGrid`, `SmartOverflowGuard`, `AdaptiveDialog` |
| **Components** | `lib/src/components/` | `Adaptive*`, `Magic*` reusable UI widgets and `MG*` short-name aliases (`mg_aliases.dart`) |
| **Debug & Templates Support** | `lib/src/debug/`, `example/lib/` | `MagicDebugOverlay` HUD; copy-and-edit template screens in `example/` |
| **Testing Helpers** | `lib/src/testing/` | Responsive test harness (`testAdaptiveWidgets`, viewport helpers) |
| **Experimental** | `lib/src/ai/`, `lib/src/genui/`, `lib/src/mcp/` | AI screen generation, JSON UI (`MagicUiView`), and MCP tooling — isolated from core |

---

## 3. Dependency Direction (Acyclic)

```text
core
  ├──► sizing (extensions)
  └──► theme & typography (design, typography)
         └──► layouts & components
                ├──► debug
                ├──► testing        (entrypoint: testing.dart)
                └──► experimental   (entrypoints: genui.dart, ai.dart, mcp.dart)
```

**Strict rules:**
- `core`, `sizing`, `theme`, `layouts`, and `components` **must never** import `ai/`, `genui/`, `mcp/`, or `testing/`.
- `experimental` (`ai`, `genui`, `mcp`) may depend on `core`, `theme`, `layouts`, and `components`, never the reverse.

---

## 4. Public Entrypoints & Breaking Imports

| Entrypoint | Purpose | Stability |
| :--- | :--- | :--- |
| `package:magic_adaptive_ui/magic_adaptive_ui.dart` | Full core, context-bound sizing, theme, layouts, components, debug | Stable |
| `package:magic_adaptive_ui/mg.dart` | `MG*` short aliases + context-free `num` sizing (`.w`, `.h`, `.f`, `.r`, `.p`..`.pe`, `.vw`, `.wp`) | Stable (breaking `.w`/`.h` fraction removal in `Unreleased`) |
| `package:magic_adaptive_ui/testing.dart` | Test helpers (`testAdaptiveWidgets`, etc.) | Stable (test-only import) |
| `package:magic_adaptive_ui/genui.dart` | JSON UI renderer (`MagicUiView`, `MagicUiDocument`) | Experimental |
| `package:magic_adaptive_ui/ai.dart` | AI generation & live-model helpers | Experimental |
| `package:magic_adaptive_ui/mcp.dart` | MCP server/client integration | Experimental |

---

## 5. `flutter_test` Dependency Options (Single Package)

Because `package:magic_adaptive_ui/testing.dart` exports helpers built on `flutter_test` (`WidgetTester`, `testWidgets`), `flutter_test: sdk: flutter` is currently listed under `dependencies:` in `pubspec.yaml`:

1. **Option A — Keep `flutter_test: sdk: flutter` in `dependencies:` (Recommended for one-package install):**
   - *Pros:* One install; consumers can `import 'package:magic_adaptive_ui/testing.dart';` in their `test/` files with zero extra setup; `magic_adaptive_ui.dart` and `mg.dart` do not import `testing.dart`, so production app builds do not bundle `flutter_test`.
   - *Cons:* `flutter_test` appears in `dependencies:` instead of `dev_dependencies:`, which would fail pub.dev scoring (not applicable here since `publish_to: none`) and means `flutter_test` is present in the resolved dependency graph.
2. **Option B — Move `flutter_test` to `dev_dependencies:` and drop `testing.dart` (or require consumers to copy a snippet):**
   - *Pros:* Cleaner `dependencies:` block.
   - *Cons:* Breaks `package:magic_adaptive_ui/testing.dart` for downstream apps.
3. **Option C — Split `magic_adaptive_ui_testing` into a second package:**
   - *Pros:* Isolates `flutter_test` completely.
   - *Cons:* Violates the **ONE package and one install** product requirement.

**Recommendation:** Keep **Option A**, add `publish_to: none`, and update `pubspec.yaml` description to remove the inaccurate "Zero-dependency" claim. Please confirm before I apply `pubspec.yaml` edits and test with a temporary external path-dependency app.
