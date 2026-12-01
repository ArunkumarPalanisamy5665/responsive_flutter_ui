import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  group('Accessibility & Edge Case Tests', () {
    testWidgets('supports 2.5x accessibility text scaling without crashing',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MagicAdaptiveApp(
          child: MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 800),
                textScaler: TextScaler.linear(2.5),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: const [
                      FluidText('Huge Accessibility Title',
                          role: FluidTextRole.headlineLarge),
                      FluidText('Accessible body text description for testing.',
                          role: FluidTextRole.bodyMedium),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Huge Accessibility Title'), findsOneWidget);
    });

    testWidgets('supports RTL text direction properly', (tester) async {
      await tester.pumpWidget(
        MagicAdaptiveApp(
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: Material(
              child: AdaptiveContainer(
                child: SmartFlex(
                  children: [
                    Text('الأول'),
                    Text('الثاني'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('الأول'), findsOneWidget);
      expect(find.text('الثاني'), findsOneWidget);
    });

    testWidgets('AdaptiveDialog adjusts to keyboard viewInsets',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetViewInsets();
      });

      await tester.pumpWidget(
        MagicAdaptiveApp(
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (_) => const AdaptiveDialog(
                          title: Text('Keyboard Test'),
                          child: Text('Dialog content with active keyboard.'),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Keyboard Test'), findsOneWidget);
    });

    testWidgets('SliverSmartGrid renders seamlessly inside CustomScrollView',
        (tester) async {
      tester.view.physicalSize = const Size(900, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                SliverSmartGrid.builder(
                  itemCount: 6,
                  minItemWidth: 250,
                  itemBuilder: (ctx, idx) => Container(
                    color: Colors.blue[(idx + 1) * 100],
                    child: Center(child: Text('Sliver Item $idx')),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Sliver Item 0'), findsOneWidget);
    });

    testWidgets('preserves state across breakpoint resizing', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MagicAdaptiveApp(
          child: MaterialApp(
            home: AdaptiveScaffold(
              destinations: const [
                AdaptiveNavigationDestination(
                    icon: Icon(Icons.home), label: 'Home'),
                AdaptiveNavigationDestination(
                    icon: Icon(Icons.person), label: 'Profile'),
              ],
              selectedIndex: 0,
              onSelectedIndexChange: (_) {},
              body: const _StatefulCounterWidget(),
            ),
          ),
        ),
      );

      expect(find.text('Count: 0'), findsOneWidget);
      await tester.tap(find.text('Increment'));
      await tester.pump();
      expect(find.text('Count: 1'), findsOneWidget);

      // Now resize to desktop (1280x800)
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpAndSettle();

      // State MUST be preserved!
      expect(find.text('Count: 1'), findsOneWidget);
    });
  });
}

class _StatefulCounterWidget extends StatefulWidget {
  const _StatefulCounterWidget();

  @override
  State<_StatefulCounterWidget> createState() => _StatefulCounterWidgetState();
}

class _StatefulCounterWidgetState extends State<_StatefulCounterWidget> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Count: $_count'),
          ElevatedButton(
            onPressed: () => setState(() => _count++),
            child: const Text('Increment'),
          ),
        ],
      ),
    );
  }
}
