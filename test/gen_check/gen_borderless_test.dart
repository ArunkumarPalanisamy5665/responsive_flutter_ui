import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui_example/gen_check/borderless_screen.dart';

import '../support/fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  testWidgets('screen generated from a borderless reference renders', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: borderlessscreenTheme(
          borderlessscreenBrightness,
          fontFamily: 'Roboto',
        ),
        home: const BorderlessScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Chrome recovered from text layout, where colour found no cards at all.
    for (final s in <String>[
      'Overview',
      'Total revenue',
      'Active users',
      'Conversion',
      'Avg. session',
      'Catalog',
      'Reports',
      'Inbox',
      'Design',
    ]) {
      expect(find.text(s), findsWidgets, reason: 'missing: $s');
    }

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/gen_borderless.png'),
    );
  });
}
