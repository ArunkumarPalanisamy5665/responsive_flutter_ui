import 'package:flutter/material.dart';

/// Builds a viewport-responsive [TextTheme] from an existing one.
///
/// This is what makes "fluid typography" real: rather than imposing its own
/// font sizes, the resolver takes the app's own [TextTheme] and interpolates
/// each `fontSize` across a viewport range. Fonts, weights, colours, letter
/// spacing and every other property of the app's theme are preserved.
///
/// Display and headline roles grow faster than body and label roles. A heading
/// that looks right at 28pt on a phone wants to be considerably larger on a
/// 27-inch monitor, whereas body copy has an optimal reading size that barely
/// moves. Scaling everything by one factor is the usual reason "responsive
/// typography" ends up looking wrong on desktop.
///
/// The output does **not** include the user's accessibility text scale.
/// Flutter applies that when laying out text, so baking it in here would
/// double-apply it.
@immutable
class FluidTextTheme {
  const FluidTextTheme._();

  /// Relative growth weight per role, from `0.0` (never grows) to `1.0`
  /// (grows by the full configured range).
  static const Map<String, double> _roleWeights = <String, double>{
    'displayLarge': 1.0,
    'displayMedium': 1.0,
    'displaySmall': 0.95,
    'headlineLarge': 0.9,
    'headlineMedium': 0.85,
    'headlineSmall': 0.8,
    'titleLarge': 0.6,
    'titleMedium': 0.45,
    'titleSmall': 0.4,
    'bodyLarge': 0.3,
    'bodyMedium': 0.3,
    'bodySmall': 0.25,
    'labelLarge': 0.3,
    'labelMedium': 0.25,
    'labelSmall': 0.2,
  };

  /// The normalised position of [viewportWidth] within the fluid range.
  static double progress({
    required double viewportWidth,
    required double minWidth,
    required double maxWidth,
  }) {
    if (!viewportWidth.isFinite || maxWidth <= minWidth) return 0.0;
    return ((viewportWidth - minWidth) / (maxWidth - minWidth)).clamp(0.0, 1.0);
  }

  /// The multiplier applied to a single role at the given viewport width.
  static double multiplierFor({
    required String role,
    required double viewportWidth,
    required double minWidth,
    required double maxWidth,
    required double range,
  }) {
    final t = progress(
      viewportWidth: viewportWidth,
      minWidth: minWidth,
      maxWidth: maxWidth,
    );
    final weight = _roleWeights[role] ?? 0.3;
    return 1.0 + (range * weight * t);
  }

  /// Returns [base] with every `fontSize` interpolated for [viewportWidth].
  ///
  /// Styles that declare no `fontSize` are passed through untouched, so a
  /// theme that relies on Flutter's defaults keeps working.
  static TextTheme resolve({
    required TextTheme base,
    required double viewportWidth,
    double minWidth = 360.0,
    double maxWidth = 1440.0,
    double range = 0.25,
  }) {
    if (range <= 0.0 || !viewportWidth.isFinite) return base;

    TextStyle? apply(TextStyle? style, String role) {
      if (style == null) return null;
      final size = style.fontSize;
      if (size == null || size <= 0) return style;
      final multiplier = multiplierFor(
        role: role,
        viewportWidth: viewportWidth,
        minWidth: minWidth,
        maxWidth: maxWidth,
        range: range,
      );
      if (multiplier == 1.0) return style;
      return style.copyWith(fontSize: size * multiplier);
    }

    return TextTheme(
      displayLarge: apply(base.displayLarge, 'displayLarge'),
      displayMedium: apply(base.displayMedium, 'displayMedium'),
      displaySmall: apply(base.displaySmall, 'displaySmall'),
      headlineLarge: apply(base.headlineLarge, 'headlineLarge'),
      headlineMedium: apply(base.headlineMedium, 'headlineMedium'),
      headlineSmall: apply(base.headlineSmall, 'headlineSmall'),
      titleLarge: apply(base.titleLarge, 'titleLarge'),
      titleMedium: apply(base.titleMedium, 'titleMedium'),
      titleSmall: apply(base.titleSmall, 'titleSmall'),
      bodyLarge: apply(base.bodyLarge, 'bodyLarge'),
      bodyMedium: apply(base.bodyMedium, 'bodyMedium'),
      bodySmall: apply(base.bodySmall, 'bodySmall'),
      labelLarge: apply(base.labelLarge, 'labelLarge'),
      labelMedium: apply(base.labelMedium, 'labelMedium'),
      labelSmall: apply(base.labelSmall, 'labelSmall'),
    );
  }
}
