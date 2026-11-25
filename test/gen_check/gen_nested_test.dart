import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui_example/gen_check/nested_screen.dart';

import '../support/fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  testWidgets('nested desktop screen renders at its reference viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: nestedscreenTheme(Brightness.light, fontFamily: 'Roboto'),
        home: const NestedScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final s in <String>['Overview', 'Total revenue', 'Avg. session']) {
      expect(find.text(s), findsWidgets, reason: 'missing: $s');
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/gen_nested_1440.png'),
    );
  });

  testWidgets('the same nested screen collapses on a phone', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: nestedscreenTheme(Brightness.light, fontFamily: 'Roboto'),
        home: const NestedScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/gen_nested_390.png'),
    );
  });
}
