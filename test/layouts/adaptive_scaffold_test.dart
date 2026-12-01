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
}
