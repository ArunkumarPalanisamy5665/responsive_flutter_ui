import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import '../support/fonts.dart';
import 'package:magic_adaptive_ui_example/apps/fintech/fintech_app.dart';

void main() {
  setUpAll(loadTestFonts);

  testWidgets('capture full fintech app flow', (tester) async {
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

    // 1. Home
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/fintech_step1_home.png'),
    );

    // 2. Cards tab
    await tester.tap(find.text('Cards'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/fintech_step2_cards.png'),
    );

    // 3. Pay tab
    await tester.tap(find.text('Pay'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/fintech_step3_pay.png'),
    );

    // 4. Insights tab
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/fintech_step4_insights.png'),
    );

    // 5. Profile tab
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/fintech_step5_profile.png'),
    );
  });

  testWidgets('capture fintech tablet and desktop', (tester) async {
    // 6. Tablet (834x1112)
    tester.view.physicalSize = const Size(834, 1112);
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
      matchesGoldenFile('../screenshots/fintech_step6_tablet.png'),
    );

    // 7. Desktop Light (1440x900)
    tester.view.physicalSize = const Size(1440, 900);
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
      matchesGoldenFile('../screenshots/fintech_step7_desktop.png'),
    );

    // 8. Desktop Dark (1440x900)
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MagicThemeFactory.createTheme(
          preset: MagicPreset.modernFintech,
          brightness: Brightness.dark,
          fontFamily: 'Roboto',
        ),
        builder: MagicAdaptive.builder(),
        home: const FintechApp(),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/fintech_step8_dark.png'),
    );
  });
}

