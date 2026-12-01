import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// [MagicTone.success] and [MagicTone.warning] carry fixed hues rather than
/// scheme roles, because a brand's green should still read as "good" even
/// when the brand itself is green. Fixed hues are exactly the thing that
/// silently fails contrast in one brightness, so every tone pair is checked
/// in both.
void main() {
  double luminance(Color c) {
    double channel(double v) =>
        v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4) as double;
    return 0.2126 * channel(c.r) +
        0.7152 * channel(c.g) +
        0.0722 * channel(c.b);
  }

  double contrast(Color a, Color b) {
    final la = luminance(a);
    final lb = luminance(b);
    final hi = math.max(la, lb);
    final lo = math.min(la, lb);
    return (hi + 0.05) / (lo + 0.05);
  }

  group('every tone is legible on its own tint', () {
    for (final preset in MagicPreset.values) {
      for (final brightness in Brightness.values) {
        for (final tone in MagicTone.values) {
          test('${tone.name} in ${preset.name}/${brightness.name}', () {
            final scheme = MagicThemeFactory.createTheme(
              preset: preset,
              brightness: brightness,
            ).colorScheme;

            final colors = tone.resolve(scheme);
            final ratio = contrast(colors.foreground, colors.background);

            // Badge and delta text is small and often bold; AA for normal
            // text is the right bar, not the 3:1 large-text allowance.
            expect(
              ratio,
              greaterThanOrEqualTo(4.5),
              reason: '${tone.name} renders '
                  '${colors.foreground} on ${colors.background} '
                  '(${ratio.toStringAsFixed(2)}:1) in '
                  '${preset.name}/${brightness.name}; WCAG AA needs 4.5:1',
            );
          });
        }
      }
    }
  });

  testWidgets('a badge paints its tone, not the ambient text colour',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MagicThemeFactory.createTheme(
          preset: MagicPreset.premiumSaaS,
          brightness: Brightness.light,
        ),
        home: const MagicAdaptiveApp(
          child: Scaffold(
            body: Center(child: MagicBadge('Active', tone: MagicTone.success)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final text = tester.widget<Text>(find.text('Active'));
    expect(text.style?.color, isNotNull,
        reason: 'a null colour here falls back to the ambient DefaultTextStyle '
            'and loses the tone entirely');
  });
}
