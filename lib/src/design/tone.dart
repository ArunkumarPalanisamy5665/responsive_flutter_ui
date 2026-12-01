import 'package:flutter/material.dart';

/// Semantic status tones for badges, status tiles and inline indicators.
///
/// Material 3 ships roles for primary, secondary and error, but nothing for
/// "success" or "warning" — so every app invents its own greens and ambers,
/// usually by hardcoding a hex that breaks in dark mode. These tones are
/// defined once, in both brightnesses, and are contrast-checked in tests.
enum MagicTone { neutral, info, success, warning, danger, accent }

/// A background/foreground/border tuple for a [MagicTone].
@immutable
class MagicToneColors {
  const MagicToneColors({
    required this.background,
    required this.foreground,
    this.border,
  });

  /// Soft tinted fill.
  final Color background;

  /// Text and icon colour that meets WCAG AA against [background].
  final Color foreground;

  /// Subtle tinted hairline border for badges, banners, and status cards.
  final Color? border;
}

/// Resolves [MagicTone]s against the active [ColorScheme].
extension MagicToneResolver on MagicTone {
  /// The colour pair for this tone under [scheme].
  ///
  /// [info], [danger] and [accent] follow the scheme, so they re-tint
  /// automatically when a brand seed changes. [success] and [warning] carry
  /// fixed hues, because a brand's green should still read as "good" even
  /// when the brand itself is green.
  MagicToneColors resolve(ColorScheme scheme) {
    final isDark = scheme.brightness == Brightness.dark;
    switch (this) {
      case MagicTone.neutral:
        return MagicToneColors(
          background: scheme.surfaceContainerHighest,
          foreground: scheme.onSurfaceVariant,
          border: scheme.outlineVariant,
        );
      case MagicTone.info:
        return MagicToneColors(
          background: scheme.secondaryContainer,
          foreground: scheme.onSecondaryContainer,
          border: scheme.primary.withValues(alpha: isDark ? 0.30 : 0.18),
        );
      case MagicTone.accent:
        return MagicToneColors(
          background: scheme.primaryContainer,
          foreground: scheme.onPrimaryContainer,
          border: scheme.primary.withValues(alpha: isDark ? 0.35 : 0.22),
        );
      case MagicTone.danger:
        return MagicToneColors(
          background: scheme.errorContainer,
          foreground: scheme.onErrorContainer,
          border: scheme.error.withValues(alpha: isDark ? 0.38 : 0.25),
        );
      case MagicTone.success:
        return MagicToneColors(
          background:
              isDark ? const Color(0xFF0F2E1E) : const Color(0xFFDCFCE7),
          foreground:
              isDark ? const Color(0xFF6EE7B7) : const Color(0xFF14532D),
          border: isDark
              ? const Color(0xFF166534).withValues(alpha: 0.65)
              : const Color(0xFF86EFAC),
        );
      case MagicTone.warning:
        return MagicToneColors(
          background:
              isDark ? const Color(0xFF332308) : const Color(0xFFFEF3C7),
          foreground:
              isDark ? const Color(0xFFFCD34D) : const Color(0xFF78350F),
          border: isDark
              ? const Color(0xFF92400E).withValues(alpha: 0.65)
              : const Color(0xFFFDE68A),
        );
    }
  }
}
