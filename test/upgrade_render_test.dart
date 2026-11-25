@Tags(<String>['screenshots'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fonts.dart';

import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/demo/basic_orders_screen.dart';

/// Renders the upgrade target so the engine's output can be compared with the
/// reference screenshot it was driven by.
///
/// The variant name is supplied by the harness (MAGIC_RENDER_TAG) so the same
/// test captures "before" and "after" without being edited between runs.
void main() {
  // Defaults to 'before' because the demo screen is committed in its
  // un-upgraded state; a plain `flutter test` therefore asserts that the
  // upgrade target still renders exactly as captured. The harness sets
  // MAGIC_RENDER_TAG=after when photographing an applied upgrade.
  final tag = Platform.environment['MAGIC_RENDER_TAG'] ?? 'before';

  setUpAll(() async => loadTestFonts());

  testWidgets('render BasicOrdersScreen', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MagicThemeFactory.createTheme(
          preset: MagicPreset.premiumSaaS,
          brightness: Brightness.light,
          fontFamily: 'Roboto',
        ),
        builder: MagicAdaptive.builder(),
        home: const BasicOrdersScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Pre-existing framework assertions are recorded rather than failing the
    // render: the point of the "before" capture is to photograph the screen
    // as it actually is, warts included. The count is the regression signal.
    final issues = <String>[];
    for (
      var e = tester.takeException();
      e != null;
      e = tester.takeException()
    ) {
      issues.add(e.toString().split('\n').first);
    }
    File('test/screenshots/upgrade_$tag.issues.txt')
        .writeAsStringSync('${issues.length}\n${issues.join('\n')}\n');

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/upgrade_$tag.png'),
    );
  });
}
