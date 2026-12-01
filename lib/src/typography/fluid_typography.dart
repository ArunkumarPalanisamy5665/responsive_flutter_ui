import 'package:flutter/material.dart';

/// Semantic role for [FluidText], mapping onto the Material 3 type scale.
enum FluidTextRole {
  displayLarge,
  displayMedium,
  displaySmall,
  headlineLarge,
  headlineMedium,
  headlineSmall,
  titleLarge,
  titleMedium,
  titleSmall,
  bodyLarge,
  bodyMedium,
  bodySmall,
  labelLarge,
  labelMedium,
  labelSmall,
}

/// Resolves a [FluidTextRole] against a [TextTheme].
extension FluidTextRoleX on FluidTextRole {
  /// The style this role maps to in [textTheme].
  TextStyle? resolve(TextTheme textTheme) {
    switch (this) {
      case FluidTextRole.displayLarge:
        return textTheme.displayLarge;
      case FluidTextRole.displayMedium:
        return textTheme.displayMedium;
      case FluidTextRole.displaySmall:
        return textTheme.displaySmall;
      case FluidTextRole.headlineLarge:
        return textTheme.headlineLarge;
      case FluidTextRole.headlineMedium:
        return textTheme.headlineMedium;
      case FluidTextRole.headlineSmall:
        return textTheme.headlineSmall;
      case FluidTextRole.titleLarge:
        return textTheme.titleLarge;
      case FluidTextRole.titleMedium:
        return textTheme.titleMedium;
      case FluidTextRole.titleSmall:
        return textTheme.titleSmall;
      case FluidTextRole.bodyLarge:
        return textTheme.bodyLarge;
      case FluidTextRole.bodyMedium:
        return textTheme.bodyMedium;
      case FluidTextRole.bodySmall:
        return textTheme.bodySmall;
      case FluidTextRole.labelLarge:
        return textTheme.labelLarge;
      case FluidTextRole.labelMedium:
        return textTheme.labelMedium;
      case FluidTextRole.labelSmall:
        return textTheme.labelSmall;
    }
  }
}

/// Text that renders at a viewport-appropriate size for its semantic role.
///
/// The size comes from the ambient [TextTheme]. When the app is set up with
/// `MagicAdaptive.builder()` and `MagicTypographyPolicy.fluid`, that theme has
/// already been interpolated for the current viewport, so the same
/// `FluidText(..., role: FluidTextRole.headlineMedium)` renders smaller on a
/// phone and larger on a desktop without any per-screen code.
///
/// The user's accessibility text scale is applied by Flutter on top of this,
/// exactly once.
class FluidText extends StatelessWidget {
  const FluidText(
    this.text, {
    super.key,
    this.role = FluidTextRole.bodyMedium,
    this.style,
    this.color,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap = true,
    this.semanticsLabel,
  });

  final String text;

  /// Which slot of the type scale this text occupies.
  final FluidTextRole role;

  /// Overrides merged on top of the resolved role style.
  final TextStyle? style;

  /// Convenience override for [TextStyle.color].
  final Color? color;

  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool softWrap;

  /// Alternative text for screen readers, e.g. an expanded abbreviation.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final baseStyle =
        role.resolve(Theme.of(context).textTheme) ?? const TextStyle();

    final merged = baseStyle.merge(style);
    final effective = color != null ? merged.copyWith(color: color) : merged;

    return Text(
      text,
      style: effective,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      semanticsLabel: semanticsLabel,
    );
  }
}
