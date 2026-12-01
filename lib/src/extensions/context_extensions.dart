import 'package:flutter/material.dart';
import '../core/breakpoints.dart';
import '../core/config.dart';
import '../core/inherited_magic.dart';
import '../core/metrics.dart';
import '../core/scale_engine.dart';
import '../design/design_tokens.dart';

/// Ergonomic extensions on [BuildContext] for responsive UI queries.
///
/// Every member here reads an inherited widget, so a widget that uses them
/// rebuilds automatically when the window is resized, the device is rotated,
/// or the user changes their font size. This is why sizing helpers take a
/// [BuildContext]: a value computed without one cannot know when it is stale.
extension MagicContextExtensions on BuildContext {
  /// The active [MagicAdaptiveScope].
  ///
  /// Throws in debug builds if the app is not wrapped with the engine. Use
  /// [magicResolution] for a variant that degrades to [MediaQuery].
  MagicAdaptiveScope get magic => MagicAdaptiveScope.of(this);

  /// Responsive state for this context, falling back to [MediaQuery] when the
  /// app is not wrapped with the engine.
  ///
  /// Depends on every facet of the state. Prefer [magicFor] with a specific
  /// [MagicAspect] when only part of it is read, so the widget is not rebuilt
  /// on every frame of a window resize.
  MagicResolution get magicResolution => MagicAdaptiveScope.resolve(this);

  /// Responsive state scoped to a single [MagicAspect].
  MagicResolution magicFor(MagicAspect aspect) =>
      MagicAdaptiveScope.resolve(this, aspect: aspect);

  /// The active [MagicMetrics].
  MagicMetrics get magicMetrics => magicResolution.metrics;

  /// The active [MagicAdaptiveConfig].
  MagicAdaptiveConfig get magicConfig =>
      magicFor(MagicAspect.configuration).config;

  /// The active [MagicScaleEngine].
  MagicScaleEngine get magicScaleEngine =>
      magicFor(MagicAspect.configuration).scaleEngine;

  /// The active [BreakpointClass].
  ///
  /// Depends on the breakpoint aspect alone, so a widget that branches on
  /// device class is not rebuilt while the window is dragged within one
  /// breakpoint.
  BreakpointClass get breakpoint =>
      magicFor(MagicAspect.breakpoint).metrics.breakpoint;

  /// Viewport logical width.
  double get screenWidth => magicMetrics.width;

  /// Viewport logical height.
  double get screenHeight => magicMetrics.height;

  /// Shorthand for [screenWidth].
  double get width => screenWidth;

  /// Shorthand for [screenHeight].
  double get height => screenHeight;

  /// True if viewport width is classified as compact (< 600dp by default).
  bool get isCompact => breakpoint == BreakpointClass.compact;

  /// True if viewport width is classified as medium (`600 <= width < 1024dp` by default).
  bool get isMedium => breakpoint == BreakpointClass.medium;

  /// True if viewport width is classified as expanded (`1024 <= width < 1440dp` by default).
  bool get isExpanded => breakpoint == BreakpointClass.expanded;

  /// True if viewport width is classified as large (>= 1440dp by default).
  bool get isLarge => breakpoint == BreakpointClass.large;

  /// True if the device is classified as mobile (compact).
  bool get isMobile => isCompact;

  /// True if the device is classified as tablet (medium).
  bool get isTablet => isMedium;

  /// True if the device is classified as desktop or large screen.
  bool get isDesktop => isExpanded || isLarge;

  /// True if the soft keyboard is currently visible.
  bool get isKeyboardVisible =>
      magicFor(MagicAspect.viewInsets).metrics.isKeyboardVisible;

  /// The active viewport orientation, as reported by [MediaQuery].
  Orientation get orientation =>
      magicFor(MagicAspect.orientation).metrics.orientation;

  /// True when the viewport is landscape.
  bool get isLandscape => orientation == Orientation.landscape;

  /// True when the viewport is portrait.
  bool get isPortrait => orientation == Orientation.portrait;

  /// The design tokens attached to the active theme.
  MagicDesignTokensAccess get magicTokens => MagicDesignTokensAccess(this);

  /// Default responsive page padding: 16dp compact, 24dp medium, 32dp expanded.
  EdgeInsets get pagePadding => responsive<EdgeInsets>(
        mobile: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        tablet: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        desktop: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
      );

  // ---------------------------------------------------------------------------
  // Sizing
  // ---------------------------------------------------------------------------

  /// Scales a horizontal dimension for the active viewport.
  double w(double base, {double? min, double? max}) {
    final r = magicResolution;
    return r.scaleEngine.scale(
      base: base,
      factor: r.scaleEngine.widthFactor(r.metrics.width),
      min: min,
      max: max,
    );
  }

  /// Scales a vertical dimension for the active viewport.
  double h(double base, {double? min, double? max}) {
    final r = magicResolution;
    return r.scaleEngine.scale(
      base: base,
      factor: r.scaleEngine.heightFactor(r.metrics.height),
      min: min,
      max: max,
    );
  }

  /// Scales a font size for the active viewport.
  ///
  /// The result excludes the user's accessibility text scale, which Flutter
  /// applies when the text is laid out. Passing this to `TextStyle.fontSize`
  /// is correct; multiplying it by `textScaler` yourself would double-apply.
  double sp(double base, {double? min, double? max}) {
    final r = magicResolution;
    return r.scaleEngine.scaleFont(
      baseSize: base,
      viewportWidth: r.metrics.width,
      min: min,
      max: max,
    );
  }

  /// Scales a density-independent dimension with width bias. Alias for [w].
  double dp(double base, {double? min, double? max}) =>
      w(base, min: min, max: max);

  /// Scales a corner radius with width bias. Alias for [w].
  double r(double base, {double? min, double? max}) =>
      w(base, min: min, max: max);

  /// A fraction of the viewport width. `context.vw(0.5)` is half the width.
  double vw(double fraction) => screenWidth * fraction;

  /// A fraction of the viewport height.
  double vh(double fraction) => screenHeight * fraction;

  /// Percentage (`0`–`100`) of the viewport width. `context.wp(50)` is 50%.
  double wp(double percent) => screenWidth * (percent / 100.0);

  /// Percentage (`0`–`100`) of the viewport height.
  double hp(double percent) => screenHeight * (percent / 100.0);

  /// Deprecated alias retained for clarity; prefer [w].
  double scaleWidth(double base, {double? min, double? max}) =>
      w(base, min: min, max: max);

  /// Deprecated alias retained for clarity; prefer [h].
  double scaleHeight(double base, {double? min, double? max}) =>
      h(base, min: min, max: max);

  /// Deprecated alias retained for clarity; prefer [sp].
  double scaleFont(double base, {double? min, double? max}) =>
      sp(base, min: min, max: max);

  /// Uniform scaled padding on all sides.
  EdgeInsets padAll(double base) => EdgeInsets.all(w(base));

  /// Scaled symmetric padding.
  EdgeInsets padSymmetric({double horizontal = 0.0, double vertical = 0.0}) =>
      EdgeInsets.symmetric(
        horizontal: horizontal == 0.0 ? 0.0 : w(horizontal),
        vertical: vertical == 0.0 ? 0.0 : h(vertical),
      );

  // ---------------------------------------------------------------------------
  // Value selection
  // ---------------------------------------------------------------------------

  /// Selects a value based on breakpoint, with automatic fallbacks.
  ///
  /// Accepts either the Material naming ([compact], [medium], [expanded],
  /// [large]) or the colloquial naming ([mobile], [tablet], [desktop]).
  /// Missing tiers fall back to the next smaller one, so supplying only
  /// [mobile] is valid and yields that value everywhere.
  ///
  /// When [MagicLayoutPolicy.fixed] is active, the compact value is always
  /// returned.
  T responsive<T>({
    T? compact,
    T? medium,
    T? expanded,
    T? large,
    T? mobile,
    T? tablet,
    T? desktop,
  }) {
    final effectiveCompact = compact ?? mobile;
    final effectiveMedium = medium ?? tablet ?? effectiveCompact;
    final effectiveExpanded = expanded ?? desktop ?? effectiveMedium;
    final effectiveLarge = large ?? effectiveExpanded;

    assert(
      effectiveCompact != null,
      'responsive<T> requires at least a compact or mobile value.',
    );

    if (magicConfig.layoutPolicy == MagicLayoutPolicy.fixed) {
      return effectiveCompact!;
    }

    // Reads `breakpoint`, so the caller depends on the breakpoint aspect only.
    switch (breakpoint) {
      case BreakpointClass.compact:
        return effectiveCompact!;
      case BreakpointClass.medium:
        return effectiveMedium!;
      case BreakpointClass.expanded:
        return effectiveExpanded!;
      case BreakpointClass.large:
        return effectiveLarge!;
    }
  }

  /// Ergonomic shorthand selecting across [mobile], [tablet] and [desktop].
  T deviceValue<T>({
    required T mobile,
    T? tablet,
    T? desktop,
  }) =>
      responsive<T>(mobile: mobile, tablet: tablet, desktop: desktop);

  /// Selects a value using custom named width breakpoints (sorted ascending
  /// by minimum width), falling back to [fallback] below the smallest threshold.
  T namedBreakpoint<T>({
    required Map<double, T> thresholds,
    required T fallback,
  }) {
    final width = screenWidth;
    final keys = thresholds.keys.toList()..sort();
    T current = fallback;
    for (final k in keys) {
      if (width >= k) {
        current = thresholds[k] as T;
      } else {
        break;
      }
    }
    return current;
  }

  // ---------------------------------------------------------------------------
  // Typography quick access
  // ---------------------------------------------------------------------------

  /// These resolve against the ambient [TextTheme]. When the engine is
  /// installed via `MagicAdaptive.builder()` with
  /// [MagicTypographyPolicy.fluid], that theme has already been interpolated
  /// for the current viewport, so these are genuinely fluid.
  TextStyle? get fluidDisplayLarge => Theme.of(this).textTheme.displayLarge;
  TextStyle? get fluidDisplayMedium => Theme.of(this).textTheme.displayMedium;
  TextStyle? get fluidDisplaySmall => Theme.of(this).textTheme.displaySmall;
  TextStyle? get fluidHeadlineLarge => Theme.of(this).textTheme.headlineLarge;
  TextStyle? get fluidHeadlineMedium => Theme.of(this).textTheme.headlineMedium;
  TextStyle? get fluidHeadlineSmall => Theme.of(this).textTheme.headlineSmall;
  TextStyle? get fluidTitleLarge => Theme.of(this).textTheme.titleLarge;
  TextStyle? get fluidTitleMedium => Theme.of(this).textTheme.titleMedium;
  TextStyle? get fluidTitleSmall => Theme.of(this).textTheme.titleSmall;
  TextStyle? get fluidBodyLarge => Theme.of(this).textTheme.bodyLarge;
  TextStyle? get fluidBodyMedium => Theme.of(this).textTheme.bodyMedium;
  TextStyle? get fluidBodySmall => Theme.of(this).textTheme.bodySmall;
  TextStyle? get fluidLabelLarge => Theme.of(this).textTheme.labelLarge;
  TextStyle? get fluidLabelMedium => Theme.of(this).textTheme.labelMedium;
  TextStyle? get fluidLabelSmall => Theme.of(this).textTheme.labelSmall;
}

/// Lightweight accessor so `context.magicTokens.radiusLarge` reads naturally.
@immutable
class MagicDesignTokensAccess {
  const MagicDesignTokensAccess(this._context);

  final BuildContext _context;

  MagicDesignTokens get _tokens => Theme.of(_context).magicTokens;

  double get radiusSmall => _tokens.radiusSmall;
  double get radiusMedium => _tokens.radiusMedium;
  double get radiusLarge => _tokens.radiusLarge;
  double get spaceSmall => _tokens.spaceSmall;
  double get spaceMedium => _tokens.spaceMedium;
  double get spaceLarge => _tokens.spaceLarge;
  double get spaceXLarge => _tokens.spaceXLarge;
  double get cardElevation => _tokens.cardElevation;

  // --- Surface treatment -------------------------------------------------

  double get borderWidth => _tokens.borderWidth;
  bool get outlined => _tokens.outlined;
  double get shadowOpacity => _tokens.shadowOpacity;
  double get shadowBlur => _tokens.shadowBlur;
  double get shadowOffsetY => _tokens.shadowOffsetY;
  List<BoxShadow> ambientShadow(Color shadowColor) =>
      _tokens.ambientShadow(shadowColor);
  List<BoxShadow> focusRingShadow(Color color, {double alpha = 0.22}) =>
      _tokens.focusRingShadow(color, alpha: alpha);
  List<BoxShadow> floatingShadow(Color shadowColor) =>
      _tokens.floatingShadow(shadowColor);
  List<BoxShadow> subtleShadow(Color shadowColor) =>
      _tokens.subtleShadow(shadowColor);

  BorderRadius get smallBorderRadius => _tokens.smallBorderRadius;
  BorderRadius get mediumBorderRadius => _tokens.mediumBorderRadius;
  BorderRadius get largeBorderRadius => _tokens.largeBorderRadius;
  BorderRadius get pillBorderRadius => _tokens.pillBorderRadius;

  // --- Measure -----------------------------------------------------------

  double get contentMaxWidth => _tokens.contentMaxWidth;
  double get controlHeight => _tokens.controlHeight;

  // --- Motion & Interaction States ---------------------------------------

  Duration get fastDuration => _tokens.fastDuration;
  Duration get normalDuration => _tokens.normalDuration;
  Duration get slowDuration => _tokens.slowDuration;
  Curve get defaultCurve => _tokens.defaultCurve;
  double get disabledOpacity => _tokens.disabledOpacity;
  double get hoverOpacity => _tokens.hoverOpacity;
  double get focusRingWidth => _tokens.focusRingWidth;

  /// The ambient shadow for a raised surface under the active theme.
  ///
  /// Empty for an outlined preset, which separates surfaces with a hairline.
  List<BoxShadow> get shadows =>
      _tokens.shadows(Theme.of(_context).colorScheme.shadow);

  /// The hairline a bordered surface uses, or [BorderSide.none] when the
  /// active preset separates surfaces with elevation instead.
  BorderSide get hairline => _tokens.outlined
      ? BorderSide(
          color: Theme.of(_context).colorScheme.outlineVariant,
          width: _tokens.borderWidth,
        )
      : BorderSide.none;

  /// The full token set, for cases the named getters do not cover.
  MagicDesignTokens get raw => _tokens;
}
