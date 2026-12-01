import 'package:flutter/material.dart';
import 'fluid_text_theme.dart';

/// Semantic typographic scale roles for adaptive applications.
@immutable
class MagicTypographyTokens {
  /// Default stylish geometric sans-serif font family used across themes.
  ///
  /// Matches the `Plus Jakarta Sans` typeface bundled and registered in the
  /// package example and test suite, with graceful fallbacks via
  /// [defaultFontFallback].
  static const String defaultFontFamily = 'Plus Jakarta Sans';

  /// Graceful fallback chain when [defaultFontFamily] is not bundled.
  static const List<String> defaultFontFallback = <String>[
    'Poppins',
    'Inter',
    'SF Pro Text',
    'Roboto',
    'sans-serif',
  ];

  const MagicTypographyTokens({
    required this.displayLarge,
    required this.displayMedium,
    required this.displaySmall,
    required this.headlineLarge,
    required this.headlineMedium,
    required this.headlineSmall,
    required this.titleLarge,
    required this.titleMedium,
    required this.titleSmall,
    required this.bodyLarge,
    required this.bodyMedium,
    required this.bodySmall,
    required this.labelLarge,
    required this.labelMedium,
    required this.labelSmall,
  });

  /// The compact-viewport base type scale, in logical pixels.
  ///
  /// These are the sizes at [FluidTextTheme] progress `0` — that is, on a
  /// phone. Larger viewports grow them through [FluidTextTheme], which is the
  /// single place viewport interpolation happens.
  static const Map<String, double> baseSizes = <String, double>{
    'displayLarge': 44.0,
    'displayMedium': 36.0,
    'displaySmall': 28.0,
    'headlineLarge': 26.0,
    'headlineMedium': 22.0,
    'headlineSmall': 20.0,
    'titleLarge': 18.0,
    'titleMedium': 15.0,
    'titleSmall': 14.0,
    'bodyLarge': 15.0,
    'bodyMedium': 14.0,
    'bodySmall': 12.0,
    'labelLarge': 14.0,
    'labelMedium': 12.0,
    'labelSmall': 11.0,
  };

  /// Generates typography tokens sized for [viewportWidth].
  ///
  /// Interpolation is delegated to [FluidTextTheme], so this factory and the
  /// engine's runtime theme adaptation are guaranteed to agree. They used to be
  /// two independent implementations of the same idea and produced different
  /// sizes for the same viewport depending on which route an app took.
  ///
  /// The returned sizes deliberately exclude the user's accessibility text
  /// scale. Flutter applies the ambient [TextScaler] when it lays text out, so
  /// multiplying it in here would apply it twice — a user asking for 2x text
  /// would get 4x. To bound accessibility growth, clamp the scaler itself with
  /// `MagicAdaptiveConfig.maxTextScale`.
  factory MagicTypographyTokens.fromViewport({
    required double viewportWidth,
    String? fontFamily = defaultFontFamily,
    double minWidth = 360.0,
    double maxWidth = 1440.0,
    double range = 0.25,
  }) {
    TextStyle style(
      String role, {
      required FontWeight weight,
      double height = 1.3,
      double? letterSpacing,
    }) {
      final base = baseSizes[role]!;
      final multiplier = FluidTextTheme.multiplierFor(
        role: role,
        viewportWidth: viewportWidth,
        minWidth: minWidth,
        maxWidth: maxWidth,
        range: range,
      );
      return TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamily != null ? defaultFontFallback : null,
        fontSize: base * multiplier,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
      );
    }

    return MagicTypographyTokens(
      displayLarge: style(
        'displayLarge',
        weight: FontWeight.w700,
        height: 1.12,
        letterSpacing: -0.75,
      ),
      displayMedium: style(
        'displayMedium',
        weight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.5,
      ),
      displaySmall: style(
        'displaySmall',
        weight: FontWeight.w600,
        height: 1.18,
        letterSpacing: -0.35,
      ),
      headlineLarge: style(
        'headlineLarge',
        weight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.35,
      ),
      headlineMedium: style(
        'headlineMedium',
        weight: FontWeight.w700,
        height: 1.22,
        letterSpacing: -0.25,
      ),
      headlineSmall: style(
        'headlineSmall',
        weight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.2,
      ),
      titleLarge: style(
        'titleLarge',
        weight: FontWeight.w600,
        height: 1.28,
        letterSpacing: -0.15,
      ),
      titleMedium: style(
        'titleMedium',
        weight: FontWeight.w600,
        height: 1.32,
        letterSpacing: -0.1,
      ),
      titleSmall: style(
        'titleSmall',
        weight: FontWeight.w600,
        height: 1.35,
        letterSpacing: 0.0,
      ),
      bodyLarge: style(
        'bodyLarge',
        weight: FontWeight.w400,
        height: 1.48,
        letterSpacing: 0.0,
      ),
      bodyMedium: style(
        'bodyMedium',
        weight: FontWeight.w400,
        height: 1.45,
        letterSpacing: 0.0,
      ),
      bodySmall: style(
        'bodySmall',
        weight: FontWeight.w400,
        height: 1.4,
        letterSpacing: 0.1,
      ),
      labelLarge: style(
        'labelLarge',
        weight: FontWeight.w600,
        height: 1.25,
        letterSpacing: 0.0,
      ),
      labelMedium: style(
        'labelMedium',
        weight: FontWeight.w500,
        height: 1.25,
        letterSpacing: 0.1,
      ),
      labelSmall: style(
        'labelSmall',
        weight: FontWeight.w500,
        height: 1.2,
        letterSpacing: 0.2,
      ),
    );
  }

  final TextStyle displayLarge;
  final TextStyle displayMedium;
  final TextStyle displaySmall;
  final TextStyle headlineLarge;
  final TextStyle headlineMedium;
  final TextStyle headlineSmall;
  final TextStyle titleLarge;
  final TextStyle titleMedium;
  final TextStyle titleSmall;
  final TextStyle bodyLarge;
  final TextStyle bodyMedium;
  final TextStyle bodySmall;
  final TextStyle labelLarge;
  final TextStyle labelMedium;
  final TextStyle labelSmall;

  /// Converts tokens to a Material 3 [TextTheme].
  TextTheme toTextTheme() {
    return TextTheme(
      displayLarge: displayLarge,
      displayMedium: displayMedium,
      displaySmall: displaySmall,
      headlineLarge: headlineLarge,
      headlineMedium: headlineMedium,
      headlineSmall: headlineSmall,
      titleLarge: titleLarge,
      titleMedium: titleMedium,
      titleSmall: titleSmall,
      bodyLarge: bodyLarge,
      bodyMedium: bodyMedium,
      bodySmall: bodySmall,
      labelLarge: labelLarge,
      labelMedium: labelMedium,
      labelSmall: labelSmall,
    );
  }
}
