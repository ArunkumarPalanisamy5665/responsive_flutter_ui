import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Exercises the widgets whose internals changed most, at several viewport
/// widths and text scales, asserting both structure and the absence of
/// overflow exceptions.
void main() {
  Future<void> pumpAt(
    WidgetTester tester,
    Size size,
    Widget child, {
    TextScaler textScaler = TextScaler.noScaling,
    MagicAdaptiveConfig config = const MagicAdaptiveConfig(),
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: size, textScaler: textScaler),
        child: MaterialApp(
          builder: MagicAdaptive.builder(config: config),
          home: child,
        ),
      ),
    );
  }

  List<AdaptiveNavigationDestination> destinations(int n) =>
      <AdaptiveNavigationDestination>[
        for (var i = 0; i < n; i++)
          AdaptiveNavigationDestination(
            icon: const Icon(Icons.circle_outlined),
            selectedIcon: const Icon(Icons.circle),
            label: 'Item $i',
          ),
      ];

  Widget scaffold({int count = 3}) => AdaptiveScaffold(
        selectedIndex: 0,
        onSelectedIndexChange: (_) {},
        destinations: destinations(count),
        body: const Text('body'),
      );

  group('AdaptiveScaffold navigation per breakpoint', () {
    testWidgets('compact uses a bottom NavigationBar', (tester) async {
      await pumpAt(tester, const Size(390, 844), scaffold());
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });

    testWidgets('medium uses a collapsed NavigationRail', (tester) async {
      await pumpAt(tester, const Size(800, 900), scaffold());
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(
          tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
          isFalse);
    });

    testWidgets('expanded uses an extended NavigationRail', (tester) async {
      await pumpAt(tester, const Size(1200, 900), scaffold());
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.extended, isTrue);
    });

    testWidgets('large uses a permanent side drawer', (tester) async {
      await pumpAt(tester, const Size(1600, 900), scaffold());
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Item 0'), findsOneWidget);
    });

    testWidgets(
        'overflow destinations move into a Drawer with More slot on compact',
        (tester) async {
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          builder: MagicAdaptive.builder(),
          home: StatefulBuilder(
            builder: (context, setState) => AdaptiveScaffold(
              selectedIndex: selected,
              onSelectedIndexChange: (i) => setState(() => selected = i),
              destinations: destinations(8),
              body: Text('Page $selected'),
            ),
          ),
        ),
      );
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpAndSettle();

      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.destinations, hasLength(5));
      expect(find.text('More'), findsOneWidget);
      expect(find.byType(Drawer), findsNothing);

      // Tapping "More" opens the overflow Drawer even when appBar is omitted.
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsOneWidget);

      // Selecting an overflow destination closes the drawer and highlights More.
      await tester.tap(find.text('Item 6'));
      await tester.pumpAndSettle();
      expect(find.text('Page 6'), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        4,
      );
    });

    testWidgets('a fixed layout policy keeps the compact form on desktop',
        (tester) async {
      await pumpAt(
        tester,
        const Size(1600, 900),
        scaffold(),
        config: const MagicAdaptiveConfig(
          layoutPolicy: MagicLayoutPolicy.fixed,
        ),
      );
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });

    testWidgets('body state survives a resize across breakpoints',
        (tester) async {
      Widget tree() => MaterialApp(
            builder: MagicAdaptive.builder(),
            home: AdaptiveScaffold(
              selectedIndex: 0,
              onSelectedIndexChange: (_) {},
              destinations: destinations(3),
              body: const _Counter(),
            ),
          );

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(tree());

      await tester.tap(find.text('0'));
      await tester.pump();
      expect(find.text('1'), findsOneWidget);

      tester.view.physicalSize = const Size(1600, 900);
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget,
          reason: 'navigation changed shape but body must not be rebuilt');
    });
  });

  group('SmartGrid', () {
    test('column count honours minItemWidth', () {
      expect(
        SmartGrid.calculateColumnCount(
            availableWidth: 1000, minItemWidth: 260, spacing: 16),
        3,
      );
      expect(
        SmartGrid.calculateColumnCount(
            availableWidth: 300, minItemWidth: 260, spacing: 16),
        1,
      );
    });

    test('maxItemWidth adds columns rather than stretching items', () {
      // Without a cap, 1200dp would be a single 1200dp-wide column.
      final uncapped = SmartGrid.calculateColumnCount(
          availableWidth: 1200, minItemWidth: 1000, spacing: 16);
      expect(uncapped, 1);

      final capped = SmartGrid.calculateColumnCount(
        availableWidth: 1200,
        minItemWidth: 200,
        spacing: 16,
        maxItemWidth: 300,
      );
      expect(capped, greaterThan(3));
      expect(
        SmartGrid.itemWidthFor(
            availableWidth: 1200, columns: capped, spacing: 16),
        lessThanOrEqualTo(300.0),
      );
    });

    test('maxColumns caps the result', () {
      expect(
        SmartGrid.calculateColumnCount(
          availableWidth: 4000,
          minItemWidth: 200,
          spacing: 16,
          maxColumns: 4,
        ),
        4,
      );
    });

    test('degenerate widths resolve to one column', () {
      expect(
        SmartGrid.calculateColumnCount(availableWidth: 0, minItemWidth: 260),
        1,
      );
      expect(
        SmartGrid.calculateColumnCount(
            availableWidth: double.infinity, minItemWidth: 260),
        1,
      );
    });

    testWidgets('intrinsic sizing survives 3x text without overflowing',
        (tester) async {
      await pumpAt(
        tester,
        const Size(420, 900),
        Scaffold(
          body: SingleChildScrollView(
            child: SmartGrid(
              minItemWidth: 180,
              sizing: SmartGridSizing.intrinsic,
              children: <Widget>[
                for (var i = 0; i < 6; i++)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child:
                          Text('Item $i with a fairly long label that wraps'),
                    ),
                  ),
              ],
            ),
          ),
        ),
        textScaler: const TextScaler.linear(3.0),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(Card), findsNWidgets(6));
    });

    testWidgets('fixedExtent sizing renders via a lazy builder',
        (tester) async {
      await pumpAt(
        tester,
        const Size(900, 900),
        Scaffold(
          body: SmartGrid.builder(
            itemCount: 20,
            minItemWidth: 200,
            mainAxisExtent: 120,
            sizing: SmartGridSizing.fixedExtent,
            itemBuilder: (context, i) => Card(child: Text('$i')),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(Card), findsWidgets);
    });
  });

  group('SmartFlex', () {
    testWidgets('collapses to a Column below the configured compactMax',
        (tester) async {
      await pumpAt(
        tester,
        const Size(400, 900),
        const Scaffold(
          body: SmartFlex(
            children: <Widget>[
              SmartFlexItem(child: Text('a')),
              SmartFlexItem(child: Text('b')),
            ],
          ),
        ),
      );
      expect(find.byType(Column), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('lays out as a Row above compactMax', (tester) async {
      await pumpAt(
        tester,
        const Size(1200, 900),
        const Scaffold(
          body: SmartFlex(
            children: <Widget>[
              SmartFlexItem(child: Text('a')),
              SmartFlexItem(child: Text('b')),
            ],
          ),
        ),
      );
      expect(find.byType(Expanded), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('wrap mode unwraps items instead of tripping their assert',
        (tester) async {
      await pumpAt(
        tester,
        const Size(400, 900),
        const Scaffold(
          body: SmartFlex(
            mode: SmartFlexMode.wrap,
            children: <Widget>[
              SmartFlexItem(child: Text('a')),
              SmartFlexItem(child: Text('b')),
            ],
          ),
        ),
      );
      expect(find.byType(Wrap), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a misplaced SmartFlexItem fails loudly in debug',
        (tester) async {
      // The assert fires, which makes the subtree render an ErrorWidget and
      // produces a follow-on layout error. Collect every reported exception so
      // the assertion is matched on its own terms rather than through the
      // "multiple exceptions" wrapper.
      final reported = <Object>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (details) => reported.add(details.exception);

      await pumpAt(
        tester,
        const Size(1200, 900),
        const Scaffold(
          body: SmartFlex(
            children: <Widget>[
              // Nested in a Padding, so SmartFlex never sees it.
              Padding(
                padding: EdgeInsets.all(4),
                child: SmartFlexItem(child: Text('a')),
              ),
              SmartFlexItem(child: Text('b')),
            ],
          ),
        ),
      );

      FlutterError.onError = previous;

      expect(reported, isNotEmpty,
          reason: 'a silently dropped flex is worse than a loud failure');
      expect(
        reported.whereType<AssertionError>().join('\n'),
        contains('SmartFlexItem must be a direct child'),
      );
    });
  });

  group('design presets', () {
    test('every preset produces a usable theme in both brightnesses', () {
      for (final preset in MagicPreset.values) {
        for (final brightness in Brightness.values) {
          final theme = MagicThemeFactory.createTheme(
            preset: preset,
            brightness: brightness,
          );
          expect(theme.useMaterial3, isTrue);
          expect(theme.textTheme.bodyMedium?.fontSize, isNotNull);
          expect(theme.magicTokens.radiusMedium, greaterThan(0));
          expect(theme.cardTheme.shape, isNotNull);
          expect(theme.inputDecorationTheme.focusedBorder, isNotNull);
        }
      }
    });

    test('createTheme produces a compact-sized base scale', () {
      final theme = MagicThemeFactory.createTheme(
        preset: MagicPreset.modern,
        brightness: Brightness.light,
      );
      // The engine grows this at runtime, so the theme itself must be the
      // phone-sized base, not something already scaled up.
      expect(
        theme.textTheme.displayLarge!.fontSize,
        MagicTypographyTokens.baseSizes['displayLarge'],
      );
    });
  });

  group('the two fluid typography paths agree', () {
    // These were independent implementations and disagreed (55.0 vs 57.0 for
    // the same viewport), so a font size depended on which route an app took.
    // Interpolation now lives only in FluidTextTheme.
    test('token factory matches the runtime resolver at every width', () {
      for (final width in <double>[360, 600, 900, 1200, 1440, 2560]) {
        final viaTokens = MagicTypographyTokens.fromViewport(
          viewportWidth: width,
        ).toTextTheme();

        final viaResolver = FluidTextTheme.resolve(
          base: MagicTypographyTokens.fromViewport(viewportWidth: 360)
              .toTextTheme(),
          viewportWidth: width,
        );

        for (final role in <String>[
          'displayLarge',
          'headlineMedium',
          'titleLarge',
          'bodyMedium',
          'labelSmall',
        ]) {
          final a = FluidTextRole.values
              .firstWhere((r) => r.name == role)
              .resolve(viaTokens)!
              .fontSize!;
          final b = FluidTextRole.values
              .firstWhere((r) => r.name == role)
              .resolve(viaResolver)!
              .fontSize!;
          expect(a, closeTo(b, 0.0001),
              reason: '$role disagrees at ${width.toInt()}dp');
        }
      }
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
