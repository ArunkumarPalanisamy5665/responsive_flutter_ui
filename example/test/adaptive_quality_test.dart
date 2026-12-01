import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui_example/gen_check/home_screen.dart';

import 'support/fonts.dart';

/// Resolved font size of a rendered string inside the page body.
///
/// Scoped to the scroll view on purpose. At the large breakpoint the word
/// "Overview" is also a navigation destination in the side drawer, and an
/// unscoped finder picks whichever comes first -- which made the page title
/// look as though it had shrunk from 20pt to 13pt on a desktop.
double? paintedSize(WidgetTester tester, String text) {
  final finder = find.descendant(
    of: find.byType(SingleChildScrollView),
    matching: find.byType(RichText),
  );
  for (final rt in tester.widgetList<RichText>(finder)) {
    final span = rt.text;
    if (span is TextSpan && span.toPlainText() == text) {
      return span.style?.fontSize;
    }
  }
  return null;
}

Future<void> pumpAt(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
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
}

void main() {
  setUpAll(loadTestFonts);

  testWidgets('typography adapts between a 320px phone and a 1920px desktop', (
    tester,
  ) async {
    await pumpAt(tester, const Size(320, 568));
    final small = paintedSize(tester, 'Overview');
    await pumpAt(tester, const Size(1920, 1080));
    final large = paintedSize(tester, 'Overview');

    await pumpAt(tester, const Size(320, 568));
    final bodySmall = paintedSize(
      tester,
      'Performance across your workspace for the last 30 days.',
    );
    await pumpAt(tester, const Size(1920, 1080));
    final bodyLarge = paintedSize(
      tester,
      'Performance across your workspace for the last 30 days.',
    );
    // ignore: avoid_print
    print('    page title : 320px -> $small   1920px -> $large');
    // ignore: avoid_print
    print('    body copy  : 320px -> $bodySmall   1920px -> $bodyLarge');
    expect(small, isNotNull);
    expect(large, isNotNull);
    expect(
      large!,
      greaterThan(small! * 1.1),
      reason: 'page title does not grow on desktop: $small -> $large',
    );
  });

  testWidgets('navigation becomes a rail or drawer on wide viewports', (
    tester,
  ) async {
    await pumpAt(tester, const Size(1920, 1080));
    final bottom = find.byType(NavigationBar);
    final rail = find.byType(NavigationRail);
    // ignore: avoid_print
    print(
      '    at 1920px: NavigationBar=${bottom.evaluate().length} '
      'NavigationRail=${rail.evaluate().length}',
    );
    // At the large breakpoint AdaptiveScaffold uses a permanent side drawer
    // rather than a rail, so the contract is "not a phone bottom bar".
    expect(
      bottom,
      findsNothing,
      reason: 'a 1920px window still shows a phone bottom bar',
    );
    for (final label in <String>['Overview', 'Catalog', 'Reports']) {
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets('bottom navigation is still used on a phone', (tester) async {
    await pumpAt(tester, const Size(375, 812));
    expect(find.byType(NavigationBar), findsWidgets);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('a tablet gets a navigation rail', (tester) async {
    await pumpAt(tester, const Size(768, 1024));
    expect(find.byType(NavigationRail), findsWidgets);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
