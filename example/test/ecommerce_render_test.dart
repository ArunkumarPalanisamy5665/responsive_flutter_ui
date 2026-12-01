@Tags(<String>['screenshots'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/demo/ecommerce_demo.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(() async => loadTestFonts());

  Future<void> capture(WidgetTester tester, String fileName, Size size) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ecommerceTheme(),
        builder: MagicAdaptive.builder(),
        home: const EcommerceStoreScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/$fileName'),
    );
  }

  testWidgets('render EcommerceStoreScreen mobile', (tester) async {
    await capture(tester, 'ecom_mobile.png', const Size(390, 844));
  });

  testWidgets('render EcommerceStoreScreen tablet', (tester) async {
    await capture(tester, 'ecom_tablet.png', const Size(768, 1024));
  });

  testWidgets('render EcommerceStoreScreen desktop', (tester) async {
    await capture(tester, 'ecom_desktop.png', const Size(1440, 900));
  });
}
