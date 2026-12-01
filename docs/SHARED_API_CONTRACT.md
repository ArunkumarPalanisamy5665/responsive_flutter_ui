# Shared API Contract (Agent 1 ↔ Agent 2)

Status: **Active baseline contract** (derived from `AGENTS.md`, `lib/`, and [docs/API.md](API.md)).  
Note: `MASTER_PLAN.md` was not present in the repository when this contract was authored.

---

## 1. Public `MG` Naming Convention
- Always write **`MG`**, never `Mg`.
- Short public aliases live in `lib/src/components/mg_aliases.dart` and are exported from both `package:magic_adaptive_ui/magic_adaptive_ui.dart` and `package:magic_adaptive_ui/mg.dart`.
- Core/layout `MG*` aliases: `MGAdaptive`, `MGConfig`, `MGScaffold`, `MGContainer`, `MGLayout`, `MGVisibility`, `MGOverflowGuard`, `MGGap`, `MGMasterDetail`, `MGTwoPane`, `MGGrid`, `MGMasonryGrid`, `MGFlex`, `MGSplitView`, `MGScaledBox`, `MGDebugOverlay`.
- Proposed additions/renames (`MGListView`, `MGGridView`, `@Deprecated` aliases) are inventoried in [docs/API.md](API.md) and **require user approval** before renaming.

---

## 2. Numeric Extension Semantics
Official developer-facing syntax (`import 'package:magic_adaptive_ui/mg.dart';`):
- `120.w`, `60.h`: **Always** scale logical pixels from `MagicScaleEngine` (`1.w` is 1 scaled pixel, never full width).
- `0.30.vw`, `0.20.vh`: Viewport fraction (`0.0`–`1.0`).
- `30.wp`, `20.hp`: Viewport percentage (`0`–`100`).
- `24.f` (alias `24.sp`): Scaled font size (accessibility `TextScaler` is applied by Flutter).
- `12.r`: Scaled corner radius (`dp`).
- `16.dp`: Width-biased density-independent spacing.
- `16.p`, `24.pt`, `24.pb`, `16.pl`, `16.pr`, `16.px`, `16.py`, `16.ps`, `16.pe`: Scaled `EdgeInsets` / `EdgeInsetsGeometry` padding & margin; combinable with `+` (e.g. `24.pt + 16.px`).
- `16.gap`, `12.hGap`, `24.vGap`: `MagicGap` spacer widgets.

**Context-bound equivalents** (`import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';`):
- `120.w(context)`, `60.h(context)`, `24.f(context)`, `12.r(context)`, `16.p(context)`, `24.pt(context)`, etc.
- Both import styles **must** produce identical scaled values for the same viewport.

**Documented limitations for context-free getters:**
- Read inside `build()` (never cache in `initState()` or `static final` fields).
- Do not wrap context-free readers in `const` parent constructors expecting parent-driven rebuilds.
- Inside `ListView.builder`, read getters inside the item widget's `build()` (or a `Builder`), not directly in `itemBuilder`.
- Context-free getters read `MagicAdaptiveRegistry.currentMetrics` (single active view); multi-window desktop apps with independent window sizes must use `context.w(...)` / `12.w(context)`.
- Ordinary `num` getters do **not** independently subscribe to `InheritedModel`; live resize/rotation updates are driven by `MagicAdaptiveApp` marking `ComponentElement`s dirty when `MagicAdaptiveRegistry.hasContextFreeReaders` is `true`.

---

## 3. Scaling Policies
- Implemented in `MagicScaleEngine` (`lib/src/core/scale_engine.dart`) and configured via `MagicAdaptiveConfig`.
- Supported policies: `MagicScalePolicy` (`none`, `proportional`, `clamped`, `fluid`) and `MagicTypographyPolicy` (`system`, `fluid`).
- Whole-app zoom scaling (`Transform.scale` / `MediaQuery.textScaler` multiplication of the whole tree) is **prohibited**.

---

## 4. Raw vs. Already-Scaled Dimension Handling
- **No double scaling:** `MGContainer` (`AdaptiveContainer`), `MGCard` (`AdaptiveCard`), `MGButton`, `MGText`, and all `MG*` components **must not** re-scale caller-provided `padding`, `margin`, `width`, `height`, or `fontSize`.
- Default internal tokens/spacings are defined in design-size logical pixels and scaled at most once.

---

## 5. Responsive Metrics
- `MagicMetrics` (`lib/src/core/metrics.dart`) exposes `width`, `height`, `size`, `orientation`, `breakpoint`, `textScaler`, `devicePixelRatio`, `viewPadding`, `viewInsets`.
- `MagicAdaptiveScope` (`InheritedModel<MagicAspect>`) scopes rebuilds to `size`, `breakpoint`, `orientation`, `textScale`, and `posture` for `context.*` readers.

---

## 6. Breakpoint Behavior
- `BreakpointConfig` (`lib/src/core/breakpoints.dart`) uses **exclusive upper bounds**:
  - `compact`: `width < compactMax` (default `600.0`)
  - `medium`: `compactMax <= width < mediumMax` (default `1024.0`)
  - `expanded`: `mediumMax <= width < expandedMax` (default `1440.0`)
  - `large`: `width >= expandedMax`
- `BreakpointClassX`: `isMobile == isCompact`, `isTablet == isMedium`, `isDesktop == isExpanded || isLarge`.

---

## 7. Layout Configuration
- One-line setup: `MaterialApp(builder: MagicAdaptive.builder(), ...)` (or `MagicAdaptiveApp(child: ...)`).
- Structural layouts: `AdaptiveScaffold`, `AdaptiveContainer`, `SmartGrid`, `SliverSmartGrid`, `SmartMasonryGrid`, `SmartFlex`, `AdaptiveMasterDetail`, `AdaptiveTwoPane`, `ResponsiveLayout`, `ResponsiveVisibility`, `MagicSplitView`, `MagicScaledBox`, `SmartOverflowGuard`.
- All layouts must support `320dp`–`1920dp` width, `textScale: 2.0`, light/dark themes, and LTR/RTL.

---

## 8. Theme & Design Token Interfaces
- Owned by Agent 2 (`lib/src/design/`, `lib/src/typography/`): `MagicDesignTokens`, `MagicPreset` (7 presets), `MagicTone`, `MagicThemeFactory`, `FluidTextTheme`.
- Components must read colors, radii, borders, elevation, motion durations/curves, and typography from `Theme.of(context)` / `context.magicTokens`, with per-widget parameter overrides.

---

## 9. Component Integration Requirements (Agent 2)
- Work with a simple default call and plain `ThemeData` (even without a `MagicThemeFactory` preset).
- Support `320dp`–`1920dp` width, `textScale: 2.0`, light/dark, LTR/RTL (`EdgeInsetsDirectional`, `PositionedDirectional`, `AlignmentDirectional`), reduced motion (`MediaQuery.disableAnimationsOf(context)`), semantics, keyboard focus ring, and `>= 48x48dp` touch targets on touch devices.
- Overridable user-visible strings for localization.

---

## 10. State Preservation Requirements
- Interactive/layout widgets must keep a stable widget tree structure across breakpoint/orientation resizes (e.g. `AdaptiveCard` keeps `MouseRegion` in tree; `AdaptiveScaffold` keeps `body` keyed/stable).
- Stateful inputs support external `controller` / `focusNode` or controlled callbacks, and handle `didUpdateWidget` without losing `State` or leaking controllers/listeners.

---

## 11. Public Import Structure
- **One package, one install** (`publish_to: none`, GitHub distribution).
- Stable entrypoints:
  - `package:magic_adaptive_ui/magic_adaptive_ui.dart`
  - `package:magic_adaptive_ui/mg.dart`
  - `package:magic_adaptive_ui/testing.dart` (test-only helpers)
- Experimental entrypoints (must never be imported by `core/`):
  - `package:magic_adaptive_ui/genui.dart`
  - `package:magic_adaptive_ui/ai.dart`
  - `package:magic_adaptive_ui/mcp.dart`
