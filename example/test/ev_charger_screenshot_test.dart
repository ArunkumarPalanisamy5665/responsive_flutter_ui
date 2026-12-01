import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/demo/ev_charger_demo.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(() async => loadTestFonts());

  Future<void> capture(
    WidgetTester tester,
    String fileName, {
    required Size size,
    required Brightness brightness,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: evChargerTheme(
          brightness: brightness,
          fontFamily: 'Plus Jakarta Sans',
        ),
        builder: MagicAdaptive.builder(),
        home: EvChargerStationScreen(isDark: brightness == Brightness.dark),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/ev_charger/$fileName'),
    );
  }

  testWidgets('ev charger mobile light', (tester) async {
    await capture(
      tester,
      'ev_charger_mobile_light.png',
      size: const Size(390, 844),
      brightness: Brightness.light,
    );
  });

  testWidgets('ev charger mobile dark', (tester) async {
    await capture(
      tester,
      'ev_charger_mobile_dark.png',
      size: const Size(390, 844),
      brightness: Brightness.dark,
    );
  });

  testWidgets('ev charger desktop light', (tester) async {
    await capture(
      tester,
      'ev_charger_desktop_light.png',
      size: const Size(1280, 900),
      brightness: Brightness.light,
    );
  });

  testWidgets('ev charger desktop dark', (tester) async {
    await capture(
      tester,
      'ev_charger_desktop_dark.png',
      size: const Size(1280, 900),
      brightness: Brightness.dark,
    );
  });
}
