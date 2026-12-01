import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Overflow prevention must not cancel the reader's font-size preference.
///
/// The original implementation wrapped text in an unbounded
/// `FittedBox(fit: scaleDown)`. Inside a 120dp box it rendered text at the same
/// physical size whether the reader asked for 1x or 3x — the harder they pushed
/// the setting, the harder it scaled back. These tests assert that larger
/// settings now produce visibly larger text.
void main() {
  Future<Size> renderedSizeOf(
    WidgetTester tester,
    Widget child, {
    required double textScale,
    double boxWidth = 120,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          builder: MagicAdaptive.builder(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: boxWidth, child: child),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // getSize reports the pre-transform layout size, which a FittedBox then
    // scales. Going through localToGlobal at two corners yields the size as
    // actually painted, scale included — which is the only number a reader
    // experiences.
    final topLeft = tester.getTopLeft(find.byType(Text));
    final bottomRight = tester.getBottomRight(find.byType(Text));
    return Size(bottomRight.dx - topLeft.dx, bottomRight.dy - topLeft.dy);
  }

  group('AdaptiveText respects the reader', () {
    testWidgets('3x text renders substantially larger than 1x', (tester) async {
      const label = 'A fairly long label here';

      final small = await renderedSizeOf(
        tester,
        const AdaptiveText(label),
        textScale: 1.0,
      );
      final large = await renderedSizeOf(
        tester,
        const AdaptiveText(label),
        textScale: 3.0,
      );

      expect(
        large.height,
        greaterThan(small.height * 2),
        reason: 'a 3x setting must produce clearly larger glyphs; if these are '
            'equal the shrink is cancelling the accessibility preference',
      );
    });

    testWidgets('never shrinks below the configured floor', (tester) async {
      // A deliberately unfittable string: the floor must hold and the text
      // must ellipsise rather than scale away to nothing.
      const label = 'An extremely long label that cannot possibly fit at all';

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(390, 844)),
          child: MaterialApp(
            builder: MagicAdaptive.builder(),
            home: const Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 100,
                  child: AdaptiveText(label, minShrinkFactor: 0.85),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textWidth = tester.getSize(find.byType(Text)).width;
      // The child is laid out at most 100 / 0.85 ≈ 117.6 wide, so the scale
      // applied can be no smaller than 0.85.
      expect(textWidth, lessThanOrEqualTo(100 / 0.85 + 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('minShrinkFactor 1.0 disables shrinking entirely',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 100,
              child: AdaptiveText('long label here', minShrinkFactor: 1.0),
            ),
          ),
        ),
      );
      expect(find.byType(FittedBox), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Text.autoSize respects the reader', () {
    testWidgets('3x text renders larger than 1x', (tester) async {
      final small = await renderedSizeOf(
        tester,
        const Text('A fairly long label here').autoSize(),
        textScale: 1.0,
      );
      final large = await renderedSizeOf(
        tester,
        const Text('A fairly long label here').autoSize(),
        textScale: 3.0,
      );
      expect(large.height, greaterThan(small.height * 2));
    });
  });

  group('SmartOverflowGuard respects the reader', () {
    testWidgets('scaleDown honours its minScale floor', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(3.0),
          ),
          child: MaterialApp(
            builder: MagicAdaptive.builder(),
            home: const Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 100,
                  child: SmartOverflowGuard(
                    minScale: 0.85,
                    child: Text('A long piece of content here'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byType(Text)).width,
        lessThanOrEqualTo(100 / 0.85 + 0.5),
      );
    });
  });
}
