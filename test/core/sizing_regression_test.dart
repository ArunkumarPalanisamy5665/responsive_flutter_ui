import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Regression tests that assert *values*, not just that widgets render.
///
/// Every bug these cover shipped past a full suite of "does it build" tests:
/// a font size that was 4x too large, and a sizing helper that silently froze
/// at its first-frame value. Rendering tests cannot see either. Keep these.
void main() {
  /// Pumps [child] under the engine at a given logical viewport size.
  Future<void> pumpAt(
    WidgetTester tester,
    Size logicalSize,
    Widget child, {
    TextScaler textScaler = TextScaler.noScaling,
    MagicAdaptiveConfig config = const MagicAdaptiveConfig(),
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = logicalSize;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: logicalSize, textScaler: textScaler),
        child: MaterialApp(
          builder: MagicAdaptive.builder(config: config),
          home: child,
        ),
      ),
    );
  }

  group('accessibility text scale is applied exactly once', () {
    testWidgets('context.sp returns a geometric size, not a scaled one',
        (tester) async {
      late double declared;

      // 390dp is the design width, so the geometric factor is exactly 1.0 and
      // any deviation from 16.0 must come from text scaling.
      await pumpAt(
        tester,
        const Size(390, 844),
        Builder(
          builder: (context) {
            declared = context.sp(16);
            return Text('x', style: TextStyle(fontSize: declared));
          },
        ),
        textScaler: const TextScaler.linear(2.0),
      );

      expect(
        declared,
        16.0,
        reason: 'sp() must not pre-multiply the user text scale. If this is '
            '32.0, the scale is being applied twice and text renders at 4x.',
      );
    });

    testWidgets('rendered text ends up at 2x, never 4x, at a 2x setting',
        (tester) async {
      await pumpAt(
        tester,
        const Size(390, 844),
        Builder(
          builder: (context) =>
              Text('x', style: TextStyle(fontSize: context.sp(16))),
        ),
        textScaler: const TextScaler.linear(2.0),
      );

      final paragraph =
          tester.renderObject<RenderParagraph>(find.byType(RichText));
      final declared = paragraph.text.style!.fontSize!;
      final effective = paragraph.textScaler.scale(declared);

      expect(declared, 16.0);
      expect(effective, 32.0);
      expect(effective, isNot(64.0));
    });

    testWidgets('maxTextScale clamps runaway accessibility scaling',
        (tester) async {
      await pumpAt(
        tester,
        const Size(390, 844),
        Builder(
          builder: (context) =>
              Text('x', style: TextStyle(fontSize: context.sp(16))),
        ),
        textScaler: const TextScaler.linear(3.0),
        config: const MagicAdaptiveConfig(maxTextScale: 2.0),
      );

      final paragraph =
          tester.renderObject<RenderParagraph>(find.byType(RichText));
      expect(paragraph.textScaler.scale(16.0), 32.0);
    });

    testWidgets('an unclamped config leaves the user preference untouched',
        (tester) async {
      await pumpAt(
        tester,
        const Size(390, 844),
        Builder(
          builder: (context) =>
              Text('x', style: TextStyle(fontSize: context.sp(16))),
        ),
        textScaler: const TextScaler.linear(3.0),
      );

      final paragraph =
          tester.renderObject<RenderParagraph>(find.byType(RichText));
      expect(paragraph.textScaler.scale(16.0), 48.0);
    });
  });

  group('sizing helpers recompute when the viewport changes', () {
    testWidgets('w() tracks a window resize', (tester) async {
      final observed = <double>[];

      Widget probe() => MaterialApp(
            builder: MagicAdaptive.builder(),
            home: Builder(
              builder: (context) {
                observed.add(context.w(100));
                return const SizedBox.shrink();
              },
            ),
          );

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(probe());

      expect(observed.last, closeTo(100.0, 0.001),
          reason: 'at the design width the factor is 1.0');

      tester.view.physicalSize = const Size(1200, 900);
      await tester.pumpAndSettle();

      expect(
        observed.last,
        closeTo(135.0, 0.001),
        reason: 'a resize must recompute the value. A frozen 100.0 here means '
            'the helper read a global instead of the widget tree, so no '
            'rebuild was ever scheduled.',
      );
    });

    testWidgets('MagicGap resizes without being handed a context',
        (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      Widget probe() => MaterialApp(
            builder: MagicAdaptive.builder(),
            home: const Column(children: <Widget>[MagicGap(100)]),
          );

      await tester.pumpWidget(probe());
      expect(tester.getSize(find.byType(SizedBox).first).width,
          closeTo(100.0, 0.001));

      tester.view.physicalSize = const Size(1200, 900);
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(SizedBox).first).width,
          closeTo(135.0, 0.001));
    });

    testWidgets('num helpers agree with their context counterparts',
        (tester) async {
      late double viaNum;
      late double viaContext;

      await pumpAt(
        tester,
        const Size(450, 900),
        Builder(
          builder: (context) {
            viaNum = 100.w(context);
            viaContext = context.w(100);
            return const SizedBox.shrink();
          },
        ),
      );

      expect(viaNum, viaContext);
      // 450 / 390 = 1.1538..., inside the 0.8–1.35 clamp.
      expect(viaNum, closeTo(115.384, 0.01));
    });
  });

  group('scale engine boundaries', () {
    const engine = MagicScaleEngine(designSize: Size(390, 844));

    test('width factor clamps at both ends', () {
      expect(engine.widthFactor(100), 0.8);
      expect(engine.widthFactor(390), 1.0);
      expect(engine.widthFactor(3840), 1.35);
    });

    test('font factor is damped relative to box scaling', () {
      // factor 1.35 damped by 0.6 => 1 + 0.35 * 0.6 = 1.21
      expect(engine.fontFactor(3840), closeTo(1.21, 0.0001));
      expect(engine.scaleFont(baseSize: 16, viewportWidth: 3840),
          closeTo(19.36, 0.0001));
    });

    test('fixed mode disables all scaling', () {
      const fixed = MagicScaleEngine(sizingMode: MagicSizingMode.fixed);
      expect(fixed.widthFactor(3840), 1.0);
      expect(fixed.scale(base: 100, factor: 2.0), 100.0);
      expect(fixed.scaleFont(baseSize: 16, viewportWidth: 3840), 16.0);
    });

    test('fluid mode is unclamped', () {
      const fluid = MagicScaleEngine(
        designSize: Size(390, 844),
        sizingMode: MagicSizingMode.fluid,
      );
      expect(fluid.widthFactor(780), closeTo(2.0, 0.0001));
    });

    test('degenerate viewports fall back to a factor of 1', () {
      expect(engine.widthFactor(0), 1.0);
      expect(engine.widthFactor(-50), 1.0);
      expect(engine.widthFactor(double.infinity), 1.0);
      expect(engine.widthFactor(double.nan), 1.0);
    });

    test('inverted min/max bounds are tolerated, not thrown', () {
      expect(engine.scale(base: 20, factor: 1.0, min: 30, max: 10),
          inInclusiveRange(10, 30));
    });
  });

  group('fluid typography', () {
    testWidgets('headline sizes grow with the viewport', (tester) async {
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

      expect(desktop, greaterThan(phone),
          reason: 'fluid typography must actually change the ambient theme');
    });

    testWidgets('body text grows far less than headings', (tester) async {
      late double bodyPhone, headPhone, bodyWide, headWide;

      await pumpAt(
        tester,
        const Size(390, 900),
        Builder(
          builder: (context) {
            final t = Theme.of(context).textTheme;
            bodyPhone = t.bodyMedium!.fontSize!;
            headPhone = t.displayLarge!.fontSize!;
            return const SizedBox.shrink();
          },
        ),
      );
      await pumpAt(
        tester,
        const Size(1440, 900),
        Builder(
          builder: (context) {
            final t = Theme.of(context).textTheme;
            bodyWide = t.bodyMedium!.fontSize!;
            headWide = t.displayLarge!.fontSize!;
            return const SizedBox.shrink();
          },
        ),
      );

      expect(headWide / headPhone, greaterThan(bodyWide / bodyPhone));
    });

    testWidgets('systemOnly policy leaves the theme alone', (tester) async {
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
          config: const MagicAdaptiveConfig(
            typographyPolicy: MagicTypographyPolicy.systemOnly,
          ),
        );
        return size;
      }

      expect(await headlineAt(390), await headlineAt(1440));
    });

    test('resolver is a no-op when range is zero', () {
      const base = TextTheme(bodyMedium: TextStyle(fontSize: 14));
      final resolved = FluidTextTheme.resolve(
        base: base,
        viewportWidth: 1440,
        range: 0.0,
      );
      expect(resolved.bodyMedium!.fontSize, 14);
    });

    test('resolver preserves styles that declare no size', () {
      const base =
          TextTheme(bodyMedium: TextStyle(fontWeight: FontWeight.w700));
      final resolved = FluidTextTheme.resolve(base: base, viewportWidth: 1440);
      expect(resolved.bodyMedium!.fontSize, isNull);
      expect(resolved.bodyMedium!.fontWeight, FontWeight.w700);
    });

    test('typography tokens do not bake in the text scaler', () {
      final tokens = MagicTypographyTokens.fromViewport(viewportWidth: 360);
      expect(tokens.bodyLarge.fontSize, 15.0);
    });
  });

  group('graceful degradation', () {
    testWidgets('helpers fall back to MediaQuery without the engine',
        (tester) async {
      late double width;
      late bool scoped;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (context) {
                width = context.screenWidth;
                scoped = context.magicResolution.isScoped;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      expect(width, 800);
      expect(scoped, isFalse);
    });
  });
}
