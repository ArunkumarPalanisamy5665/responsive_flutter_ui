import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

Widget _wrap(Widget body) => MagicAdaptiveApp(
      child: MaterialApp(
        home: Scaffold(body: body),
      ),
    );

void main() {
  group('AdaptiveButton(expand: true)', () {
    testWidgets('inside a Row does not throw unbounded width', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Row(
            children: <Widget>[
              AdaptiveButton(
                expand: true,
                onPressed: () {},
                child: const Text('RowBtn'),
              ),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('RowBtn'), findsOneWidget);
    });

    testWidgets('inside a normal bounded parent expands to full width',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 300,
            child: AdaptiveButton(
              expand: true,
              onPressed: () {},
              child: const Text('BoundedBtn'),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(AdaptiveButton)).width, 300.0);
    });

    testWidgets('inside AlertDialog content and actions', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AlertDialog(
            content: AdaptiveButton(
              expand: true,
              onPressed: () {},
              child: const Text('ContentBtn'),
            ),
            actions: <Widget>[
              AdaptiveButton(
                expand: true,
                onPressed: () {},
                child: const Text('ActionBtn'),
              ),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('ContentBtn'), findsOneWidget);
      expect(find.text('ActionBtn'), findsOneWidget);
    });

    testWidgets('inside IntrinsicWidth and IntrinsicHeight', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            children: <Widget>[
              IntrinsicWidth(
                child: AdaptiveButton(
                  expand: true,
                  onPressed: () {},
                  child: const Text('IWBtn'),
                ),
              ),
              IntrinsicHeight(
                child: AdaptiveButton(
                  expand: true,
                  onPressed: () {},
                  child: const Text('IHBtn'),
                ),
              ),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('IWBtn'), findsOneWidget);
      expect(find.text('IHBtn'), findsOneWidget);
    });
  });
}
