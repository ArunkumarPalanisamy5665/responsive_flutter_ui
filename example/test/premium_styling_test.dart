import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/gen_check/borderless_screen.dart';
import 'package:magic_adaptive_ui_example/gen_check/home_screen.dart';

import 'support/fonts.dart';

Future<void> pump(
  WidgetTester tester,
  Widget app,
  Size size, {
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: app,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadTestFonts);

  group('measured palette', () {
    test('the dark reference keeps its own two-tone surface', () {
      final t = borderlessscreenTheme(borderlessscreenBrightness);
      expect(t.scaffoldBackgroundColor, const Color(0xFF121318));
      expect(t.colorScheme.surfaceContainerLowest, const Color(0xFF0D0E13));
      expect(t.cardTheme.color, const Color(0xFF0D0E13));
      // A card that matches its page is invisible; these must stay apart.
      expect(
        t.colorScheme.surfaceContainerLowest,
        isNot(t.scaffoldBackgroundColor),
      );
    });

    test('the reference brightness is the one it was designed in', () {
      expect(borderlessscreenBrightness, Brightness.dark);
      expect(homescreenBrightness, Brightness.light);
    });

    test('the opposite brightness falls back to the preset', () {
      // The measurement describes one design; it must not be forced onto the
      // other, which would produce a dark page with light-theme text.
      final flipped = borderlessscreenTheme(Brightness.light);
      expect(flipped.scaffoldBackgroundColor, isNot(const Color(0xFF121318)));
    });

    test('surfaces are separated by exactly one device', () {
      for (final t in <ThemeData>[
        homescreenTheme(homescreenBrightness),
        borderlessscreenTheme(borderlessscreenBrightness),
      ]) {
        final outlined = t.cardTheme.shape is RoundedRectangleBorder &&
            (t.cardTheme.shape! as RoundedRectangleBorder).side.width > 0;
        final elevated = (t.cardTheme.elevation ?? 0) > 0;
        expect(
          outlined ||
              elevated ||
              t.cardTheme.color != t.scaffoldBackgroundColor,
          isTrue,
          reason: 'cards have no border, no shadow and no distinct fill',
        );
        expect(
          outlined && elevated,
          isFalse,
          reason: 'a border and a shadow together reads as clutter',
        );
      }
    });
  });

  group('responsive typography', () {
    testWidgets('headings grow with the viewport, body copy barely moves', (
      tester,
    ) async {
      double? sizeOf(String text) {
        final f = find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(RichText),
        );
        for (final rt in tester.widgetList<RichText>(f)) {
          final span = rt.text;
          if (span is TextSpan && span.toPlainText() == text) {
            return span.style?.fontSize;
          }
        }
        return null;
      }

      Widget app() => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: homescreenTheme(homescreenBrightness, fontFamily: 'Roboto'),
            home: const HomeScreen(),
          );

      await pump(tester, app(), const Size(320, 568));
      final titleSmall = sizeOf('Overview');
      final bodySmall = sizeOf(
        'Performance across your workspace for the last 30 days.',
      );
      await pump(tester, app(), const Size(1920, 1080));
      final titleLarge = sizeOf('Overview');
      final bodyLarge = sizeOf(
        'Performance across your workspace for the last 30 days.',
      );

      expect(titleLarge! / titleSmall!, greaterThan(1.1));
      // Body copy has an optimal reading size; it must not track the heading.
      expect(bodyLarge! / bodySmall!, lessThan(titleLarge / titleSmall));
    });

    testWidgets('text scaling at 1.3x and 1.5x does not clip', (tester) async {
      for (final scale in <double>[1.3, 1.5]) {
        await pump(
          tester,
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: homescreenTheme(homescreenBrightness, fontFamily: 'Roboto'),
            home: const HomeScreen(),
          ),
          const Size(320, 568),
          textScale: scale,
        );
        expect(tester.takeException(), isNull, reason: 'clipped at ${scale}x');
      }
    });
  });

  group('navigation responsiveness', () {
    Widget app() => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: homescreenTheme(homescreenBrightness, fontFamily: 'Roboto'),
          home: const HomeScreen(),
        );

    testWidgets('phone gets a bottom bar', (tester) async {
      await pump(tester, app(), const Size(375, 812));
      expect(find.byType(NavigationBar), findsWidgets);
      expect(find.byType(NavigationRail), findsNothing);
    });

    testWidgets('tablet gets a rail', (tester) async {
      await pump(tester, app(), const Size(768, 1024));
      expect(find.byType(NavigationRail), findsWidgets);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('desktop drops the phone bar entirely', (tester) async {
      await pump(tester, app(), const Size(1920, 1080));
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Catalog'), findsWidgets);
    });
  });

  testWidgets('metric tiles carry the tone measured from their own chip', (
    tester,
  ) async {
    await pump(
      tester,
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: homescreenTheme(homescreenBrightness, fontFamily: 'Roboto'),
        home: const HomeScreen(),
      ),
      const Size(430, 932),
    );
    final cards = tester.widgetList<MagicStatCard>(find.byType(MagicStatCard));
    final byLabel = <String, MagicTone>{for (final c in cards) c.label: c.tone};
    expect(byLabel['Total revenue'], MagicTone.success);
    expect(byLabel['Active users'], MagicTone.info);
    expect(byLabel['Conversion'], MagicTone.warning);
    // Not all one tone, which is what an unmeasured default would give.
    expect(byLabel.values.toSet().length, greaterThan(1));
  });
}
