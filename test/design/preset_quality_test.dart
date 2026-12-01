import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Guards two defects that only became visible when the example app was
/// actually rendered and looked at:
///
///  * navigation labels were near-invisible, because a `TextStyle` handed to a
///    component theme is used verbatim and a null colour does not pick up the
///    scheme's `onSurface`;
///  * the `minimal` preset, documented as near-monochrome, rendered teal
///    accents, because `ColorScheme.light` only replaces the roles it is
///    given and leaves the rest at the Material baseline.
void main() {
  ThemeData themeFor(MagicPreset preset, Brightness brightness) =>
      MagicThemeFactory.createTheme(preset: preset, brightness: brightness);

  /// WCAG 2.1 relative luminance.
  double luminance(Color c) {
    double channel(double v) =>
        v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4) as double;
    return 0.2126 * channel(c.r) +
        0.7152 * channel(c.g) +
        0.0722 * channel(c.b);
  }

  /// WCAG 2.1 contrast ratio, 1.0 (none) to 21.0 (black on white).
  double contrast(Color a, Color b) {
    final la = luminance(a);
    final lb = luminance(b);
    final hi = math.max(la, lb);
    final lo = math.min(la, lb);
    return (hi + 0.05) / (lo + 0.05);
  }

  group('text remains legible in every preset', () {
    for (final preset in MagicPreset.values) {
      for (final brightness in Brightness.values) {
        test('${preset.name} / ${brightness.name} meets WCAG AA', () {
          final theme = themeFor(preset, brightness);
          final scheme = theme.colorScheme;

          final pairs = <String, (Color, Color)>{
            'onSurface on surface': (scheme.onSurface, scheme.surface),
            'onPrimary on primary': (scheme.onPrimary, scheme.primary),
            'onSecondaryContainer on secondaryContainer': (
              scheme.onSecondaryContainer,
              scheme.secondaryContainer,
            ),
            'onSurfaceVariant on surface': (
              scheme.onSurfaceVariant,
              scheme.surface,
            ),
          };

          pairs.forEach((label, pair) {
            final ratio = contrast(pair.$1, pair.$2);
            expect(
              ratio,
              greaterThanOrEqualTo(4.5),
              reason: '$label is ${ratio.toStringAsFixed(2)}:1 in '
                  '${preset.name}/${brightness.name}; WCAG AA needs 4.5:1',
            );
          });
        });
      }
    }
  });

  group('component themes carry explicit colours', () {
    for (final preset in MagicPreset.values) {
      for (final brightness in Brightness.values) {
        test('${preset.name} / ${brightness.name} list and nav labels', () {
          final theme = themeFor(preset, brightness);
          final scheme = theme.colorScheme;

          final listTitle = theme.listTileTheme.titleTextStyle;
          expect(listTitle?.color, isNotNull,
              reason: 'a null colour here renders against whatever ambient '
                  'DefaultTextStyle applies, which is how the navigation '
                  'labels became unreadable');
          expect(contrast(listTitle!.color!, scheme.surface),
              greaterThanOrEqualTo(4.5));

          final railUnselected =
              theme.navigationRailTheme.unselectedLabelTextStyle;
          expect(railUnselected?.color, isNotNull);
          expect(contrast(railUnselected!.color!, scheme.surface),
              greaterThanOrEqualTo(4.5));
        });
      }
    }
  });

  group('presets are visually distinct', () {
    test('minimal is genuinely monochrome', () {
      for (final brightness in Brightness.values) {
        final scheme = themeFor(MagicPreset.minimal, brightness).colorScheme;
        for (final entry in <String, Color>{
          'primary': scheme.primary,
          'secondary': scheme.secondary,
          'tertiary': scheme.tertiary,
          'secondaryContainer': scheme.secondaryContainer,
        }.entries) {
          final c = entry.value;
          final spread = <double>[c.r, c.g, c.b];
          final range = spread.reduce(math.max) - spread.reduce(math.min);
          expect(
            range,
            lessThan(0.06),
            reason: '${entry.key} has visible chroma (channel spread '
                '${range.toStringAsFixed(3)}) in the minimal preset',
          );
        }
      }
    });

    test('each preset has its own radius and elevation identity', () {
      final signatures = <String>{};
      for (final preset in MagicPreset.values) {
        final tokens = themeFor(preset, Brightness.light).magicTokens;
        signatures.add('${tokens.radiusSmall}/${tokens.radiusMedium}/'
            '${tokens.radiusLarge}/${tokens.cardElevation}');
      }
      expect(signatures, hasLength(MagicPreset.values.length),
          reason: 'two presets share a shape signature and would look alike');
    });

    test('modern and minimal differ in both colour and shape', () {
      final modern = themeFor(MagicPreset.modern, Brightness.light);
      final minimal = themeFor(MagicPreset.minimal, Brightness.light);

      expect(modern.colorScheme.primary, isNot(minimal.colorScheme.primary));
      expect(modern.magicTokens.radiusLarge,
          isNot(minimal.magicTokens.radiusLarge));
      expect(modern.magicTokens.cardElevation,
          greaterThan(minimal.magicTokens.cardElevation));
    });
  });
}
