import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui_example/gen_check/borderless_screen.dart';
import 'package:magic_adaptive_ui_example/gen_check/home_screen.dart';
import 'package:magic_adaptive_ui_example/gen_check/nested_screen.dart';

import 'support/fonts.dart';
import 'support/viewport_probe.dart';

void main() {
  setUpAll(loadTestFonts);

  final cases = <String, Widget Function()>{
    'HomeScreen (generated, premium light)': () => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: homescreenTheme(Brightness.light, fontFamily: 'Roboto'),
          home: const HomeScreen(),
        ),
    'BorderlessScreen (generated, modern dark)': () => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: borderlessscreenTheme(
            borderlessscreenBrightness,
            fontFamily: 'Roboto',
          ),
          home: const BorderlessScreen(),
        ),
    'NestedScreen (generated, nested desktop IR)': () => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: nestedscreenTheme(Brightness.light, fontFamily: 'Roboto'),
          home: const NestedScreen(),
        ),
  };

  for (final entry in cases.entries) {
    testWidgets('responsive sweep: ${entry.key}', (tester) async {
      final sweep = <ProbeResult>[
        for (final vp in kViewportMatrix)
          await probeViewport(tester, vp, entry.value),
        // Landscape on the sizes where rotation is realistic.
        await probeViewport(tester, kViewportMatrix[1].landscape, entry.value),
        await probeViewport(tester, kViewportMatrix[2].landscape, entry.value),
        // Accessibility text scaling.
        await probeViewport(
          tester,
          kViewportMatrix[0].scaled(1.3),
          entry.value,
        ),
        await probeViewport(
          tester,
          kViewportMatrix[1].scaled(1.5),
          entry.value,
        ),
      ];
      final bad = reportSweep(entry.key, sweep);
      expect(
        bad,
        isEmpty,
        reason: '${bad.length} viewport(s) failed:\n'
            '${bad.map((b) => '  $b').join('\n')}',
      );
    });
  }
}
