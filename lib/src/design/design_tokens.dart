import 'package:flutter/material.dart';

/// Design tokens exposed via Flutter's [ThemeExtension].
///
/// These describe the *geometry and weight* of a design language — radii,
/// spacing rhythm, border hairlines, shadow softness and content measure.
/// Colour is deliberately absent: that belongs to [ColorScheme], and
/// duplicating it here would create two sources of truth that drift.
///
/// Every field has a sensible default, so a brand can override one value
/// without restating the whole set:
///
/// ```dart
/// MagicThemeFactory.createTheme(
///   preset: MagicPreset.premiumSaaS,
///   brightness: Brightness.light,
///   tokens: (t) => t.copyWith(radiusLarge: 20, contentMaxWidth: 1200),
/// );
/// ```
@immutable
class MagicDesignTokens extends ThemeExtension<MagicDesignTokens> {
  const MagicDesignTokens({
    required this.radiusSmall,
    required this.radiusMedium,
    required this.radiusLarge,
    required this.spaceSmall,
    required this.spaceMedium,
    required this.spaceLarge,
    required this.spaceXLarge,
    required this.cardElevation,
    this.borderWidth = 1.0,
    this.outlined = true,
    this.shadowOpacity = 0.04,
    this.shadowBlur = 12.0,
    this.shadowOffsetY = 2.0,
    this.contentMaxWidth = 1200.0,
    this.controlHeight = 44.0,
    this.fastDuration = const Duration(milliseconds: 120),
    this.normalDuration = const Duration(milliseconds: 220),
    this.slowDuration = const Duration(milliseconds: 350),
    this.defaultCurve = Curves.easeOutCubic,
    this.disabledOpacity = 0.42,
    this.hoverOpacity = 0.06,
    this.focusRingWidth = 2.0,
  });

  // --- Shape -------------------------------------------------------------

  final double radiusSmall;
  final double radiusMedium;
  final double radiusLarge;

  // --- Spacing rhythm ----------------------------------------------------

  final double spaceSmall;
  final double spaceMedium;
  final double spaceLarge;
  final double spaceXLarge;

  // --- Weight ------------------------------------------------------------

  /// Material elevation for cards and comparable raised surfaces.
  ///
  /// Premium presets keep this at or near zero and separate surfaces with
  /// [outlined] hairlines instead: a heavy drop shadow is the single most
  /// common reason an otherwise clean layout reads as dated.
  final double cardElevation;

  /// Hairline width for card, input and container borders.
  final double borderWidth;

  /// Whether surfaces are separated by a hairline border rather than a shadow.
  ///
  /// When true, [MagicThemeFactory] gives cards a `BorderSide` in
  /// `ColorScheme.outlineVariant` and drops their elevation to zero.
  final bool outlined;

  /// Opacity of the ambient shadow, as a fraction of the shadow colour.
  ///
  /// Kept very low by default. Restraint here is what separates a premium
  /// surface from a 2016-era Material card.
  final double shadowOpacity;

  /// Blur radius of the ambient shadow.
  final double shadowBlur;

  /// Vertical offset of the ambient shadow.
  final double shadowOffsetY;

  /// Two-layer ambient shadow inspired by modern web design systems
  /// (Tailwind / Shadcn UI): a crisp tight contact shadow paired with a soft
  /// diffused lift.
  List<BoxShadow> ambientShadow(Color shadowColor) {
    if (shadowOpacity <= 0) return const <BoxShadow>[];
    return <BoxShadow>[
      BoxShadow(
        color: shadowColor.withValues(alpha: shadowOpacity * 0.75),
        blurRadius: 3,
        offset: const Offset(0, 1),
      ),
      BoxShadow(
        color: shadowColor.withValues(alpha: shadowOpacity),
        blurRadius: shadowBlur,
        offset: Offset(0, shadowOffsetY),
      ),
    ];
  }

  /// Hairline border side using [borderWidth] and [color].
  BorderSide hairline(Color color) =>
      BorderSide(color: color, width: borderWidth);

  /// Convenience [BorderRadius] getters derived from the shape scale.
  BorderRadius get smallBorderRadius => BorderRadius.circular(radiusSmall);
  BorderRadius get mediumBorderRadius => BorderRadius.circular(radiusMedium);
  BorderRadius get largeBorderRadius => BorderRadius.circular(radiusLarge);
  BorderRadius get pillBorderRadius => BorderRadius.circular(999);

  /// Soft outer focus ring inspired by Shadcn UI and Fluent 2 keyboard focus.
  List<BoxShadow> focusRingShadow(Color color, {double alpha = 0.22}) =>
      <BoxShadow>[
        BoxShadow(
          color: color.withValues(alpha: alpha),
          blurRadius: 0,
          spreadRadius: focusRingWidth + 1.0,
        ),
      ];

  /// Elevated two-layer shadow reserved for floating surfaces (popovers,
  /// dropdowns, context menus, toasts, dialogs).
  List<BoxShadow> floatingShadow(Color shadowColor) => <BoxShadow>[
        BoxShadow(
          color: shadowColor.withValues(alpha: 0.06),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: shadowColor.withValues(alpha: 0.10),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];

  /// Ultra-subtle contact shadow for interactive controls (pills, switches).
  List<BoxShadow> subtleShadow(Color shadowColor) => <BoxShadow>[
        BoxShadow(
          color: shadowColor.withValues(alpha: 0.05),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ];

  // --- Measure -----------------------------------------------------------

  /// Maximum width readable content should occupy on wide viewports.
  ///
  /// Text lines that run the full width of a 27-inch monitor are painful to
  /// read. `AdaptiveContainer` and the dashboard layouts clamp to this.
  final double contentMaxWidth;

  /// Minimum height for interactive controls (buttons, inputs, list rows).
  ///
  /// Kept at or above 44dp, the smallest comfortable touch target.
  final double controlHeight;

  // --- Motion & Interaction States ---------------------------------------

  /// Micro-interaction duration (hover, press, focus ring).
  final Duration fastDuration;

  /// Standard state-transition duration (segmented pill, accordion, tabs).
  final Duration normalDuration;

  /// Deliberate layout or modal transition duration.
  final Duration slowDuration;

  /// Default easing curve for entrances and state changes.
  final Curve defaultCurve;

  /// Opacity applied to disabled controls.
  final double disabledOpacity;

  /// Overlay opacity applied on pointer hover.
  final double hoverOpacity;

  /// Stroke width of keyboard focus rings.
  final double focusRingWidth;

  /// The ambient shadow for a raised surface, derived from the shadow tokens.
  ///
  /// Returns an empty list when [outlined] is set, so a bordered design never
  /// also carries a shadow.
  List<BoxShadow> shadows(Color shadowColor) {
    if (outlined || shadowOpacity <= 0) return const <BoxShadow>[];
    return <BoxShadow>[
      BoxShadow(
        color: shadowColor.withValues(alpha: shadowOpacity),
        blurRadius: shadowBlur,
        offset: Offset(0, shadowOffsetY),
      ),
    ];
  }

  @override
  MagicDesignTokens copyWith({
    double? radiusSmall,
    double? radiusMedium,
    double? radiusLarge,
    double? spaceSmall,
    double? spaceMedium,
    double? spaceLarge,
    double? spaceXLarge,
    double? cardElevation,
    double? borderWidth,
    bool? outlined,
    double? shadowOpacity,
    double? shadowBlur,
    double? shadowOffsetY,
    double? contentMaxWidth,
    double? controlHeight,
    Duration? fastDuration,
    Duration? normalDuration,
    Duration? slowDuration,
    Curve? defaultCurve,
    double? disabledOpacity,
    double? hoverOpacity,
    double? focusRingWidth,
  }) {
    return MagicDesignTokens(
      radiusSmall: radiusSmall ?? this.radiusSmall,
      radiusMedium: radiusMedium ?? this.radiusMedium,
      radiusLarge: radiusLarge ?? this.radiusLarge,
      spaceSmall: spaceSmall ?? this.spaceSmall,
      spaceMedium: spaceMedium ?? this.spaceMedium,
      spaceLarge: spaceLarge ?? this.spaceLarge,
      spaceXLarge: spaceXLarge ?? this.spaceXLarge,
      cardElevation: cardElevation ?? this.cardElevation,
      borderWidth: borderWidth ?? this.borderWidth,
      outlined: outlined ?? this.outlined,
      shadowOpacity: shadowOpacity ?? this.shadowOpacity,
      shadowBlur: shadowBlur ?? this.shadowBlur,
      shadowOffsetY: shadowOffsetY ?? this.shadowOffsetY,
      contentMaxWidth: contentMaxWidth ?? this.contentMaxWidth,
      controlHeight: controlHeight ?? this.controlHeight,
      fastDuration: fastDuration ?? this.fastDuration,
      normalDuration: normalDuration ?? this.normalDuration,
      slowDuration: slowDuration ?? this.slowDuration,
      defaultCurve: defaultCurve ?? this.defaultCurve,
      disabledOpacity: disabledOpacity ?? this.disabledOpacity,
      hoverOpacity: hoverOpacity ?? this.hoverOpacity,
      focusRingWidth: focusRingWidth ?? this.focusRingWidth,
    );
  }

  @override
  MagicDesignTokens lerp(
    covariant ThemeExtension<MagicDesignTokens>? other,
    double t,
  ) {
    if (other is! MagicDesignTokens) return this;
    return MagicDesignTokens(
      radiusSmall: _lerp(radiusSmall, other.radiusSmall, t),
      radiusMedium: _lerp(radiusMedium, other.radiusMedium, t),
      radiusLarge: _lerp(radiusLarge, other.radiusLarge, t),
      spaceSmall: _lerp(spaceSmall, other.spaceSmall, t),
      spaceMedium: _lerp(spaceMedium, other.spaceMedium, t),
      spaceLarge: _lerp(spaceLarge, other.spaceLarge, t),
      spaceXLarge: _lerp(spaceXLarge, other.spaceXLarge, t),
      cardElevation: _lerp(cardElevation, other.cardElevation, t),
      borderWidth: _lerp(borderWidth, other.borderWidth, t),
      // A hairline cannot be half-present; switch at the midpoint.
      outlined: t < 0.5 ? outlined : other.outlined,
      shadowOpacity: _lerp(shadowOpacity, other.shadowOpacity, t),
      shadowBlur: _lerp(shadowBlur, other.shadowBlur, t),
      shadowOffsetY: _lerp(shadowOffsetY, other.shadowOffsetY, t),
      contentMaxWidth: _lerp(contentMaxWidth, other.contentMaxWidth, t),
      controlHeight: _lerp(controlHeight, other.controlHeight, t),
      fastDuration: t < 0.5 ? fastDuration : other.fastDuration,
      normalDuration: t < 0.5 ? normalDuration : other.normalDuration,
      slowDuration: t < 0.5 ? slowDuration : other.slowDuration,
      defaultCurve: t < 0.5 ? defaultCurve : other.defaultCurve,
      disabledOpacity: _lerp(disabledOpacity, other.disabledOpacity, t),
      hoverOpacity: _lerp(hoverOpacity, other.hoverOpacity, t),
      focusRingWidth: _lerp(focusRingWidth, other.focusRingWidth, t),
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MagicDesignTokens &&
        other.radiusSmall == radiusSmall &&
        other.radiusMedium == radiusMedium &&
        other.radiusLarge == radiusLarge &&
        other.spaceSmall == spaceSmall &&
        other.spaceMedium == spaceMedium &&
        other.spaceLarge == spaceLarge &&
        other.spaceXLarge == spaceXLarge &&
        other.cardElevation == cardElevation &&
        other.borderWidth == borderWidth &&
        other.outlined == outlined &&
        other.shadowOpacity == shadowOpacity &&
        other.shadowBlur == shadowBlur &&
        other.shadowOffsetY == shadowOffsetY &&
        other.contentMaxWidth == contentMaxWidth &&
        other.controlHeight == controlHeight &&
        other.fastDuration == fastDuration &&
        other.normalDuration == normalDuration &&
        other.slowDuration == slowDuration &&
        other.defaultCurve == defaultCurve &&
        other.disabledOpacity == disabledOpacity &&
        other.hoverOpacity == hoverOpacity &&
        other.focusRingWidth == focusRingWidth;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        radiusSmall,
        radiusMedium,
        radiusLarge,
        spaceSmall,
        spaceMedium,
        spaceLarge,
        spaceXLarge,
        cardElevation,
        borderWidth,
        outlined,
        shadowOpacity,
        shadowBlur,
        shadowOffsetY,
        contentMaxWidth,
        controlHeight,
        fastDuration,
        normalDuration,
        slowDuration,
        defaultCurve,
        disabledOpacity,
        hoverOpacity,
        focusRingWidth,
      ]);
}

/// Default tokens used when a [ThemeData] carries no [MagicDesignTokens].
const MagicDesignTokens kMagicDefaultTokens = MagicDesignTokens(
  radiusSmall: 6.0,
  radiusMedium: 8.0,
  radiusLarge: 12.0,
  spaceSmall: 6.0,
  spaceMedium: 14.0,
  spaceLarge: 20.0,
  spaceXLarge: 28.0,
  cardElevation: 0.0,
  controlHeight: 38.0,
);

/// Helper extension on [ThemeData] to easily grab [MagicDesignTokens].
extension MagicThemeExtension on ThemeData {
  MagicDesignTokens get magicTokens =>
      extension<MagicDesignTokens>() ?? kMagicDefaultTokens;
}
