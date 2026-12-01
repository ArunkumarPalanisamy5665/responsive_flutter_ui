import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  const targetViewports = <String, Size>{
    '320x568_compact_phone': Size(320, 568),
    '360x800_standard_android': Size(360, 800),
    '390x844_standard_iphone': Size(390, 844),
    '600x960_small_tablet': Size(600, 960),
    '768x1024_ipad_portrait': Size(768, 1024),
    '1024x768_tablet_landscape': Size(1024, 768),
    '1280x800_laptop': Size(1280, 800),
    '1440x900_macbook_pro': Size(1440, 900),
    '1920x1080_full_hd_desktop': Size(1920, 1080),
  };

  const destinations = [
    AdaptiveNavigationDestination(icon: Icon(Icons.home), label: 'Home'),
    AdaptiveNavigationDestination(
        icon: Icon(Icons.settings), label: 'Settings'),
  ];

  for (final entry in targetViewports.entries) {
    testWidgets(
        'renders cleanly without overflow on ${entry.key} (${entry.value.width}x${entry.value.height})',
        (tester) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MagicAdaptiveApp(
          child: MaterialApp(
            home: AdaptiveScaffold(
              destinations: destinations,
              selectedIndex: 0,
              onSelectedIndexChange: (_) {},
              body: SingleChildScrollView(
                child: AdaptiveContainer(
                  child: Column(
                    children: [
                      const FluidText('Responsive Test Suite',
                          role: FluidTextRole.headlineMedium),
                      const SizedBox(height: 16),
                      SmartGrid.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 4,
                        minItemWidth: 200,
                        itemBuilder: (ctx, idx) => AdaptiveCard(
                          child: Text('Card $idx'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SmartFlex(
                        collapseBreakpoint: 500,
                        children: const [
                          SmartFlexItem(child: Text('Left Flex')),
                          SmartFlexItem(child: Text('Right Flex')),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull,
          reason: 'Layout overflowed on ${entry.key}');

      final expectedBreakpoint =
          const BreakpointConfig().resolve(entry.value.width);
      if (expectedBreakpoint.isCompact) {
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
      } else if (expectedBreakpoint.isMedium) {
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
      } else {
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.text('Home'), findsWidgets);
      }
    });
  }
}
