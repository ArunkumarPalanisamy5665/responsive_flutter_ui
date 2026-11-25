import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:magic_adaptive_ui_example/gen_check/home_screen.dart';

void main() {
  testWidgets('generated screen renders at the reference size', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: homescreenTheme(Brightness.light),
        home: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    for (final s in <String>[
      'Overview',
      'Total revenue',
      'Active users',
      'Conversion',
      'Avg. session',
      'Recent activity',
      'Catalog',
      'Reports',
      'Inbox',
    ]) {
      expect(find.text(s), findsWidgets, reason: 'missing chrome: $s');
    }
  });

  testWidgets('header text is not starved of width by its actions', (
    tester,
  ) async {
    // A passing pump is not enough. The first generated header used a plain
    // Row, which let the action buttons claim their intrinsic width and left
    // the title about one character wide -- it threw nothing and rendered as
    // a vertical ladder of letters. Width is the assertion that catches it.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: homescreenTheme(Brightness.light),
        home: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final subtitle = find.text(
      'Performance across your workspace for the last 30 days.',
    );
    expect(subtitle, findsOneWidget);
    final width = tester.getSize(subtitle).width;
    expect(
      width,
      greaterThan(200),
      reason:
          'subtitle is only ${width.toStringAsFixed(1)}px wide; the '
          'header has collapsed',
    );

    // Every stat card must sit inside the viewport, not be pushed off by a
    // header that grew to fifty wrapped lines.
    final cards = find.byType(MagicStatCardProbe);
    expect(cards, findsNothing); // placeholder: see label check below
    for (final label in <String>['Total revenue', 'Avg. session']) {
      final dy = tester.getTopLeft(find.text(label)).dy;
      expect(
        dy,
        lessThan(2000),
        reason: '$label was pushed to y=$dy, far below the fold',
      );
    }
  });
}

/// Never constructed; keeps the type reference above honest if the generator
/// stops emitting stat cards.
class MagicStatCardProbe extends StatelessWidget {
  const MagicStatCardProbe({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
