import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Cross-cutting responsive validation: the nine reference viewports crossed
/// with text direction and accessibility text scale, plus the environment
/// factors that are easy to forget — safe areas, keyboard insets and
/// orientation changes.
void main() {
  const viewports = <String, Size>{
    '320x568 compact phone': Size(320, 568),
    '360x800 standard android': Size(360, 800),
    '390x844 standard iphone': Size(390, 844),
    '600x960 small tablet': Size(600, 960),
    '768x1024 ipad portrait': Size(768, 1024),
    '1024x768 tablet landscape': Size(1024, 768),
    '1280x800 laptop': Size(1280, 800),
    '1440x900 macbook pro': Size(1440, 900),
    '1920x1080 full hd desktop': Size(1920, 1080),
  };

  const destinations = <AdaptiveNavigationDestination>[
    AdaptiveNavigationDestination(icon: Icon(Icons.home), label: 'Home'),
    AdaptiveNavigationDestination(icon: Icon(Icons.search), label: 'Search'),
    AdaptiveNavigationDestination(
      icon: Icon(Icons.settings),
      label: 'Settings',
    ),
  ];

  /// A representative screen using the adaptive widgets as documented.
  Widget showcase() {
    return AdaptiveScaffold(
      destinations: destinations,
      selectedIndex: 0,
      onSelectedIndexChange: (_) {},
      appBar: AppBar(title: const Text('Matrix')),
      body: SingleChildScrollView(
        child: AdaptiveContainer(
          maxContentWidth: 1100,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const FluidText(
                'Responsive validation',
                role: FluidTextRole.headlineMedium,
              ),
              const MagicGap.vertical(16),
              SmartGrid(
                minItemWidth: 200,
                maxItemWidth: 420,
                sizing: SmartGridSizing.intrinsic,
                children: <Widget>[
                  for (var i = 0; i < 6; i++)
                    AdaptiveCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          FluidText('Card $i', role: FluidTextRole.titleSmall),
                          const FluidText(
                            'A description long enough to wrap on narrow '
                            'viewports and at large text scales.',
                            role: FluidTextRole.bodySmall,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const MagicGap.vertical(16),
              SmartFlex(
                children: <Widget>[
                  SmartFlexItem(
                    child: AdaptiveButton(
                      onPressed: () {},
                      child: const AdaptiveText('Primary action'),
                    ),
                  ),
                  SmartFlexItem(
                    child: AdaptiveButton(
                      onPressed: () {},
                      isPrimary: false,
                      child: const AdaptiveText('Secondary action'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> pump(
    WidgetTester tester,
    Size size, {
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
    EdgeInsets padding = EdgeInsets.zero,
    EdgeInsets viewInsets = EdgeInsets.zero,
    Widget? child,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
          padding: padding,
          viewInsets: viewInsets,
        ),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: MagicThemeFactory.createTheme(
            preset: MagicPreset.modern,
            brightness: Brightness.light,
          ),
          builder: MagicAdaptive.builder(),
          home: Directionality(
            textDirection: direction,
            child: child ?? showcase(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('nine viewports x direction x text scale', () {
    for (final entry in viewports.entries) {
      for (final direction in TextDirection.values) {
        for (final scale in <double>[1.0, 2.0]) {
          testWidgets(
            '${entry.key} / ${direction.name} / ${scale}x text',
            (tester) async {
              await pump(
                tester,
                entry.value,
                direction: direction,
                textScale: scale,
              );

              expect(
                tester.takeException(),
                isNull,
                reason: 'overflow or layout error at ${entry.key} '
                    '(${direction.name}, ${scale}x text)',
              );

              // Navigation must match the breakpoint at every combination.
              final breakpoint =
                  const BreakpointConfig().resolve(entry.value.width);
              if (breakpoint.isCompact) {
                expect(find.byType(NavigationBar), findsOneWidget);
              } else if (breakpoint == BreakpointClass.medium ||
                  breakpoint == BreakpointClass.expanded) {
                expect(find.byType(NavigationRail), findsOneWidget);
              } else {
                expect(find.byType(NavigationRail), findsNothing);
                expect(find.byType(NavigationBar), findsNothing);
              }
            },
          );
        }
      }
    }
  });

  group('grid column counts per viewport', () {
    // Locks the arithmetic that drives reflow, independent of rendering.
    const expectations = <(double, int)>[
      (320, 1),
      (360, 1),
      (390, 1),
      (600, 2),
      (768, 3),
      (1024, 4),
      (1280, 6),
      (1440, 6),
      (1920, 8),
    ];

    for (final (width, columns) in expectations) {
      test('${width.toInt()}dp yields $columns column(s)', () {
        expect(
          SmartGrid.calculateColumnCount(
            availableWidth: width,
            minItemWidth: 200,
            spacing: 16,
          ),
          columns,
        );
      });
    }
  });

  group('content width clamping', () {
    testWidgets('AdaptiveContainer caps line length on a wide desktop',
        (tester) async {
      await pump(
        tester,
        const Size(1920, 1080),
        child: const AdaptiveContainer(
          maxContentWidth: 1100,
          child: SizedBox(height: 10, width: double.infinity),
        ),
      );

      final width = tester.getSize(find.byType(SizedBox).first).width;
      expect(width, lessThanOrEqualTo(1100));
      expect(width, greaterThan(0));
    });
  });

  group('safe areas', () {
    testWidgets('notch and home-indicator insets are respected',
        (tester) async {
      const insets = EdgeInsets.only(top: 59, bottom: 34);
      await pump(
        tester,
        const Size(390, 844),
        padding: insets,
        child: AdaptiveScaffold(
          destinations: destinations,
          selectedIndex: 0,
          onSelectedIndexChange: (_) {},
          body: const Align(
            alignment: Alignment.topLeft,
            child: Text('top'),
          ),
        ),
      );

      // With no app bar, the body must clear the status bar / notch.
      expect(tester.getTopLeft(find.text('top')).dy,
          greaterThanOrEqualTo(insets.top));
      expect(tester.takeException(), isNull);
    });
  });

  group('keyboard insets', () {
    testWidgets('isKeyboardVisible reflects viewInsets', (tester) async {
      late bool visible;
      await pump(
        tester,
        const Size(390, 844),
        viewInsets: const EdgeInsets.only(bottom: 320),
        child: Builder(
          builder: (context) {
            visible = context.isKeyboardVisible;
            return const SizedBox.shrink();
          },
        ),
      );
      expect(visible, isTrue);
    });

    testWidgets('AdaptiveDialog shrinks to the space left by the keyboard',
        (tester) async {
      Future<double> dialogHeight(double keyboard) async {
        await pump(
          tester,
          const Size(390, 844),
          viewInsets: EdgeInsets.only(bottom: keyboard),
          child: const AdaptiveDialog(
            child: SizedBox(height: 2000, width: 100),
          ),
        );
        return tester.getSize(find.byType(SingleChildScrollView)).height;
      }

      final open = await dialogHeight(320);
      final closed = await dialogHeight(0);
      expect(open, lessThan(closed),
          reason: 'the dialog must not sit under the keyboard');
    });
  });

  group('orientation changes', () {
    testWidgets('rotating a tablet switches navigation and keeps state',
        (tester) async {
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      Widget tree() => MaterialApp(
            builder: MagicAdaptive.builder(),
            home: AdaptiveScaffold(
              destinations: destinations,
              selectedIndex: 0,
              onSelectedIndexChange: (_) {},
              body: const _Counter(),
            ),
          );

      // Portrait tablet -> medium -> rail.
      tester.view.physicalSize = const Size(768, 1024);
      await tester.pumpWidget(tree());
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);

      await tester.tap(find.text('0'));
      await tester.pump();
      expect(find.text('1'), findsOneWidget);

      // Landscape tablet -> expanded -> extended rail, state preserved.
      tester.view.physicalSize = const Size(1024, 768);
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
        isTrue,
      );
      expect(find.text('1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('orientation getters follow MediaQuery', (tester) async {
      late Orientation orientation;
      Widget probe() => MaterialApp(
            builder: MagicAdaptive.builder(),
            home: Builder(
              builder: (context) {
                orientation = context.orientation;
                return const SizedBox.shrink();
              },
            ),
          );

      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(probe());
      expect(orientation, Orientation.portrait);

      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();
      expect(orientation, Orientation.landscape);
    });
  });

  group('RTL layout', () {
    testWidgets('navigation rail is mirrored to the right edge in RTL',
        (tester) async {
      await pump(tester, const Size(900, 1000), direction: TextDirection.rtl);

      final railLeft = tester.getTopLeft(find.byType(NavigationRail)).dx;
      final railRight = tester.getTopRight(find.byType(NavigationRail)).dx;
      expect(railRight, closeTo(900, 1.0),
          reason: 'in RTL the rail belongs on the trailing (right) edge');
      expect(railLeft, greaterThan(0));
    });

    testWidgets('LTR keeps the rail on the left edge', (tester) async {
      await pump(tester, const Size(900, 1000));
      expect(
          tester.getTopLeft(find.byType(NavigationRail)).dx, closeTo(0, 1.0));
    });
  });
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _value = 0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: () => setState(() => _value++),
        child: Text('$_value'),
      ),
    );
  }
}
