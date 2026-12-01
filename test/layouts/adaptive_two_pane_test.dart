import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  group('AdaptiveTwoPane & SmartOverflowGuard tests', () {
    testWidgets('AdaptiveTwoPane renders single pane on compact screen',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MagicAdaptiveApp(
          child: MaterialApp(
            home: AdaptiveTwoPane(
              startPane: const Text('Primary Pane'),
              endPane: const Text('Secondary Pane'),
            ),
          ),
        ),
      );

      expect(find.text('Primary Pane'), findsOneWidget);
      expect(find.text('Secondary Pane'), findsNothing);
    });

    testWidgets('AdaptiveTwoPane renders both panes on expanded desktop screen',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MagicAdaptiveApp(
          child: MaterialApp(
            home: AdaptiveTwoPane(
              startPane: const Text('Primary Pane'),
              endPane: const Text('Secondary Pane'),
            ),
          ),
        ),
      );

      expect(find.text('Primary Pane'), findsOneWidget);
      expect(find.text('Secondary Pane'), findsOneWidget);
    });

    testWidgets(
        'SmartOverflowGuard prevents overflow by scaling down rigid child',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 300,
              child: SmartOverflowGuard(
                child: SizedBox(
                  width: 600, // Normally overflows 300dp by 300px
                  height: 100,
                  child: const Text('Wide Rigid Content'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: 'SmartOverflowGuard must prevent RenderFlex overflow');
      expect(find.text('Wide Rigid Content'), findsOneWidget);
    });
  });
}
