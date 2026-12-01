# Magic Adaptive UI

A lightweight responsive and adaptive UI engine for Flutter. One setup line
gives you breakpoints, fluid typography, reflowing layouts, adaptive navigation,
Material 3 design presets and a live debug HUD — on phone, tablet, desktop and
web.

| Compact | Medium | Expanded |
|---|---|---|
| ![Compact phone layout](doc/screenshots/1_compact_mobile.png) | ![Tablet layout](doc/screenshots/2_tablet_medium.png) | ![Desktop layout](doc/screenshots/3_desktop_expanded.png) |

## Responsive Output Previews

Every widget adapts automatically across **Mobile (`390dp`) → Tablet (`768dp`) → Desktop (`1280dp+`)** and **Light / Dark** themes:

| Component Gallery (Light & Dark) | SaaS Console (`MGDataTable` + `MGStatCard`) | E-Commerce (`MGProductCard` + `MGChip`) |
|---|---|---|
| ![Component Gallery Responsive](doc/gifs/components_responsive.gif) | ![SaaS Console Responsive](doc/gifs/saas_responsive.gif) | ![E-Commerce Responsive](doc/gifs/ecommerce_responsive.gif) |

| Fintech App (`MGScaffold` + `MGCard`) | Adaptive Engine Showcase |
|---|---|
| ![Fintech App Demo](doc/fintech_app_demo.gif) | ![Magic Adaptive Showcase](doc/magic_adaptive_showcase.gif) |

## Install

```yaml
dependencies:
  magic_adaptive_ui: ^1.0.0
```

Depends only on the Flutter SDK (`flutter`, `flutter_test` for `testing.dart`) and `meta`.

## Setup

Add `MagicAdaptive.builder()` to your app's `builder`. That is the whole setup.

```dart
import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: MagicThemeFactory.createTheme(
        preset: MagicPreset.modern,
        brightness: Brightness.light,
      ),
      builder: MagicAdaptive.builder(),
      home: const HomeScreen(),
    );
  }
}
```

> **Use `builder:`, not a wrapper around `MaterialApp`.**
> `builder:` places the engine below `MaterialApp`, where a `MediaQuery` and a
> `Theme` are both in scope. Both are needed: `MediaQuery` is what makes metrics
> update on resize, and `Theme` is what fluid typography adjusts. Wrapping
> `MaterialApp` from the outside still gives you metrics and sizing, but fluid
> typography has no theme to act on and is skipped (with a debug warning).

## Breakpoints

| Class | Default width | Reads as |
|---|---|---|
| `compact` | `< 600dp` | `context.isCompact`, `context.isMobile` |
| `medium` | `600dp <= width < 1024dp` | `context.isMedium`, `context.isTablet` |
| `expanded` | `1024dp <= width < 1440dp` | `context.isExpanded`, `context.isDesktop` |
| `large` | `>= 1440dp` | `context.isLarge`, `context.isDesktop` |

Override them with `BreakpointConfig`:

```dart
final builder = MagicAdaptive.builder(
  config: const MagicAdaptiveConfig(
    breakpoints: BreakpointConfig(compactMax: 480, mediumMax: 900, expandedMax: 1200),
  ),
);
```

## Picking values per breakpoint

```dart
final columns = context.responsive<int>(mobile: 1, tablet: 2, desktop: 4);
final padding = context.pagePadding;          // 16 / 24 / 32dp
final isWide  = context.isDesktop;
```

Unspecified tiers fall back to the next smaller one, so `responsive(mobile: x)`
is valid and returns `x` everywhere.

## Sizing

```dart
Widget buildBox(BuildContext context) => Container(
  width: context.w(120),                      // scaled horizontally
  padding: EdgeInsets.all(context.dp(16)),
  child: Text('Hi', style: TextStyle(fontSize: context.sp(16))),
);
```

The same helpers exist on numbers, which reads better in long build methods:

```dart
Widget buildSized(BuildContext context) =>
    Container(width: 120.w(context), height: 48.h(context));
```

For spacing, `MagicGap` needs no context at all:

```dart
Widget buildColumn() => Column(
  children: [Text('Title'), const MagicGap(24), Text('Body')],
);
```

### Why sizing helpers take a `BuildContext`

A responsive value must be recomputed whenever the viewport changes, and in
Flutter a widget only rebuilds when it depends on something that changed. The
only way to declare that dependency is through a `BuildContext`.

A context-free getter like `16.w` can only read a global. It returns a number,
but the widget holding it is never told to rebuild — so the value silently
freezes at whatever the viewport was on the first frame and stays wrong through
every window resize, rotation, split-screen change and foldable unfold. Passing
the context costs one argument and makes the value correct.

If you need a value outside the widget tree (in a controller, say), read
`MagicAdaptiveRegistry.currentMetrics`. It is explicitly a non-reactive
snapshot; never use it inside `build()`.

### Scaling modes

| Mode | Behaviour |
|---|---|
| `smart` *(default)* | Proportional, clamped to `0.8x–1.35x`. Adapts without ballooning on desktop. |
| `fluid` | Raw proportional scaling, unclamped. Use deliberately. |
| `fixed` | Scaling disabled; every value passes through. |

## Typography

Font sizes come from the ambient `TextTheme`, which the engine interpolates for
the current viewport. Headings grow faster than body copy, because body text has
an optimal reading size that barely moves while a heading that suits a phone is
too small for a 27-inch monitor.

```dart
const heading = FluidText('Quarterly report', role: FluidTextRole.headlineMedium);
```

Tune it, or turn it off:

```dart
const config = MagicAdaptiveConfig(
  typographyPolicy: MagicTypographyPolicy.fluid,  // or .systemOnly
  fluidTypographyRange: 0.25,   // headings grow up to 25% by 1440dp
);
```

### Accessibility text scale

The engine never pre-multiplies the user's accessibility text scale into a font
size. Flutter already applies that when it paints text, so doing it in both
places would scale twice — a user asking for 2x text would get 4x. `context.sp`
and `FluidText` return geometric sizes and let the framework apply the user's
preference exactly once.

If very large text genuinely breaks a layout, clamp the scaler rather than
ignoring it:

```dart
const clampedConfig = MagicAdaptiveConfig(maxTextScale: 2.0);
```

Prefer a generous cap. This limits a real assistive setting that some people
depend on, so leaving it unset is the accessible default.

## Layouts

### `AdaptiveScaffold`

Navigation moves as the viewport widens, and `body` keeps its state across every
transition.

| Breakpoint | Navigation |
|---|---|
| compact | bottom `NavigationBar` (overflow goes to a `Drawer` past 5 destinations) |
| medium | `NavigationRail` |
| expanded | extended `NavigationRail` |
| large | permanent side drawer |

```dart
Widget buildScaffold() => AdaptiveScaffold(
  selectedIndex: _index,
  onSelectedIndexChange: (i) => setState(() => _index = i),
  destinations: const [
    AdaptiveNavigationDestination(icon: Icon(Icons.home), label: 'Home'),
    AdaptiveNavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
  ],
  body: const HomeBody(),
);
```

### `SmartGrid`

Derives its column count from the width it is actually given, so it behaves
correctly inside a sidebar or dialog — not just at the top level of a screen.

```dart
Widget buildGrid(List<Widget> cards) => SmartGrid(
  minItemWidth: 260,
  maxItemWidth: 400,                      // items never stretch past this
  sizing: SmartGridSizing.intrinsic,      // rows size to their content
  children: cards,
);
```

| `sizing` | Height from | Lazy? | Overflow-safe? |
|---|---|---|---|
| `aspectRatio` *(default)* | `childAspectRatio` | yes | no — a fixed ratio cannot know how tall text is |
| `fixedExtent` | `mainAxisExtent` | yes | only if the height is truly known |
| `intrinsic` | the content itself | no | yes |

**Use `intrinsic` for cards containing text.** A fixed aspect ratio is the most
common cause of grid overflow in Flutter, and it gets worse at large text
scales. `intrinsic` is backed by `Wrap`, so it builds children eagerly and does
not scroll by itself — put it in a scroll view. For long or infinite lists use
`SmartGrid.builder` with `fixedExtent`.

`SliverSmartGrid` is the sliver equivalent for `CustomScrollView`.

### `SmartFlex`

A row that becomes a column when space runs short, or wraps.

```dart
Widget buildFlex() => SmartFlex(
  children: [
    SmartFlexItem(flex: 2, child: MainPanel()),
    SmartFlexItem(child: SidePanel()),
  ],
);
```

`collapseBreakpoint` defaults to your configured `compactMax`, so it collapses
at the same width as everything else. `SmartFlexItem` must be a **direct** child
of `SmartFlex`; nesting it inside a `Padding` hides it from the parent, and that
mistake now throws in debug builds instead of silently dropping the flex.

### Other layouts

| Widget | Purpose |
|---|---|
| `AdaptiveContainer` | Clamps content to a readable max width with responsive gutters |
| `ResponsiveLayout` | Picks between mobile/tablet/desktop subtrees, optionally crossfading |
| `ResponsiveVisibility` | Shows or hides a subtree per device class |
| `AdaptiveTwoPane` | Two panes, splitting across a real foldable hinge via `DisplayFeature` |
| `AdaptiveDialog` | Width-clamped, keyboard-aware dialog |
| `SmartOverflowGuard` | Scales down, scrolls or clips a rigid subtree you do not control |
| `AdaptiveCard` / `AdaptiveButton` / `AdaptiveText` / `AdaptiveImage` | Components with breakpoint-aware padding, touch targets and hover |

## Design presets

Four Material 3 themes, each with colours, radii, spacing, density and component
theming for app bars, cards, buttons, inputs, chips, dialogs, navigation, lists,
snackbars and tooltips.

```dart
final theme = MagicThemeFactory.createTheme(
  preset: MagicPreset.premium,
  brightness: Brightness.dark,
);
```

`modern` · `premium` · `minimal` · `enterprise`

Spacing and radius tokens are exposed through a `ThemeExtension`:

```dart
final radius = context.magicTokens.radiusLarge;
final gap    = Theme.of(context).magicTokens.spaceMedium;
```

## Debug HUD

![Debug HUD](doc/screenshots/5_debug_hud_overlay.png)

```dart
final debugBuilder = MagicAdaptive.builder(
  config: const MagicAdaptiveConfig(debugMode: MagicDebugMode.auto),
);
```

Shows the active breakpoint, viewport size, orientation, text scale, safe-area
insets, keyboard state, device pixel ratio and the live scale factors. Drag to
move, tap to expand, long-press to dismiss. Never built in release, and excluded
from the semantics tree so it cannot affect your accessibility tests.

## Foldables

`AdaptiveTwoPane` reads Flutter's `DisplayFeature` API directly, so it splits
along a real hinge rather than guessing from width.

![Foldable two-pane](doc/screenshots/4_foldable_two_pane.png)

## Screenshot to Flutter

Turn a reference screenshot into a responsive Flutter screen, fully offline --
no API keys, no cloud service, no model downloads:

```bash
python3 tool/screenshot_to_flutter.py design.png --class HomeScreen -o lib/ui
python3 tool/refine.py design.png --apply lib/ui/home_screen.dart --preview
```

Text recognition uses Apple Vision on macOS and Tesseract on Windows and
Linux. Design chrome from the image is reproduced; metric values become fields
marked `TODO: bind`, so a number read off a screenshot never reaches a widget
tree.

See [doc/screenshot-to-flutter.md](doc/screenshot-to-flutter.md) for the full
workflow, refinement, snapshots and revert, troubleshooting and the measured
list of limitations.

## Dynamic UI from JSON

A screen can be described as data instead of Dart, and rendered with the same
responsive widgets you would have written by hand:

```dart
Widget buildDynamicUi(String json, void Function(MagicUiEvent) handle) =>
    MagicUiView(
      document: MagicUiDocument.parse(json),
      registry: magicUiCatalog(),
      data: MagicUiDataModel({'metrics': {'revenue': r'$48,260'}}),
      onEvent: handle,
    );
```

Bad input never throws and never blanks the screen: an unknown component
renders a visible placeholder, a broken child is dropped while its siblings
render, and everything that went wrong arrives through `onIssues`.

The node shape is deliberately close to the A2UI protocols, but this is an
independent implementation and makes **no A2UI compliance claim**. See
[doc/dynamic-ui.md](doc/dynamic-ui.md).

## AI models (optional)

The layout engine does not need a model, and an app that never constructs an
adapter ships no AI code paths. When you do want one, any OpenAI-compatible
server works -- Ollama, llama.cpp, LM Studio, vLLM -- with Qwen3-VL as the
intended vision target:

```dart
Future<void> generateFromImage(Uint8List pngBytes) async {
  final generator = MagicUiGenerator(
    adapter: MagicOpenAiAdapter(config: MagicModelConfig.ollama()),
  );
  final result = await generator.fromScreenshot(pngBytes);
}
```

Nothing downloads a model, no key is stored in package source, and token
counts are reported only when the server reports them.

**Verified against a fake server, not a real model.** The adapter, prompts,
validation and repair loop are tested; no local runtime was available where
this was built, so no real Qwen3-VL has answered one of these prompts. The
measured screenshot pipeline is the Python one above.
See [doc/ai-models.md](doc/ai-models.md).

## Migration scanner

A companion CLI that reports responsive risks in an existing codebase: hardcoded
widths and heights, fixed font sizes, rigid rows that cannot shrink, scrollables
with unbounded height, and sizing taken from a fraction of the whole screen.

It lives in its own package so that `magic_adaptive_ui` itself stays
dependency-free — the scanner needs `package:analyzer`, a heavy dependency and a
frequent source of version conflicts. Install it from the `lint/` directory
without touching your app's dependencies:

```sh
# from a checkout of this package
dart pub global activate --source path ./lint
magic_adaptive_scan lib

# or run it without installing
dart run ./lint/bin/magic_adaptive_scan.dart lib
dart run ./lint/bin/magic_adaptive_scan.dart lib --json --ci   # for CI
```

It reports and never edits. The right fix for a hardcoded dimension is usually
structural — a `SmartFlex`, a `maxWidth`, an intrinsic grid — and a mechanical
rewrite tends to trade a visible problem for a hidden one.

## Pack-Wise Component Reference (`MG*` Short Names)

Every component is available via `package:magic_adaptive_ui/magic_adaptive_ui.dart` (or `package:magic_adaptive_ui/mg.dart`) using either its **short `MG*` alias** or its full class name.

When importing `package:magic_adaptive_ui/mg.dart`, you also get context-free shorthand getters on `num` (read inside `build()`, without `const` on reading widgets):
- `12.w` / `24.h` (always scale logical pixels from the design size; `1.w` is 1 scaled pixel, never full width)
- `0.30.vw` / `0.20.vh` and `30.wp` / `20.hp` (viewport fractions and percentages)
- `16.f` (or `16.sp`), `12.r`, `16.dp`, `24.p`, `24.pt + 16.px` (padding/margin: `.p`, `.pt`, `.pb`, `.pl`, `.pr`, `.px`, `.py`, `.ps`, `.pe`), `16.gap`, `8.vGap`, `8.hGap`

> **Quick Usage Example (`mg.dart`)**:
> ```dart
> import 'package:magic_adaptive_ui/mg.dart';
>
> Widget buildQuickCard(BuildContext context) => MGCard(
>   child: Column(
>     crossAxisAlignment: CrossAxisAlignment.start,
>     children: [
>       const MGStatCard(
>         icon: Icons.trending_up_rounded,
>         label: 'Monthly Revenue',
>         value: r'$48,260',
>         delta: '+18.2%',
>         deltaTone: MGTone.success,
>       ),
>       16.vGap,
>       MGButton(
>         pill: true,
>         isLoading: false,
>         onPressed: () => MGPopup.toast(
>           context,
>           message: 'Saved!',
>           tone: MGTone.success,
>         ),
>         child: const Text('Save Changes'),
>       ),
>     ],
>   ),
> );
> ```

### Component Previews & Usage

#### 1. `MGButton` & `MGIconButton` (Mobile 48dp ↔ Desktop 40dp, Loading, Dark Mode)
![MGButton Responsive](doc/gifs/components/mg_button.gif)

```dart
final saveBtn = MGButton(
  pill: true,
  isLoading: _saving,
  onPressed: _save,
  child: const Text('Save Changes'),
);
final cancelBtn = MGButton(isPrimary: false, pill: true, onPressed: _cancel, child: const Text('Cancel'));
final bellBtn = MGIconButton(icon: Icons.notifications_none_rounded, variant: MagicIconButtonVariant.filled, showDot: true, onPressed: () {});
```

#### 2. `MGSegmented<T>` (Animated Selection, Light & Dark)
![MGSegmented](doc/gifs/components/mg_segmented.gif)

```dart
final segmented = MGSegmented<String>(
  selected: _period,
  onChanged: (v) => setState(() => _period = v),
  segments: const [
    MagicSegment(value: 'day', label: 'Day'),
    MagicSegment(value: 'week', label: 'Week'),
    MagicSegment(value: 'month', label: 'Month'),
  ],
);
```

#### 3. `MGTabs` (Auto-Scroll Selected Tab, Badge Counts, Edge Fade)
![MGTabs](doc/gifs/components/mg_tabs.gif)

```dart
final tabs = MGTabs(
  selectedIndex: _tab,
  onSelected: (i) => setState(() => _tab = i),
  tabs: const [
    MagicTabItem(label: 'Overview', badge: '12'),
    MagicTabItem(label: 'Active', badge: '8'),
    MagicTabItem(label: 'Archived', badge: '4'),
  ],
);
```

#### 4. `MGSearchBar` & `MGTextField` (Focus Ring, Error State, Light & Dark)
![MGSearchBar and MGTextField](doc/gifs/components/mg_inputs.gif)

```dart
final search = MGSearchBar(hintText: 'Search components...', onFilterTap: _openFilters);
final field = MGTextField(
  label: 'Workspace Name',
  hintText: 'Magic Studio',
  errorText: _error,
  prefixIcon: Icons.workspaces_outline,
);
```

#### 5. `MGStatCard`, `MGBadge` & `MGChip` (Tabular Figures, Semantic Tones)
![MGStatCard MGBadge MGChip](doc/gifs/components/mg_stat_badge.gif)

```dart
const statCard = MGStatCard(
  icon: Icons.trending_up_rounded,
  label: 'Monthly Recurring Revenue',
  value: r'$48,260',
  delta: '+18.2%',
  deltaTone: MGTone.success,
);
const badge = MGBadge('Active', tone: MGTone.success, dot: true);
final chip = MGChip(label: 'Design', selected: true, onTap: () {});
```

#### 6. `MGDataTable<T>` (Auto-Reflows: Mobile Stacked Cards ↔ Desktop Full-Width Table)
![MGDataTable Responsive](doc/gifs/components/mg_data_table.gif)

```dart
Widget buildTable(List<AccountRow> accounts) => MGDataTable<AccountRow>(
  columns: [
    MagicTableColumn(label: 'ID', cellBuilder: (r) => Text(r.id)),
    MagicTableColumn(label: 'Account', cellBuilder: (r) => Text(r.name)),
    MagicTableColumn(label: 'Status', cellBuilder: (r) => MGBadge(r.status, tone: MGTone.success, dot: true)),
    MagicTableColumn(label: 'MRR', numeric: true, cellBuilder: (r) => Text(r.mrr)),
  ],
  rows: accounts,
);
```

### Pack 1 — Layout, Responsive & Navigation
| Short (`MG*`) | Full Class | Purpose |
|---|---|---|
| `MGAdaptive` / `MGConfig` | `MagicAdaptive` / `MagicAdaptiveConfig` | App builder & engine configuration |
| `MGScaffold` | `AdaptiveScaffold` | Bottom bar (`More` overflow) → Rail → Permanent drawer |
| `MGContainer` | `AdaptiveContainer` | Width-clamped container with responsive gutters |
| `MGLayout` / `MGVisibility` | `ResponsiveLayout` / `ResponsiveVisibility` | Breakpoint widget switching & visibility |
| `MGOverflowGuard` / `MGGap` | `SmartOverflowGuard` / `MagicGap` | Scale-floor overflow guard & responsive spacer |
| `MGGrid` | `SmartGrid` | Auto-column responsive grid (`SliverSmartGrid` also available) |
| `MGMasonryGrid` | `SmartMasonryGrid` | Staggered multi-column reflow grid |
| `MGFlex` | `SmartFlex` | Row ↔ Column ↔ Wrap adaptive flex |
| `MGSplitView` | `MagicSplitView` | Draggable desktop split pane (stacks on mobile) |
| `MGScaledBox` | `MagicScaledBox` | Proportional canvas scaling for fixed-width subtrees |
| `MGMasterDetail` | `AdaptiveMasterDetail` | Split master-detail view on wide screens |
| `MGTwoPane` | `AdaptiveTwoPane` | Foldable hinge-aware dual-pane layout |
| `MGPageHeader` | `MagicPageHeader` | Stacked mobile header ↔ left/right wide header |
| `MGHero` | `MagicResponsiveHero` | Stacked mobile hero ↔ 2-column tablet/desktop hero |
| `MGBreadcrumbs` | `MagicBreadcrumbs` | Horizontal breadcrumb path trail |
| `MGTreeView` | `MagicTreeView` | Expandable hierarchical tree view |
| `context.wp()` / `hp()` | `context.namedBreakpoint()` | Viewport percentage helpers & custom named breakpoints |

### Pack 2 — Buttons & Selection
| Short (`MG*`) | Full Class | Purpose |
|---|---|---|
| `MGButton` | `AdaptiveButton` | Primary/outlined adaptive button (`pill`, `expand`) |
| `MGIconButton` | `MagicIconButton` | Filled, tonal, outlined, ghost icon button (`showDot`, `loading`) |
| `MGSegmented<T>` | `MagicSegmentedControl<T>` | Animated segmented pill control |
| `MGTabs` | `MagicTabs` | Scrollable pill tabs with badge counts |
| `MGChip` | `MagicChip` | Horizontal or `vertical: true` category/filter chip |
| `MGStepper` | `MagicStepper` | `- 1 +` quantity stepper pill |

### Pack 3 — Inputs & Pickers
| Short (`MG*`) | Full Class | Purpose |
|---|---|---|
| `MGTextField` | `MagicTextField` | Labeled input with clear/password toggle & focus ring |
| `MGSearchBar` | `MagicSearchBar` | Single-surface search field with optional filter action |
| `MGDropdown<T>` | `MagicDropdown<T>` | Labeled dropdown selector |
| `MGOtpField` | `MagicOtpField` | Multi-digit OTP/PIN input with paste & auto-advance |
| `MGSwitchTile` | `MagicSwitchTile` | Adaptive toggle row |
| `MGSlider` | `MagicSlider` | Labeled slider with live badge |
| `MGDatePicker` | `MagicDatePickerField` | Date picker trigger field |
| `MGTimePicker` | `MagicTimePickerField` | Time picker trigger field |
| `MGCalendar` | `MagicCalendar` | Inline monthly calendar grid |
| `MGCheckboxGroup<T>` | `MagicCheckboxGroup<T>` | Multi-select checkbox card |
| `MGRadioGroup<T>` | `MagicRadioGroup<T>` | Single-select radio card |

### Pack 4 — Surfaces, Display & Data
| Short (`MG*`) | Full Class | Purpose |
|---|---|---|
| `MGCard` | `AdaptiveCard` | Card with optional `outlined`, `gradient`, `boxShadow` |
| `MGPanel` | `MagicPanel` | Titled dashboard card with header/footer |
| `MGText` / `MGImage` | `AdaptiveText` / `AdaptiveImage` | Accessible text & responsive image |
| `MGAvatar` | `MagicAvatar` | Image/initials avatar with online dot |
| `MGBadge` | `MagicBadge` | Semantic `MagicTone` status pill |
| `MGStatCard` | `MagicStatCard` | KPI tile with icon, value, and delta |
| `MGProductCard` | `MagicProductCard` | Storefront item card with favorite & `+` button |
| `MGPromoBanner` | `MagicPromoBanner` | Gradient/tinted offer banner with pill CTA |
| `MGProgressBanner` | `MagicProgressBanner` | Tinted banner with progress bar |
| `MGInfoPill` | `MagicInfoPill` | Compact metric pill |
| `MGSectionHeader` | `MagicSectionHeader` | Section heading + `See All` action |
| `MGDataTable<T>` | `MagicDataTable<T>` | Desktop `DataTable` ↔ mobile stacked cards |
| `MGPagination` | `MagicPagination` | Numbered page pills ↔ compact mobile readout |
| `MGAccordion` | `MagicAccordion` | Animated expandable section |
| `MGCarousel` | `MagicCarousel` | Responsive carousel with dots & desktop arrows |

### Pack 5 — Popups, Overlays & Feedback (`MGPopup`)
| Short (`MG*`) | Full Class / Helper | Purpose |
|---|---|---|
| `MGPopup.sheet(...)` | `showMagicBottomSheet` | Bottom sheet on mobile ↔ centered dialog on desktop |
| `MGPopup.popover(...)` | `showMagicPopover` | Anchored floating popover card |
| `MGPopup.commandBar(...)` | `showMagicCommandBar` | `⌘K` / `Ctrl+K` command palette |
| `MGPopup.contextMenu(...)` | `showMagicContextMenu` / `MGContextMenu` | Right-click / long-press context menu |
| `MGPopup.toast(...)` | `MagicToast.show` | Semantic `MagicTone` floating toast |
| `MGTooltip` | `MagicTooltip` | Token-styled tooltip |
| `MGSkeleton` | `MagicSkeleton` | Shimmer placeholder (`MG` / `MagicSkeleton.text`) |
| `MGStateView` | `MagicStateView` | Empty, error, success, or offline state card |
| `MGDialog` | `AdaptiveDialog` | Adaptive modal dialog |

### Pack 6 — Theme, Motion & Optional Entrypoints
- **Theme & Tone**: `MGTheme.createTheme(..., secondarySeed, tertiarySeed, surfaceBlend, headingFontFamily)`, `MGPreset`, `MGTone`, `MGThemeSwitcher`, `MGDebugOverlay`
- **Motion**: `MGEntrance`, `MGStaggeredList`, `.magicFadeIn()`, `.magicSlideIn()`
- **Optional Entrypoints**: `package:magic_adaptive_ui/testing.dart`, `ai.dart`, `genui.dart`, `mcp.dart`

## Example

A full showcase app covering every widget, all presets and light/dark is in
[`example/lib/main.dart`](example/lib/main.dart).

```sh
cd example && flutter run -d chrome
# or run the E-Commerce storefront directly:
cd example && flutter run -t lib/main_ecommerce.dart -d macos
```

Resize the window to watch the layout, navigation and typography adapt.

## License

See [LICENSE](LICENSE).
