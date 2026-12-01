import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui/testing.dart';

const List<String> _items = <String>['Alpha', 'Beta', 'Gamma'];

Widget _app({
  MasterDetailController<String>? controller,
  double? splitBreakpoint,
  ValueChanged<String?>? onChanged,
}) {
  return MaterialApp(
    home: Scaffold(
      body: AdaptiveMasterDetail<String>(
        controller: controller,
        splitBreakpoint: splitBreakpoint,
        onSelectionChanged: onChanged,
        detailTitle: (i) => i,
        master: (context, select) => ListView(
          children: <Widget>[
            for (final i in _items)
              ListTile(
                title: Text(i),
                onTap: () => select(i),
              ),
          ],
        ),
        detail: (context, item) => Center(child: Text('detail $item')),
        placeholder: (context) => const Center(child: Text('nothing picked')),
      ),
    ),
  );
}

void main() {
  group('stacked, phone width', () {
    testWidgets('shows only the list until something is picked',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('nothing picked'), findsNothing);
      expect(find.text('detail Alpha'), findsNothing);
    });

    testWidgets('picking pushes a detail page, and back returns',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = MasterDetailController<String>();
      await tester.pumpWidget(_app(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Beta'));
      await tester.pumpAndSettle();
      expect(find.text('detail Beta'), findsOneWidget);
      expect(controller.selected, 'Beta');

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('detail Beta'), findsNothing);
      expect(find.text('Alpha'), findsOneWidget);
      // Back clears the selection, so the list highlight stays honest.
      expect(controller.selected, isNull);
    });
  });

  group('split, desktop width', () {
    testWidgets('shows the placeholder before anything is picked',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('nothing picked'), findsOneWidget);
    });

    testWidgets('picking fills the detail pane without pushing a route',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Gamma'));
      await tester.pumpAndSettle();

      // Both panes visible at once: the list is still there.
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('detail Gamma'), findsOneWidget);
      // No route was pushed, so there is nothing to go back to.
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('a controller set from outside drives the detail',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = MasterDetailController<String>();
      await tester.pumpWidget(_app(controller: controller));
      await tester.pumpAndSettle();

      // This is the deep-link path: a route handler sets the selection.
      controller.selected = 'Beta';
      await tester.pumpAndSettle();
      expect(find.text('detail Beta'), findsOneWidget);
    });

    testWidgets('an initial selection shows immediately', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(
        controller: MasterDetailController<String>(initial: 'Gamma'),
      ));
      await tester.pumpAndSettle();
      expect(find.text('detail Gamma'), findsOneWidget);
    });
  });

  testWidgets('selection survives a resize from phone to desktop',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = MasterDetailController<String>(initial: 'Beta');
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(_app(controller: controller));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();

    expect(controller.selected, 'Beta');
    expect(find.text('detail Beta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the selection callback fires once per change', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final seen = <String?>[];
    await tester.pumpWidget(_app(onChanged: seen.add));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();

    expect(seen, <String?>['Alpha']);
  });

  test('the controller ignores a no-op assignment', () {
    final c = MasterDetailController<String>(initial: 'A');
    var notifications = 0;
    c.addListener(() => notifications++);
    c.selected = 'A';
    expect(notifications, 0);
    c.selected = 'B';
    expect(notifications, 1);
    c.clear();
    expect(notifications, 2);
    expect(c.hasSelection, isFalse);
  });

  // The widget's own responsive contract, checked with the package's
  // testing helper rather than by hand.
  testAdaptiveWidgets(
    'AdaptiveMasterDetail lays out cleanly',
    (tester, viewport) => _app(),
    viewports: AdaptiveViewports.all,
    textScales: const <double>[1.0, 1.5],
    verify: (tester, viewport) async {
      // Whatever the size, the list is always reachable.
      expect(find.text('Alpha'), findsOneWidget);
      if (viewport.size.width >= 600) {
        expect(find.text('nothing picked'), findsOneWidget);
      }
    },
  );
}
