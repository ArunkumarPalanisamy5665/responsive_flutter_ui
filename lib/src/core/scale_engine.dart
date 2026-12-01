import 'package:flutter/widgets.dart';

/// Strategy for calculating scaling factors.
enum MagicSizingMode {
  /// Proportional scaling, clamped between [MagicScaleEngine.minScaleFactor]
  /// and [MagicScaleEngine.maxScaleFactor]. This is the recommended default:
  /// it adapts to the viewport without letting layouts balloon on desktop.
  smart,

  /// Raw proportional scaling with no factor clamp. Values grow linearly with
  /// the viewport, reproducing classic "design-size" scaling.
  ///
  /// Use with care on desktop and web: at 4K this produces very large values.
  /// Prefer [smart] unless you specifically need unbounded proportionality.
  fluid,

  /// Scaling disabled. Every value is returned unchanged.
  fixed,
}

/// Core engine that performs bounded scale computations.
///
/// The engine is pure geometry: it answers "how much bigger or smaller should
/// this value be on this viewport?". It deliberately knows nothing about
/// [TextScaler].
///
/// ## Why font sizes are not pre-multiplied by the system text scale
///
/// Flutter already applies the user's accessibility text scale when it paints
/// text: `RenderParagraph` multiplies the resolved `fontSize` by the ambient
/// [TextScaler]. If a sizing helper also baked that factor into `fontSize`,
/// the scale would be applied twice — a user asking for 2x text would get 4x.
///
/// So [scaleFont] returns a *geometric* font size only, and the framework
/// applies the user's preference on top of it exactly once. To bound how far
/// accessibility scaling may stretch a layout, clamp the [TextScaler] itself
/// via `MagicAdaptiveConfig.minTextScale` and `MagicAdaptiveConfig.maxTextScale`.
@immutable
class MagicScaleEngine {
  const MagicScaleEngine({
    this.designSize = const Size(390, 844),
    this.minScaleFactor = 0.8,
    this.maxScaleFactor = 1.35,
    this.sizingMode = MagicSizingMode.smart,
    this.fontScaleDamping = 0.6,
  })  : assert(minScaleFactor > 0, 'minScaleFactor must be greater than zero.'),
        assert(
          maxScaleFactor >= minScaleFactor,
          'maxScaleFactor must be greater than or equal to minScaleFactor.',
        ),
        assert(
          fontScaleDamping >= 0.0 && fontScaleDamping <= 1.0,
          'fontScaleDamping must be between 0.0 and 1.0.',
        );

  /// The viewport the UI was designed against.
  final Size designSize;

  /// Lower bound for the proportional factor in [MagicSizingMode.smart].
  final double minScaleFactor;

  /// Upper bound for the proportional factor in [MagicSizingMode.smart].
  final double maxScaleFactor;

  /// How scaling factors are derived from the viewport.
  final MagicSizingMode sizingMode;

  /// How strongly viewport scaling is applied to typography, from `0.0`
  /// (font sizes never change with viewport) to `1.0` (fonts scale exactly
  /// like box dimensions).
  ///
  /// Defaults to `0.6`, because text that scales as fast as its container
  /// tends to look oversized on large screens.
  final double fontScaleDamping;

  /// Calculates the horizontal scale ratio for the active viewport width.
  double widthFactor(double viewportWidth) =>
      _factor(viewportWidth, designSize.width);

  /// Calculates the vertical scale ratio for the active viewport height.
  double heightFactor(double viewportHeight) =>
      _factor(viewportHeight, designSize.height);

  /// The damped factor used for typography, derived from [widthFactor].
  double fontFactor(double viewportWidth) {
    if (sizingMode == MagicSizingMode.fixed) return 1.0;
    final factor = widthFactor(viewportWidth);
    return 1.0 + (factor - 1.0) * fontScaleDamping;
  }

  double _factor(double extent, double designExtent) {
    if (sizingMode == MagicSizingMode.fixed) return 1.0;
    if (!extent.isFinite || extent <= 0 || designExtent <= 0) return 1.0;

    final raw = extent / designExtent;
    if (sizingMode == MagicSizingMode.fluid) return raw;
    return raw.clamp(minScaleFactor, maxScaleFactor);
  }

  /// Scales [base] by [factor], optionally clamped to [min] and [max].
  ///
  /// Returns [base] unchanged when [sizingMode] is [MagicSizingMode.fixed].
  /// If [min] and [max] are supplied in the wrong order they are swapped
  /// rather than throwing.
  double scale({
    required double base,
    required double factor,
    double? min,
    double? max,
  }) {
    if (sizingMode == MagicSizingMode.fixed) return base;

    final target = base * factor;
    if (min == null && max == null) return target;

    final lower = min ?? double.negativeInfinity;
    final upper = max ?? double.infinity;
    if (lower > upper) return target.clamp(upper, lower);
    return target.clamp(lower, upper);
  }

  /// Scales a font size geometrically for the given viewport width.
  ///
  /// The returned value does **not** include the user's accessibility text
  /// scale — Flutter applies that when the text is laid out. See the class
  /// documentation for why.
  double scaleFont({
    required double baseSize,
    required double viewportWidth,
    double? min,
    double? max,
  }) {
    if (sizingMode == MagicSizingMode.fixed) return baseSize;
    return scale(
      base: baseSize,
      factor: fontFactor(viewportWidth),
      min: min,
      max: max,
    );
  }

  /// Returns a copy of this engine with the given fields replaced.
  MagicScaleEngine copyWith({
    Size? designSize,
    double? minScaleFactor,
    double? maxScaleFactor,
    MagicSizingMode? sizingMode,
    double? fontScaleDamping,
  }) {
    return MagicScaleEngine(
      designSize: designSize ?? this.designSize,
      minScaleFactor: minScaleFactor ?? this.minScaleFactor,
      maxScaleFactor: maxScaleFactor ?? this.maxScaleFactor,
      sizingMode: sizingMode ?? this.sizingMode,
      fontScaleDamping: fontScaleDamping ?? this.fontScaleDamping,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MagicScaleEngine &&
        other.designSize == designSize &&
        other.minScaleFactor == minScaleFactor &&
        other.maxScaleFactor == maxScaleFactor &&
        other.sizingMode == sizingMode &&
        other.fontScaleDamping == fontScaleDamping;
  }

  @override
  int get hashCode => Object.hash(
        designSize,
        minScaleFactor,
        maxScaleFactor,
        sizingMode,
        fontScaleDamping,
      );
}
