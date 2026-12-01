import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  group('Developer Experience (DX) Enhancements Tests', () {
    testWidgets(
        'MagicAdaptive.builder integrates cleanly in MaterialApp.builder',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: MagicAdaptive.builder(),
          home: Builder(
            builder: (context) {
              return Text('Width: ${context.width.toInt()}');
            },
          ),
        ),
      );

      expect(find.textContaining('Width:'), findsOneWidget);
    });

    testWidgets(
        'context.responsive with mobile/tablet/desktop arguments works properly',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late int resolvedValue;

      await tester.pumpWidget(
        MaterialApp(
          builder: MagicAdaptive.builder(),
          home: Builder(
            builder: (context) {
              resolvedValue = context.responsive<int>(
                mobile: 10,
                tablet: 20,
                desktop: 30,
              );
              return Text('Mobile: ${context.isMobile}');
            },
          ),
        ),
      );

      expect(resolvedValue, 10);
      expect(find.text('Mobile: true'), findsOneWidget);
    });

    testWidgets('ResponsiveLayout renders mobile vs desktop viewports',
        (tester) async {
      Widget buildTestTree() {
        return MaterialApp(
          builder: MagicAdaptive.builder(),
          home: const ResponsiveLayout(
            mobile: Text('Mobile View'),
            desktop: Text('Desktop View'),
          ),
        );
      }

      // Mobile
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(buildTestTree());
      expect(find.text('Mobile View'), findsOneWidget);
      expect(find.text('Desktop View'), findsNothing);

      // Desktop
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpWidget(buildTestTree());
      expect(find.text('Desktop View'), findsOneWidget);
      expect(find.text('Mobile View'), findsNothing);

      tester.view.resetPhysicalSize();
    });

    testWidgets('ResponsiveVisibility hides and shows based on device category',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          builder: MagicAdaptive.builder(),
          home: const ResponsiveVisibility(
            visibleOnMobile: false,
            visibleOnDesktop: true,
            child: Text('Hidden On Mobile'),
          ),
        ),
      );

      expect(find.text('Hidden On Mobile'), findsNothing);
    });

    testWidgets('MagicGap and widget chaining extensions work as expected',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: MagicAdaptive.builder(),
          home: Scaffold(
            body: Column(
              children: [
                const Text('First').padAll(16),
                const MagicGap(16),
                const Text('Second').center(),
              ],
            ),
          ),
        ),
      );

      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsOneWidget);
      expect(find.byType(SizedBox), findsWidgets);
    });

    testWidgets('AdaptiveText and autoSize render without overflow',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: MagicAdaptive.builder(),
          home: Scaffold(
            body: SizedBox(
              width: 100,
              child: Column(
                children: [
                  const AdaptiveText('This is a very long text that must fit'),
                  const Text('Another long string that will auto size')
                      .autoSize(),
                ],
              ),
            ),
          ),
        ),
      );

      expect(
          find.text('This is a very long text that must fit'), findsOneWidget);
      expect(
          find.text('Another long string that will auto size'), findsOneWidget);
      expect(find.byType(FittedBox), findsNWidgets(2));
    });

    testWidgets('Orientation extensions detect landscape vs portrait',
        (tester) async {
      tester.view.physicalSize = const Size(1000, 600); // Landscape
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late bool isLandscape;
      late bool isPortrait;

      await tester.pumpWidget(
        MaterialApp(
          builder: MagicAdaptive.builder(),
          home: Builder(
            builder: (context) {
              isLandscape = context.isLandscape;
              isPortrait = context.isPortrait;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(isLandscape, isTrue);
      expect(isPortrait, isFalse);
    });

    testWidgets('ResponsiveLayout animated mode switches with AnimatedSwitcher',
        (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          builder: MagicAdaptive.builder(),
          home: const ResponsiveLayout(
            animated: true,
            mobile: Text('Animated Mobile'),
            desktop: Text('Animated Desktop'),
          ),
        ),
      );

      expect(find.text('Animated Mobile'), findsOneWidget);
      expect(find.byType(AnimatedSwitcher), findsOneWidget);

      // Resize to desktop
      tester.view.physicalSize = const Size(1200, 800);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Animated Desktop'), findsOneWidget);
    });
  });
}
