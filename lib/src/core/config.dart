import 'package:flutter/widgets.dart';
import 'breakpoints.dart';
import 'scale_engine.dart';

/// Typography scaling policy.
enum MagicTypographyPolicy {
  /// The ambient [TextTheme] is rebuilt for the active viewport, so headings
  /// and body text interpolate smoothly between phone and desktop sizes.
  ///
  /// Requires the engine to sit *below* a `Theme`, which is what
  /// `MagicAdaptive.builder()` does. See `MagicAdaptiveApp` for details.
  fluid,

  /// Font sizes are left exactly as the app's theme declares them. Only the
  /// user's own accessibility text scale applies.
  systemOnly,

  /// Font sizes are left as declared *and* accessibility text scaling is
  /// pinned to 1.0.
  ///
  /// This overrides an explicit user preference, so it fails accessibility
  /// guidelines. Only use it for render targets that are not read by people,
  /// such as golden tests or generated images.
  fixed,
}

/// Layout adaptation policy.
enum MagicLayoutPolicy {
  /// Adaptive widgets switch structure at breakpoints: navigation moves
  /// between bar, rail and drawer, flexes change direction, grids reflow.
  adaptive,

  /// Structure is kept, but content is still clamped to readable widths.
  /// Breakpoint-driven *structural* switches are suppressed, so layouts keep
  /// their compact form and simply centre themselves on large screens.
  constrained,

  /// No adaptation. Layouts always render their compact/default form.
  fixed,
}

/// Debugging overlay display policy.
enum MagicDebugMode {
  /// Never show the debug HUD.
  none,

  /// Show the HUD in debug builds only.
  auto,

  /// Show the HUD whenever the app is not a release build.
  enabled,
}

/// Ergonomic alias for [MagicDebugMode].
typedef MagicDebug = MagicDebugMode;

/// Global configuration for the `magic_adaptive_ui` engine.
@immutable
class MagicAdaptiveConfig {
  const MagicAdaptiveConfig({
    this.designSize = const Size(390, 844),
    this.sizingMode = MagicSizingMode.smart,
    this.typographyPolicy = MagicTypographyPolicy.fluid,
    this.layoutPolicy = MagicLayoutPolicy.adaptive,
    MagicDebugMode? debug,
    MagicDebugMode? debugMode,
    this.breakpoints = const BreakpointConfig(),
    this.minScaleFactor = 0.8,
    this.maxScaleFactor = 1.35,
    this.fontScaleDamping = 0.6,
    this.minTextScale,
    this.maxTextScale,
    this.fluidTypographyMinWidth = 360.0,
    this.fluidTypographyMaxWidth = 1440.0,
    this.fluidTypographyRange = 0.25,
  })  : debugMode = debug ?? debugMode ?? MagicDebugMode.none,
        assert(
          minTextScale == null || minTextScale >= 0,
          'minTextScale must not be negative.',
        ),
        assert(
          minTextScale == null ||
              maxTextScale == null ||
              minTextScale <= maxTextScale,
          'minTextScale must be less than or equal to maxTextScale.',
        ),
        assert(
          fluidTypographyMinWidth < fluidTypographyMaxWidth,
          'fluidTypographyMinWidth must be less than fluidTypographyMaxWidth.',
        ),
        assert(
          fluidTypographyRange >= 0.0,
          'fluidTypographyRange must not be negative.',
        );

  /// The viewport the UI was designed against.
  final Size designSize;

  /// How scaling factors are derived from the viewport.
  final MagicSizingMode sizingMode;

  /// How typography responds to the viewport.
  final MagicTypographyPolicy typographyPolicy;

  /// How layouts respond to breakpoints.
  final MagicLayoutPolicy layoutPolicy;

  /// Whether the responsive debug HUD is shown.
  final MagicDebugMode debugMode;

  /// Width thresholds that define the breakpoint classes.
  final BreakpointConfig breakpoints;

  /// Lower bound for the proportional scale factor.
  final double minScaleFactor;

  /// Upper bound for the proportional scale factor.
  final double maxScaleFactor;

  /// How strongly viewport scaling is applied to typography (`0.0`–`1.0`).
  final double fontScaleDamping;

  /// Optional floor applied to the user's accessibility text scale.
  ///
  /// `null` (the default) leaves the user's preference untouched.
  final double? minTextScale;

  /// Optional ceiling applied to the user's accessibility text scale.
  ///
  /// `null` (the default) leaves the user's preference untouched, which is the
  /// accessible choice. Set this only if very large text genuinely breaks a
  /// layout, and prefer a generous value such as `2.0` over a tight one — it
  /// caps a real assistive setting that some users depend on.
  final double? maxTextScale;

  /// Viewport width at which fluid typography uses its smallest size.
  final double fluidTypographyMinWidth;

  /// Viewport width at which fluid typography reaches its largest size.
  final double fluidTypographyMaxWidth;

  /// How much a font size may grow across the fluid typography range.
  ///
  /// `0.25` means a 16pt body style renders at 16pt on a
  /// [fluidTypographyMinWidth] viewport and at 20pt on a
  /// [fluidTypographyMaxWidth] viewport. Set to `0.0` to disable growth.
  final double fluidTypographyRange;

  /// Whether adaptive widgets should perform structural breakpoint switches.
  bool get allowsStructuralAdaptation =>
      layoutPolicy == MagicLayoutPolicy.adaptive;

  /// Creates a matching [MagicScaleEngine].
  MagicScaleEngine createScaleEngine() {
    return MagicScaleEngine(
      designSize: designSize,
      minScaleFactor: minScaleFactor,
      maxScaleFactor: maxScaleFactor,
      sizingMode: sizingMode,
      fontScaleDamping: fontScaleDamping,
    );
  }

  /// Applies [minTextScale]/[maxTextScale] and [MagicTypographyPolicy.fixed]
  /// to an incoming [TextScaler].
  TextScaler resolveTextScaler(TextScaler scaler) {
    if (typographyPolicy == MagicTypographyPolicy.fixed) {
      return TextScaler.noScaling;
    }
    if (minTextScale == null && maxTextScale == null) return scaler;
    return scaler.clamp(
      minScaleFactor: minTextScale ?? 0.0,
      maxScaleFactor: maxTextScale ?? double.infinity,
    );
  }

  /// Returns a copy of this config with the given fields replaced.
  MagicAdaptiveConfig copyWith({
    Size? designSize,
    MagicSizingMode? sizingMode,
    MagicTypographyPolicy? typographyPolicy,
    MagicLayoutPolicy? layoutPolicy,
    MagicDebugMode? debugMode,
    BreakpointConfig? breakpoints,
    double? minScaleFactor,
    double? maxScaleFactor,
    double? fontScaleDamping,
    double? minTextScale,
    double? maxTextScale,
    double? fluidTypographyMinWidth,
    double? fluidTypographyMaxWidth,
    double? fluidTypographyRange,
  }) {
    return MagicAdaptiveConfig(
      designSize: designSize ?? this.designSize,
      sizingMode: sizingMode ?? this.sizingMode,
      typographyPolicy: typographyPolicy ?? this.typographyPolicy,
      layoutPolicy: layoutPolicy ?? this.layoutPolicy,
      debugMode: debugMode ?? this.debugMode,
      breakpoints: breakpoints ?? this.breakpoints,
      minScaleFactor: minScaleFactor ?? this.minScaleFactor,
      maxScaleFactor: maxScaleFactor ?? this.maxScaleFactor,
      fontScaleDamping: fontScaleDamping ?? this.fontScaleDamping,
      minTextScale: minTextScale ?? this.minTextScale,
      maxTextScale: maxTextScale ?? this.maxTextScale,
      fluidTypographyMinWidth:
          fluidTypographyMinWidth ?? this.fluidTypographyMinWidth,
      fluidTypographyMaxWidth:
          fluidTypographyMaxWidth ?? this.fluidTypographyMaxWidth,
      fluidTypographyRange: fluidTypographyRange ?? this.fluidTypographyRange,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MagicAdaptiveConfig &&
        other.designSize == designSize &&
        other.sizingMode == sizingMode &&
        other.typographyPolicy == typographyPolicy &&
        other.layoutPolicy == layoutPolicy &&
        other.debugMode == debugMode &&
        other.breakpoints == breakpoints &&
        other.minScaleFactor == minScaleFactor &&
        other.maxScaleFactor == maxScaleFactor &&
        other.fontScaleDamping == fontScaleDamping &&
        other.minTextScale == minTextScale &&
        other.maxTextScale == maxTextScale &&
        other.fluidTypographyMinWidth == fluidTypographyMinWidth &&
        other.fluidTypographyMaxWidth == fluidTypographyMaxWidth &&
        other.fluidTypographyRange == fluidTypographyRange;
  }

  @override
  int get hashCode => Object.hashAll([
        designSize,
        sizingMode,
        typographyPolicy,
        layoutPolicy,
        debugMode,
        breakpoints,
        minScaleFactor,
        maxScaleFactor,
        fontScaleDamping,
        minTextScale,
        maxTextScale,
        fluidTypographyMinWidth,
        fluidTypographyMaxWidth,
        fluidTypographyRange,
      ]);
}
