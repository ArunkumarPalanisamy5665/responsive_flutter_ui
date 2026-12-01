import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

Widget _wrap(Widget child, {Size size = const Size(390, 844)}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: MaterialApp(
      theme: MGTheme.createTheme(
        preset: MGPreset.modern,
        brightness: Brightness.light,
      ),
      builder: MGAdaptive.builder(),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('MGListView & MGGridView', () {
    testWidgets('MGListView builds 10,000 items lazily with ScrollController', (
      tester,
    ) async {
      var built = 0;
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          MGListView.builder(
            controller: controller,
            padding: 16.p,
            itemCount: 10000,
            itemBuilder: (_, index) {
              built++;
              return SizedBox(height: 48, child: Text('Row $index'));
            },
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(built, lessThan(40));
      controller.jumpTo(500);
      await tester.pump();
      expect(controller.offset, 500);
    });

    testWidgets('MGListView handles loading, empty, and error states', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          MGListView(
            itemCount: 0,
            isLoading: true,
            itemBuilder: (_, __) => const SizedBox.shrink(),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          MGListView(
            itemCount: 0,
            emptyTitle: 'Nothing here',
            itemBuilder: (_, __) => const SizedBox.shrink(),
          ),
        ),
      );
      expect(find.text('Nothing here'), findsOneWidget);

      var retried = false;
      await tester.pumpWidget(
        _wrap(
          MGListView(
            itemCount: 0,
            errorText: 'Failed to load',
            onRetry: () => retried = true,
            itemBuilder: (_, __) => const SizedBox.shrink(),
          ),
        ),
      );
      expect(find.text('Failed to load'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(retried, isTrue);
    });

    testWidgets(
        'MGGridView.builder computes responsive columns and builds 10,000 items lazily',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var built = 0;
      await tester.pumpWidget(
        _wrap(
          MGGridView.builder(
            itemCount: 10000,
            minItemWidth: 180,
            maxItemWidth: 320,
            gap: 16,
            itemBuilder: (_, index) {
              built++;
              return Card(child: Center(child: Text('Item $index')));
            },
          ),
          size: const Size(1280, 800),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(built, lessThan(60));
      final grid = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, greaterThanOrEqualTo(4));
    });

    testWidgets(
        'Phase 3-4 .g, .i, MGContainer, MGText, and MGButton ergonomics',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              MGContainer(
                width: 120,
                height: 60,
                padding: 16.p,
                radius: 12,
                color: Colors.blue.shade50,
                child: const MGText('Welcome', fontSize: 24),
              ),
              12.g,
              Icon(Icons.star, size: 24.i),
              MGButton(text: 'Continue', onPressed: () {}),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Welcome'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });
  });
}
