import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui_example/gen_check/home_screen.dart';

import '../support/fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  testWidgets('same generated screen at a desktop viewport', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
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
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/gen_desktop_1440.png'),
    );
  });
}
