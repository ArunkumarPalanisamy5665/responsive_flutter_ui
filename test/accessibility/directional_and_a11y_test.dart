import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

void main() {
  testWidgets(
    'AdaptiveCard accentEdgeColor sits on the leading (right) edge in RTL',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: MGAdaptive.builder(),
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: Center(
                child: SizedBox(
                  width: 240,
                  child: MGCard(
                    accentEdgeColor: Colors.teal,
                    child: const Text('Card body'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final cardRect = tester.getRect(find.byType(MGCard));
      final bar = find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == Colors.teal,
      );
      expect(bar, findsOneWidget);
      final barRect = tester.getRect(bar);
      // In RTL, the leading edge is the right side of the card.
      expect(barRect.center.dx, greaterThan(cardRect.center.dx));
    },
  );
}
