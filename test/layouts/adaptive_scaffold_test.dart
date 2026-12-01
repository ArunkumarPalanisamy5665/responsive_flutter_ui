import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  const destinations = [
    AdaptiveNavigationDestination(
      icon: Icon(Icons.home),
      label: 'Home',
    ),
    AdaptiveNavigationDestination(
      icon: Icon(Icons.settings),
      label: 'Settings',
    ),
  ];

  testWidgets('AdaptiveScaffold renders NavigationBar on compact viewport',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MagicAdaptiveApp(
        child: MaterialApp(
          home: AdaptiveScaffold(
            destinations: destinations,
            selectedIndex: 0,
            onSelectedIndexChange: (_) {},
            body: const Text('Body Content'),
          ),
        ),
      ),
    );

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('AdaptiveScaffold renders NavigationRail on medium viewport',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MagicAdaptiveApp(
        child: MaterialApp(
          home: AdaptiveScaffold(
            destinations: destinations,
            selectedIndex: 0,
            onSelectedIndexChange: (_) {},
            body: const Text('Body Content'),
          ),
        ),
      ),
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets(
      'AdaptiveScaffold NavigationRail with 8 destinations does not overflow at 800x360',
      (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final eightDestinations = List<AdaptiveNavigationDestination>.generate(
      8,
      (i) => AdaptiveNavigationDestination(
        icon: const Icon(Icons.circle_outlined),
        label: 'Tab $i',
      ),
    );

    await tester.pumpWidget(
      MagicAdaptiveApp(
        child: MaterialApp(
          home: AdaptiveScaffold(
            destinations: eightDestinations,
            selectedIndex: 0,
            onSelectedIndexChange: (_) {},
            body: const Text('Body Content'),
          ),
        ),
      ),
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'AdaptiveScaffold collapsed and extended rails work with LayoutBuilder and AdaptiveButton(expand: true) at 800x360 and 1200x900',
      (tester) async {
    final destinations8 = List<AdaptiveNavigationDestination>.generate(
      8,
      (i) => AdaptiveNavigationDestination(
        icon: const Icon(Icons.circle_outlined),
        label: 'Tab $i',
      ),
    );

    final headerWithLayoutBuilder = LayoutBuilder(
      builder: (context, constraints) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text('Header'),
          AdaptiveButton(
            expand: true,
            onPressed: () {},
            child: const Text('Action'),
          ),
        ],
      ),
    );

    for (final size in const <Size>[Size(800, 360), Size(1200, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MagicAdaptiveApp(
          child: MaterialApp(
            home: AdaptiveScaffold(
              destinations: destinations8,
              selectedIndex: 0,
              onSelectedIndexChange: (_) {},
              railLeading: headerWithLayoutBuilder,
              drawerHeader: headerWithLayoutBuilder,
              body: const Text('Body'),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull, reason: 'Failed at $size');
      expect(find.byType(NavigationRail), findsOneWidget);
    }
  });
}
