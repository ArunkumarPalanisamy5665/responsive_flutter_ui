# Changelog

## Unreleased

Not published. These changes are in the working tree for review.

- Redesigned `MagicOtpField` around a single `TextField` with responsive visual
  digit boxes, fixing multi-digit paste truncation, narrow-width overflows,
  backspace on empty boxes, and dynamic `length` updates. Added optional
  `controller` and `focusNode` parameters, `AutofillHints.oneTimeCode`,
  LTR digit ordering in RTL contexts, and `onCompleted` deduplication.
- Preserved child `State` in `AdaptiveCard` (without `onTap`) across desktop
  breakpoint resizes by keeping `MouseRegion` in the widget tree.
- Updated `BreakpointConfig` to use exclusive upper bounds (`600.0`, `1024.0`,
  `1440.0` with `<`) and aligned `AdaptiveMasterDetail` to `compactMax`.
- Made `AdaptiveScaffold`'s `NavigationRail` scrollable when vertical height is
  constrained (such as `800x360` with 8+ destinations).
- Fixed `AdaptiveButton(expand: true)` throwing unbounded-width errors inside
  `Row` by checking `constraints.hasBoundedWidth`.
- Added `didUpdateWidget` handling in `MagicCarousel` for `items` shrinking
  and runtime `viewportFraction` changes.
- Fixed long column label overflow at `320dp` in `MagicDataTable` and added
  optional `lazyMobile` mode (`ListView.separated`) for large datasets.
- Updated `mg.dart` sizing extensions so `.w`/`.h` always scale pixels (use
  `.vw`/`.vh` or `.wp`/`.hp` for screen share), added `.f` and padding/margin
  shortcuts (`.p`, `.pt`, `.pb`, `.pl`, `.pr`, `.px`, `.py`, `.ps`, `.pe` with
  `+` combining), and enabled live resize/rotation updates for context-free
  getters without losing `State`.
- Exported `MagicTrendChart` (`MGTrendChart`) and `MagicDeviceTile`
  (`MGDeviceTile`) from `magic_adaptive_ui.dart` and `mg.dart`.

### Complete UI Component Library & Design System Upgrade

- Added 18 new modern components: `MagicIconButton`, `MagicSegmentedControl`,
  `MagicTextField`, `MagicDropdown`, `MagicOtpField`, `MagicSwitchTile`,
  `MagicAvatar`, `MagicSkeleton`, `MagicStateView`, `MagicToast`,
  `MagicAccordion`, `showMagicBottomSheet`, `MagicDataTable`,
  `MagicPagination`, `MagicSlider`, `MagicDatePickerField`, `MagicCarousel`,
  `MagicTabs`, `MagicSearchBar`, `MagicSectionHeader`, `MagicChip`,
  `MagicStepper`, `MagicProductCard`, `MagicPromoBanner`, `MagicInfoPill`,
  `MagicProgressBanner`, `MagicPageHeader`, and `MagicResponsiveHero`.
- Enhanced `AdaptiveScaffold` (reserved "More" overflow tab, `railLeading`,
  `railLabelType`, `sideNavigationColor`), `AdaptiveCard` (`outlined`,
  `gradient`, `boxShadow`), `AdaptiveButton` (`pill`, `expand`), and
  `MagicThemeFactory.createTheme` (`headingFontFamily`, crisp light-mode
  primaries).
- Expanded `MagicDesignTokens` with motion (`fastDuration`, `normalDuration`,
  `slowDuration`, `defaultCurve`) and state (`disabledOpacity`, `hoverOpacity`,
  `focusRingWidth`) tokens.
- Split experimental entrypoints into `package:magic_adaptive_ui/ai.dart`,
  `genui.dart`, and `mcp.dart`, added `MagicUiNode.maxNodes` truncation,
  non-finite number guards, and ownership-aware `MagicAdaptiveRegistry`.

### Dynamic UI

- A screen can be described as JSON and rendered with the existing responsive
  widgets: `MagicUiDocument`, `MagicUiView`, `MagicUiRegistry`,
  `MagicUiDataModel`.
- A catalogue of 22 components, every one built on a widget this package
  already shipped, so generated screens reflow like hand-written ones.
- `${path}` bindings into an observable data model; inputs write back before
  their event fires.
- Malformed input degrades instead of failing: an unknown component renders a
  visible placeholder, a broken child is dropped while its siblings render, a
  builder that throws loses only its own node, and runaway nesting is cut off
  rather than overflowing the stack. Everything is reported through
  `onIssues`.
- The node shape resembles the A2UI protocols. This is an independent
  implementation and makes no compliance claim; nothing was copied, and no
  dependency was added.

### AI model integration (optional)

- `MagicModelAdapter`, a provider-independent interface, with
  `MagicOpenAiAdapter` covering every OpenAI-compatible server (Ollama,
  llama.cpp, LM Studio, vLLM). Qwen3-VL is the intended vision target.
- `MagicUiGenerator` for text-to-UI, screenshot-to-UI and refinement, with a
  bounded repair loop that tells the model exactly what was wrong and keeps
  the best answer seen.
- Availability probing that names what the server actually serves,
  cooperative cancellation, timeouts, and token counts reported only when
  the server reports them.
- No secret is stored in package source and `MagicModelConfig.toString()`
  never includes one. Nothing downloads a model.
- Still zero dependencies: the transport is pluggable, with a `dart:io`
  default everywhere except the web.
- **Not verified end to end.** No local runtime was available where this was
  built, so no real model has answered one of these prompts.

### MCP (optional module)

- `MagicMcpClient`: handshake, bounded tool-list pagination, tool calls,
  timeouts, and a host authorizer consulted before every single call with no
  bypass. Not imported by the layout engine. Not tested against a real
  server.

### Screenshot pipeline

- Fixed the zero-IoU defect on references 01, 03 and 05. The colour-fill
  detector was returning icon tiles and buttons as "cards"; because it
  returned two or more of them, the text-based fallback never ran and the
  regions being compared were junk. A detected box must now contain at least
  two text lines to count as a content card.
- Detection across the 16 references: unsupported regions 1 to 0, cards 92 to
  106, grids 16 to 21, all 16 trees valid.
- The refiner now rejects a candidate that loses pixel similarity without
  buying structure, so a gain in one metric can no longer quietly pay for a
  loss in another.
- Benchmark results are written into `benchmark/results/` in the repository
  instead of only to a temporary directory.

### Example

- An "AI lab" screen: generate from a bundled reference screenshot or from a
  prompt, refine, preview at four viewports or a custom size, and inspect the
  tree, the issues, captured framework errors and the generation history.
  Image comparison in the lab is computed from the two images on screen.
- A built-in offline mock backend, labelled as a mock, so every control works
  with nothing installed.

## 1.0.0

Initial release of `magic_adaptive_ui` — a zero-dependency responsive and
adaptive UI engine for Flutter.

### Core

- Single-line setup via `MagicAdaptive.builder()` in `MaterialApp.builder`.
- Four-tier breakpoint system (`compact`, `medium`, `expanded`, `large`) with
  configurable thresholds through `BreakpointConfig`.
- `MagicScaleEngine` with three scaling modes: `smart` (proportional, clamped to
  0.8x–1.35x), `fluid` (unclamped) and `fixed` (disabled).
- Viewport metrics, breakpoints and scale factors exposed through
  `MagicAdaptiveScope`, with graceful fallback to `MediaQuery` when the engine
  is not installed.
- Rebuilds on window resize, rotation, system font size change, platform
  brightness change and accessibility feature change.

### Sizing

- Reactive, context-based helpers: `context.w/h/sp/dp/r/vw/vh`, mirrored on
  numbers as `16.w(context)`.
- `MagicGap` — a spacer that scales from its own context, so it needs no
  argument: `const MagicGap(24)`.
- Sizing helpers require a `BuildContext` by design. A context-free getter can
  only read a global, which creates no dependency on the widget tree, so the
  value would silently freeze at its first-frame size and never update on
  resize, rotation or split-screen. See the README for the full rationale.

### Typography

- Fluid typography interpolates the ambient `TextTheme` across the viewport,
  with display and headline roles growing faster than body and label roles.
- Configurable via `fluidTypographyRange`, `fluidTypographyMinWidth` and
  `fluidTypographyMaxWidth`; disable with
  `MagicTypographyPolicy.systemOnly`.
- The user's accessibility text scale is applied by Flutter exactly once and is
  never pre-multiplied into a font size. Optional `minTextScale` / `maxTextScale`
  clamp it when very large text would break a layout.
- Viewport interpolation lives in exactly one place (`FluidTextTheme`).
  `MagicTypographyTokens.fromViewport` delegates to it, so the token factory and
  the engine's runtime pass cannot disagree about a font size.
- `MagicThemeFactory.createTheme` intentionally has no `viewportWidth`
  parameter: pre-sizing the theme while the engine also adapts typography
  applied the growth twice. Build a static scale explicitly with
  `MagicTypographyTokens.fromViewport(...).toTextTheme()` plus
  `MagicTypographyPolicy.systemOnly` if you need one.

### Layouts

- `AdaptiveScaffold` — navigation moves between bottom bar, rail, extended rail
  and permanent drawer, with safe-area handling and a `Drawer` for overflow
  destinations beyond the Material 3 limit of five. `body` keeps its state
  across transitions.
- `SmartGrid` / `SliverSmartGrid` — column counts derived from the constraints
  the grid is actually given, honouring both `minItemWidth` and `maxItemWidth`.
  Three sizing strategies: `aspectRatio`, `fixedExtent` and `intrinsic`, the
  last being overflow-proof for text content.
- `SmartFlex` / `SmartFlexItem` — direction switching and wrapping, collapsing
  at the configured `compactMax` by default. Misplacing a `SmartFlexItem` now
  throws in debug builds rather than silently dropping the flex.
- Shrink-to-fit has a floor. `AdaptiveText`, `Text.autoSize()` and
  `SmartOverflowGuard.scaleDown` shrink by at most 15% (`minShrinkFactor` /
  `minScale`) and then wrap or ellipsise. Unbounded `FittedBox(scaleDown)`
  scales text down in proportion to however large the reader asked for it,
  which cancels their accessibility setting outright — measured at 7.09pt for a
  3x setting versus 7.00pt at 1x.
- Components take their radii and elevation from the active preset's tokens, so
  choosing a preset actually changes how `AdaptiveCard`, `AdaptiveButton`,
  `AdaptiveDialog` and `AdaptiveImage` look.
- `AdaptiveContainer`, `ResponsiveLayout`, `ResponsiveVisibility`,
  `AdaptiveTwoPane` (real `DisplayFeature` hinge detection), `AdaptiveDialog`
  and `SmartOverflowGuard`.
- `MagicLayoutPolicy` lets structural adaptation be constrained or disabled
  globally.

### Design

- Four Material 3 presets — `modern`, `premium`, `minimal`, `enterprise` — each
  with full component theming for app bars, cards, buttons, inputs, chips,
  dialogs, navigation, lists, dividers, snackbars and tooltips.
- Spacing, radius and elevation tokens via `ThemeExtension`, reachable as
  `context.magicTokens` or `Theme.of(context).magicTokens`.
- Components: `AdaptiveCard`, `AdaptiveButton`, `AdaptiveText`,
  `AdaptiveImage`, `FluidText`.

### Tooling

- Live debug HUD reporting breakpoint, viewport size, orientation, text scale,
  safe-area insets, keyboard state, device pixel ratio and scale factors.
  Draggable, dismissable, never built in release, and excluded from the
  semantics tree.
- `magic_adaptive_ui_lint` — a companion CLI (installed from git, so the runtime
  package stays dependency-free) that reports hardcoded dimensions, fixed font
  sizes, inflexible rows, unbounded scrollables and whole-screen fraction
  sizing. Text and JSON output, with a `--ci` exit code. Report-only by design.

### Requirements

- Flutter >= 3.27.0, Dart >= 3.6.0.
- Supports Android, iOS, web, Windows, macOS and Linux.
