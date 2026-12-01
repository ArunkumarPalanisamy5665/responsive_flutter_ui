import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui_example/gen_check/refine_subject.dart';

import '../support/fonts.dart';

/// Render harness for the offline refinement loop.
///
/// The loop writes a candidate screen to `lib/gen_check/refine_subject.dart`,
/// runs this test with `--update-goldens`, and reads back the PNG plus the
/// overflow count printed below. Keeping the harness in the example package
/// means the candidate is compiled and analysed exactly like any other screen,
/// so a candidate that does not build cannot be scored.
///
/// Viewport comes from the environment so one test serves every reference.
void main() {
  // Only runs when the refinement loop drives it. In an ordinary `flutter
  // test` the golden it writes has no stable subject to match -- the loop
  // restores whatever was in refine_subject.dart when it finishes -- so the
  // test would fail for a reason that says nothing about the project.
  final driving = Platform.environment.containsKey('MAGIC_REFINE_W');

  setUpAll(loadTestFonts);

  testWidgets('capture refinement candidate', (tester) async {
    final env = Platform.environment;
    final w = double.tryParse(env['MAGIC_REFINE_W'] ?? '') ?? 390;
    final h = double.tryParse(env['MAGIC_REFINE_H'] ?? '') ?? 844;
    final name = env['MAGIC_REFINE_OUT'] ?? 'refine_candidate';

    final overflows = <String>[];
    final others = <String>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final text = details.exceptionAsString();
      (text.contains('overflowed by') ? overflows : others).add(
        text.split('\n').first,
      );
    };

    tester.view.physicalSize = Size(w, h);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    try {
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: refinesubjectTheme(
            refinesubjectBrightness,
            fontFamily: 'Roboto',
          ),
          home: const RefineSubject(),
        ),
      );
      await tester.pumpAndSettle();
    } finally {
      FlutterError.onError = previous;
    }

    final pending = tester.takeException();
    if (pending != null) {
      final text = pending.toString().split('\n').first;
      (text.contains('overflowed by') ? overflows : others).add(text);
    }

    // Parsed by the refinement loop. Printed before the golden write so it is
    // still reported if the comparison itself fails.
    // ignore: avoid_print
    print(
      'MAGIC_REFINE_RESULT overflow=${overflows.length} '
      'errors=${others.length}',
    );
    for (final o in overflows) {
      // ignore: avoid_print
      print('MAGIC_REFINE_OVERFLOW $o');
    }
    for (final o in others) {
      // ignore: avoid_print
      print('MAGIC_REFINE_ERROR $o');
    }

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/$name.png'),
    );
  }, skip: !driving);
}
