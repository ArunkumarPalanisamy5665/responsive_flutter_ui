import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fonts.dart';

import 'package:magic_adaptive_ui_example/gen_check/home_screen.dart';

void main() {
  setUpAll(loadTestFonts);

  testWidgets('capture generated screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: homescreenTheme(Brightness.light, fontFamily: 'Roboto'),
        home: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/gen_from_ocr.png'),
    );
  });
}
