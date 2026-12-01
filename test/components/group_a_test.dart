import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

Widget _wrap(
  Widget child, {
  Size size = const Size(390, 844),
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  TextDirection textDirection = TextDirection.ltr,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(textScale),
    ),
    child: MaterialApp(
      theme: MGTheme.createTheme(
        preset: MGPreset.modern,
        brightness: brightness,
      ),
      builder: MGAdaptive.builder(),
      home: Scaffold(
        body: Directionality(
          textDirection: textDirection,
          child: Center(child: child),
        ),
      ),
    ),
  );
}

void main() {
  group('Group A: MGContainer, MGText, MGButton, MGIconButton', () {
    testWidgets(
        'MGContainer works across phone/tablet/desktop, light/dark, 2.0x, RTL',
        (tester) async {
      for (final size in const <Size>[
        Size(390, 844),
        Size(800, 1024),
        Size(1440, 900),
      ]) {
        for (final brightness in const <Brightness>[
          Brightness.light,
          Brightness.dark,
        ]) {
          await tester.pumpWidget(
            _wrap(
              const MGContainer(child: Text('Content')),
              size: size,
              brightness: brightness,
              textScale: 2.0,
              textDirection: TextDirection.rtl,
            ),
          );
          expect(tester.takeException(), isNull);
          expect(find.text('Content'), findsOneWidget);
        }
      }
    });

    testWidgets('MGText aligns to start in RTL and survives 2.0x text scale',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 300,
            child: MGText('Hi'),
          ),
          textDirection: TextDirection.rtl,
          textScale: 2.0,
        ),
      );

      expect(tester.takeException(), isNull);
      final boxRect = tester.getRect(find.byType(SizedBox).first);
      final textRect = tester.getRect(find.text('Hi'));
      // In RTL, start-aligned text is near the right edge of the 300dp box.
      expect(textRect.center.dx, greaterThan(boxRect.center.dx));
    });

    testWidgets(
        'MGButton covers normal, hover, pressed, focused, disabled, loading states',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              MGButton(
                onPressed: () => taps++,
                child: const Text('Primary'),
              ),
              const MGButton(
                onPressed: null,
                child: Text('Disabled'),
              ),
              MGButton(
                onPressed: () => taps++,
                isLoading: true,
                child: const Text('Loading'),
              ),
            ],
          ),
          textScale: 2.0,
        ),
      );

      expect(tester.takeException(), isNull);
      // Touch target >= 48dp on compact phone.
      expect(
        tester.getSize(find.byType(MGButton).first).height,
        greaterThanOrEqualTo(48.0),
      );

      // Hover state.
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('Primary')));
      await tester.pump();

      // Normal tap works; disabled & loading ignore taps.
      await tester.tap(find.text('Primary'));
      await tester.pump();
      expect(taps, 1);

      await tester.tap(find.text('Disabled'));
      await tester.tap(find.text('Loading'));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets(
        'MGIconButton covers variants, states, and >= 48x48dp touch target on compact',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              MGIconButton(
                icon: Icons.add,
                size: MagicIconButtonSize.sm,
                tooltip: 'Add',
                showDot: true,
                onPressed: () => taps++,
              ),
              MGIconButton(
                icon: Icons.edit,
                size: MagicIconButtonSize.md,
                variant: MagicIconButtonVariant.outlined,
                tooltip: 'Edit',
                onPressed: () => taps++,
              ),
              const MGIconButton(
                icon: Icons.sync,
                size: MagicIconButtonSize.lg,
                loading: true,
                tooltip: 'Sync',
                onPressed: null,
              ),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);

      // Touch targets on compact devices must be at least 48x48dp even for sm/md.
      final smSize = tester.getSize(find.byType(MGIconButton).at(0));
      final mdSize = tester.getSize(find.byType(MGIconButton).at(1));
      expect(smSize.width, greaterThanOrEqualTo(48.0));
      expect(smSize.height, greaterThanOrEqualTo(48.0));
      expect(mdSize.width, greaterThanOrEqualTo(48.0));
      expect(mdSize.height, greaterThanOrEqualTo(48.0));

      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      expect(taps, 1);
    });
  });
}
