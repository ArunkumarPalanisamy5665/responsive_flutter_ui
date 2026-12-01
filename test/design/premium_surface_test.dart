import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Locks in the surface treatment that separates a premium layout from a
/// default Material 3 one.
///
/// The defining trait is *separation*: the page sits a shade darker than the
/// cards, and a card is lifted either by a hairline border or by a shadow —
/// never by both, and never by neither. Material's own light scheme paints the
/// page and the card the same colour, which is why an untreated M3 dashboard
/// reads as flat and unfinished.
void main() {
  ThemeData themeFor(MagicPreset preset, Brightness brightness) =>
      MagicThemeFactory.createTheme(preset: preset, brightness: brightness);

  group('surfaces separate from the page', () {
    for (final preset in MagicPreset.values) {
      for (final brightness in Brightness.values) {
        test('${preset.name} / ${brightness.name}', () {
          final theme = themeFor(preset, brightness);
          final scheme = theme.colorScheme;

          expect(
            theme.scaffoldBackgroundColor,
            scheme.surface,
            reason: 'the page should paint the surface role',
          );

          final cardColor = theme.cardTheme.color;
          expect(cardColor, isNotNull,
              reason: 'a null card colour falls back to the Material default '
                  'and loses the preset separation');

          // A card must be distinguishable from the page by at least one
          // device: a different fill, a hairline, or a shadow. Which one is
          // the preset's choice; having none of them is not.
          final tokens = theme.magicTokens;
          final shape = theme.cardTheme.shape as RoundedRectangleBorder;
          final separated = cardColor != theme.scaffoldBackgroundColor ||
              (shape.side.style != BorderStyle.none && shape.side.width > 0) ||
              (theme.cardTheme.elevation ?? 0) > 0;

          expect(
            separated,
            isTrue,
            reason: '${preset.name}/${brightness.name} paints its cards the '
                'same colour as the page with no border and no shadow, so '
                'they are invisible. outlined=${tokens.outlined}, '
                'elevation=${theme.cardTheme.elevation}',
          );
        });
      }
    }
  });

  group('a card is lifted by exactly one device', () {
    for (final preset in MagicPreset.values) {
      test('${preset.name} uses a border or a shadow, never both', () {
        final theme = themeFor(preset, Brightness.light);
        final tokens = theme.magicTokens;
        final shape = theme.cardTheme.shape as RoundedRectangleBorder;

        final hasBorder =
            shape.side.style != BorderStyle.none && shape.side.width > 0;
        final hasElevation = (theme.cardTheme.elevation ?? 0) > 0;

        expect(
          hasBorder && hasElevation,
          isFalse,
          reason: '${preset.name} carries a hairline *and* a drop shadow; '
              'that combination is what makes a card look cluttered',
        );
        expect(
          hasBorder || hasElevation,
          isTrue,
          reason: '${preset.name} has neither a border nor elevation, so its '
              'cards cannot be distinguished from the page',
        );
        expect(hasBorder, tokens.outlined,
            reason: 'the border must follow the outlined token');
      });
    }
  });

  testWidgets('AdaptiveCard renders the preset hairline', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: themeFor(MagicPreset.premiumSaaS, Brightness.light),
        home: MagicAdaptiveApp(
          child: const Scaffold(
            body: AdaptiveCard(child: Text('x')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final card = tester.widget<Card>(find.byType(Card));
    final shape = card.shape as RoundedRectangleBorder;

    expect(card.elevation, 0.0,
        reason: 'an outlined preset must not raise its cards');
    expect(shape.side.width, greaterThan(0),
        reason: 'AdaptiveCard built its own shape and dropped the hairline '
            'the theme specified');
  });

  testWidgets('AdaptiveContainer clamps to the preset measure', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1920, 1080);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: themeFor(MagicPreset.premiumSaaS, Brightness.light),
        home: MagicAdaptiveApp(
          child: const Scaffold(
            body: AdaptiveContainer(child: SizedBox.expand()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // premiumSaaS sets contentMaxWidth to 1280; the 1920dp viewport must not
    // let text run the full width of the display.
    final width = tester.getSize(find.byType(SizedBox).first).width;
    expect(width, lessThanOrEqualTo(1280.0));
    expect(width, greaterThan(1000.0),
        reason: 'clamped far below the token, so the measure is not being '
            'read from the preset at all');
  });
}
