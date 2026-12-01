import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fonts.dart';

import 'package:magic_adaptive_ui_example/gen_check/food_detail_screen.dart';

void main() {
  setUpAll(loadTestFonts);

  testWidgets('capture food detail mobile', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: fooddetailscreenTheme(Brightness.light, fontFamily: 'Roboto'),
        home: const FoodDetailScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/food_detail_mobile.png'),
    );
  });

  testWidgets('capture food detail desktop', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: fooddetailscreenTheme(Brightness.light, fontFamily: 'Roboto'),
        home: const FoodDetailScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/food_detail_desktop.png'),
    );
  });
}
