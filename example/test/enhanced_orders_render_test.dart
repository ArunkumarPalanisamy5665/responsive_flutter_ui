@Tags(<String>['screenshots'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/demo/enhanced_orders_screen.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(() async => loadTestFonts());

  testWidgets('render EnhancedOrdersScreen mobile', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: EnhancedOrdersScreen.theme(),
        builder: MagicAdaptive.builder(),
        home: const EnhancedOrdersScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/enhanced_orders_mobile.png'),
    );
  });
}
