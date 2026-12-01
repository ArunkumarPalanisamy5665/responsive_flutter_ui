import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

Widget _wrap(Widget child) {
  return MagicAdaptiveApp(
    child: MaterialApp(
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('MagicCarousel', () {
    testWidgets('clamps active page when items shrink at runtime', (
      tester,
    ) async {
      List<Widget> makeItems(int count) => List<Widget>.generate(
            count,
            (i) => Container(
              key: ValueKey<int>(i),
              color: Colors.blue,
              child: Center(child: Text('Item $i')),
            ),
          );

      await tester.pumpWidget(
        _wrap(MagicCarousel(items: makeItems(4))),
      );

      // Navigate to the last page (index 3) via right arrow or drag.
      final pv = tester.widget<PageView>(find.byType(PageView));
      pv.controller!.jumpToPage(3);
      await tester.pumpAndSettle();

      // Shrink items from 4 to 2.
      await tester.pumpWidget(
        _wrap(MagicCarousel(items: makeItems(2))),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // Active dot indicator (width 18) must be visible on the last valid dot (index 1).
      final dots = tester
          .widgetList<AnimatedContainer>(
            find.descendant(
              of: find.byType(Row),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .toList();
      expect(dots.length, 2);
      expect(
        dots.any((d) => d.constraints?.minWidth == 18),
        isTrue,
      );
    });

    testWidgets(
        'updates PageController when viewportFraction changes at runtime',
        (tester) async {
      final items = List<Widget>.generate(
        3,
        (i) => Text('Slide $i'),
      );

      await tester.pumpWidget(
        _wrap(MagicCarousel(items: items, viewportFraction: 0.9)),
      );
      expect(
        tester
            .widget<PageView>(find.byType(PageView))
            .controller!
            .viewportFraction,
        0.9,
      );

      await tester.pumpWidget(
        _wrap(MagicCarousel(items: items, viewportFraction: 0.5)),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<PageView>(find.byType(PageView))
            .controller!
            .viewportFraction,
        0.5,
      );
    });
  });
}
