import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

import '_context_sizing_helper.dart';

class _ResizeStatefulProbe extends StatefulWidget {
  const _ResizeStatefulProbe();

  @override
  State<_ResizeStatefulProbe> createState() => _ResizeStatefulProbeState();
}

class _ResizeStatefulProbeState extends State<_ResizeStatefulProbe> {
  int taps = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        TextButton(
          onPressed: () => setState(() => taps++),
          child: Text('taps:$taps'),
        ),
        Container(
          key: const ValueKey<String>('plain_box'),
          width: 120.w,
          height: 40.h,
          padding: 24.pt + 16.px,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Text('Hi', style: TextStyle(fontSize: 16.f)),
        ),
        MGContainer(
          key: const ValueKey<String>('mg_box'),
          padding: 24.pt + 16.px,
          child: SizedBox(width: 120.w, height: 40.h),
        ),
      ],
    );
  }
}

void main() {
  setUp(MagicAdaptiveRegistry.reset);
  tearDown(MagicAdaptiveRegistry.reset);

  testWidgets(
      '1.w scales pixels (never full width); vw/vh and wp/hp share screen',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);

    late double w1;
    late double w12;
    late double h24;
    late double f24;
    late double r12;
    late double vwHalf;
    late double wpHalf;
    late double vhQuarter;
    late double hpQuarter;

    late double ctxW1;
    late double ctxW12;
    late double ctxH24;
    late double ctxF24;
    late double ctxR12;

    await tester.pumpWidget(
      MaterialApp(
        builder: MagicAdaptive.builder(),
        home: Builder(
          builder: (context) {
            w1 = 1.w;
            w12 = 12.w;
            h24 = 24.h;
            f24 = 24.f;
            r12 = 12.r;
            vwHalf = 0.5.vw;
            wpHalf = 50.wp;
            vhQuarter = 0.25.vh;
            hpQuarter = 25.hp;

            final ctxValues = readContextScaledValues(context);
            ctxW1 = ctxValues['w1']! as double;
            ctxW12 = ctxValues['w12']! as double;
            ctxH24 = ctxValues['h24']! as double;
            ctxF24 = ctxValues['f24']! as double;
            ctxR12 = ctxValues['r12']! as double;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(w1, lessThan(10.0));
    expect(w1, closeTo(ctxW1, 1e-6));
    expect(w12, closeTo(ctxW12, 1e-6));
    expect(h24, closeTo(ctxH24, 1e-6));
    expect(f24, closeTo(ctxF24, 1e-6));
    expect(r12, closeTo(ctxR12, 1e-6));
    expect(vwHalf, 390.0);
    expect(wpHalf, 390.0);
    expect(vhQuarter, 422.0);
    expect(hpQuarter, 422.0);
  });

  testWidgets(
      'padding/margin getters (.p .pt .pb .pl .pr .px .py .ps .pe) and + combine',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    late EdgeInsets allP;
    late EdgeInsets combined;
    late EdgeInsetsGeometry mixedDirectional;
    late EdgeInsets ctxCombined;

    await tester.pumpWidget(
      MaterialApp(
        builder: MagicAdaptive.builder(),
        home: Builder(
          builder: (context) {
            allP = 16.p;
            combined = 24.pt + 16.px + 8.pb + 4.pl + 2.pr + 10.py;
            mixedDirectional = 24.ps + 12.pe + 8.pt;
            ctxCombined =
                readContextScaledValues(context)['combined']! as EdgeInsets;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(allP, const EdgeInsets.all(16.0));
    expect(combined.top, closeTo(34.0, 1e-6));
    expect(combined.bottom, closeTo(18.0, 1e-6));
    expect(combined.left, closeTo(20.0, 1e-6));
    expect(combined.right, closeTo(18.0, 1e-6));
    expect(mixedDirectional, isA<EdgeInsetsGeometry>());
    expect(
        ctxCombined, const EdgeInsets.only(top: 24.0, left: 16.0, right: 16.0));
  });

  testWidgets(
      'both styles work together, update on resize & rotation without losing State, and do not double-scale',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        builder: MagicAdaptive.builder(),
        home: Scaffold(body: _ResizeStatefulProbe()),
      ),
    );

    await tester.tap(find.text('taps:0'));
    await tester.pump();
    expect(find.text('taps:1'), findsOneWidget);

    final initialSize =
        tester.getSize(find.byKey(const ValueKey<String>('plain_box')));
    expect(initialSize.width, closeTo(120.0, 1e-6));

    // MGContainer padding is not double-scaled: 16.px == 16 left + 16 right.
    final mgPadding = tester.widget<Padding>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('mg_box')),
        matching: find.byType(Padding),
      ),
    );
    expect(mgPadding.padding, 24.pt + 16.px);

    // Resize and rotate (390x844 -> 1024x768).
    tester.view.physicalSize = const Size(1024, 768);
    await tester.pump();

    expect(find.text('taps:1'), findsOneWidget);
    final resizedSize =
        tester.getSize(find.byKey(const ValueKey<String>('plain_box')));
    expect(resizedSize.width, greaterThan(initialSize.width));
    expect(resizedSize.height, lessThan(initialSize.height));
  });
}
