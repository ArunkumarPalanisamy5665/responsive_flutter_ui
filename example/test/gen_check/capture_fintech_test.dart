import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import '../support/fonts.dart';

import 'package:magic_adaptive_ui_example/apps/fintech/fintech_app.dart';

void main() {
  setUpAll(loadTestFonts);

  testWidgets('capture fintech mobile', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MagicThemeFactory.createTheme(
          preset: MagicPreset.modernFintech,
          brightness: Brightness.light,
          fontFamily: 'Roboto',
        ),
        builder: MagicAdaptive.builder(),
        home: const FintechApp(),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/fintech_mobile.png'),
    );
  });

  testWidgets('capture fintech desktop', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MagicThemeFactory.createTheme(
          preset: MagicPreset.modernFintech,
          brightness: Brightness.light,
          fontFamily: 'Roboto',
        ),
        builder: MagicAdaptive.builder(),
        home: const FintechApp(),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/fintech_desktop.png'),
    );
  });
}
