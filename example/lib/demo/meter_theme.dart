import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Creates the Meter Home Energy Hub theme.
///
/// Uses [MagicPreset.modernFintech] with an amber/orange seed that evokes
/// energy and warmth, plus an energy-green secondary.
ThemeData meterTheme({
  required Brightness brightness,
  String? fontFamily = 'Plus Jakarta Sans',
}) {
  return MagicThemeFactory.createTheme(
    preset: MagicPreset.modernFintech,
    brightness: brightness,
    seedColor: const Color(0xFFF97316),
    secondarySeed: const Color(0xFF22C55E),
    fontFamily: fontFamily,
    tokens: (t) => t.copyWith(
      radiusLarge: 20,
      radiusMedium: 14,
      radiusSmall: 8,
      shadowOpacity: 0.06,
      shadowBlur: 20,
      shadowOffsetY: 4,
      outlined: false,
    ),
  );
}
