import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Living documentation of what this package adapts *automatically* and what
/// it cannot adapt for you.
///
/// The distinction matters: installing the engine does not retrofit
/// responsiveness onto a layout built from fixed numbers. Nothing can — a
/// hardcoded `width: 300` states an intent the framework has to honour. What
/// the engine does is make the *adaptive* widgets and the *theme* respond, so
/// anything expressed through them adapts everywhere.
void main() {
  Future<void> pumpAt(WidgetTester tester, Size size, Widget child,
      {TextScaler textScaler = TextScaler.noScaling}) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: size, textScaler: textScaler),
        child: MaterialApp(
          theme: MagicThemeFactory.createTheme(
            preset: MagicPreset.modern,
            brightness: Brightness.light,
          ),
          builder: MagicAdaptive.builder(),
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('what the package CANNOT adapt for you', () {
    testWidgets('a hardcoded Row of fixed widths still overflows',
        (tester) async {
      await pumpAt(
        tester,
        const Size(390, 844),
        Row(
          children: <Widget>[
            for (var i = 0; i < 3; i++)
              Container(width: 300, height: 40, color: Colors.blue),
          ],
        ),
      );

      expect(
        tester.takeException(),
        isFlutterError,
        reason: 'installing the engine does not rescue a layout built from '
            'fixed widths; the layout has to express the intent to adapt',
      );
    });

    testWidgets('a hardcoded fontSize does not change with the viewport',
        (tester) async {
      Future<double> sizeAt(double width) async {
        await pumpAt(
          tester,
          Size(width, 900),
          const Text('x', style: TextStyle(fontSize: 16)),
        );
        return tester.widget<Text>(find.byType(Text)).style!.fontSize!;
      }

      expect(await sizeAt(390), 16.0);
      expect(await sizeAt(1440), 16.0,
          reason: 'a literal fontSize bypasses the type scale entirely');
    });
  });

  group('what the package DOES adapt automatically', () {
    testWidgets('the same content in SmartFlex reflows instead of overflowing',
        (tester) async {
      await pumpAt(
        tester,
        const Size(390, 844),
        SingleChildScrollView(
          child: SmartFlex(
            children: <Widget>[
              for (var i = 0; i < 3; i++)
                SmartFlexItem(
                  child: Container(height: 40, color: Colors.blue),
                ),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('theme text styles resize with the viewport', (tester) async {
      Future<double> headlineAt(double width) async {
        late double size;
        await pumpAt(
          tester,
          Size(width, 900),
          Builder(
            builder: (context) {
              size = Theme.of(context).textTheme.headlineMedium!.fontSize!;
              return const SizedBox.shrink();
            },
          ),
        );
        return size;
      }

      final phone = await headlineAt(390);
      final desktop = await headlineAt(1440);
      expect(desktop, greaterThan(phone));
    });

    testWidgets('FluidText picks up the adapted scale', (tester) async {
      Future<double> renderedAt(double width) async {
        await pumpAt(
          tester,
          Size(width, 900),
          const FluidText('x', role: FluidTextRole.headlineMedium),
        );
        return tester.widget<Text>(find.byType(Text)).style!.fontSize!;
      }

      expect(await renderedAt(1440), greaterThan(await renderedAt(390)));
    });

    testWidgets('the user accessibility setting is honoured on top',
        (tester) async {
      await pumpAt(
        tester,
        const Size(390, 844),
        const FluidText('x', role: FluidTextRole.bodyMedium),
        textScaler: const TextScaler.linear(1.5),
      );

      // Read the scaler the text actually renders with, rather than any
      // MediaQuery that happens to sit above the app under test.
      final paragraph =
          tester.renderObject<RenderParagraph>(find.byType(RichText));
      expect(paragraph.textScaler.scale(10), 15.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('one layout definition serves every width', (tester) async {
      Widget page() => AdaptiveScaffold(
            selectedIndex: 0,
            onSelectedIndexChange: (_) {},
            destinations: const <AdaptiveNavigationDestination>[
              AdaptiveNavigationDestination(
                  icon: Icon(Icons.home), label: 'Home'),
              AdaptiveNavigationDestination(
                  icon: Icon(Icons.search), label: 'Search'),
            ],
            body: AdaptiveContainer(
              child: SmartGrid(
                minItemWidth: 200,
                sizing: SmartGridSizing.intrinsic,
                children: <Widget>[
                  for (var i = 0; i < 6; i++)
                    const AdaptiveCard(child: Text('card')),
                ],
              ),
            ),
          );

      // The same widget tree, across four device classes and 2x text, with no
      // per-platform branching written by the developer.
      for (final size in const <Size>[
        Size(360, 740), // phone
        Size(800, 1180), // tablet
        Size(1280, 800), // laptop
        Size(1920, 1080), // desktop
      ]) {
        await pumpAt(tester, size, page(),
            textScaler: const TextScaler.linear(2.0));
        expect(tester.takeException(), isNull,
            reason: 'no overflow at ${size.width.toInt()}dp with 2x text');
        expect(find.text('card'), findsNWidgets(6));
      }
    });
  });
}
