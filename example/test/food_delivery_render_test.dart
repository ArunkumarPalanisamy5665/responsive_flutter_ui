@Tags(<String>['screenshots'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/demo/food_delivery_demo.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(() async => loadTestFonts());

  Future<void> capture(
    WidgetTester tester,
    Widget screen,
    String fileName, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: foodDeliveryTheme(),
        builder: MagicAdaptive.builder(),
        home: screen,
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/$fileName'),
    );
  }

  testWidgets('render FoodHomeScreen', (tester) async {
    await capture(tester, const FoodHomeScreen(), 'food_demo_home.png');
  });

  testWidgets('render FoodHomeScreen tablet', (tester) async {
    await capture(
      tester,
      const FoodHomeScreen(),
      'food_demo_home_tablet.png',
      size: const Size(768, 1024),
    );
  });

  testWidgets('render FoodHomeScreen desktop', (tester) async {
    await capture(
      tester,
      const FoodHomeScreen(),
      'food_demo_home_desktop.png',
      size: const Size(1440, 900),
    );
  });

  testWidgets('render FoodDetailScreen', (tester) async {
    await capture(tester, const FoodDetailScreen(), 'food_demo_detail.png');
  });

  testWidgets('render FoodCartScreen', (tester) async {
    await capture(tester, const FoodCartScreen(), 'food_demo_cart.png');
  });
}
