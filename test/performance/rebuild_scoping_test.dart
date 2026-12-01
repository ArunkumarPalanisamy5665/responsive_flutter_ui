import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Dragging a desktop window edge changes the viewport on every frame, but the
/// breakpoint class changes at most a few times across the whole gesture.
///
/// Before [MagicAspect] existed, every widget touching the scope rebuilt on
/// every frame: a 60-frame drag cost 59 rebuilds even in a widget whose only
/// question was "is this desktop?". These tests pin the scoping so that
/// regression cannot return quietly.
void main() {
  late int breakpointBuilds;
  late int sizeBuilds;
  late int orientationBuilds;

  setUp(() {
    breakpointBuilds = 0;
    sizeBuilds = 0;
    orientationBuilds = 0;
  });

  Widget harness() => MaterialApp(
        builder: MagicAdaptive.builder(),
        home: Column(
          children: <Widget>[
            Builder(builder: (context) {
              breakpointBuilds++;
              return Text(context.isDesktop ? 'wide' : 'narrow');
            }),
            Builder(builder: (context) {
              sizeBuilds++;
              return SizedBox(width: context.w(100));
            }),
            Builder(builder: (context) {
              orientationBuilds++;
              return Text(context.orientation.name);
            }),
          ],
        ),
      );

  testWidgets('a resize within one breakpoint rebuilds only size readers',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(harness());

    breakpointBuilds = 0;
    sizeBuilds = 0;
    orientationBuilds = 0;

    // 1200 -> 1259 never leaves the `expanded` class and stays landscape.
    for (var w = 1200; w < 1260; w++) {
      tester.view.physicalSize = Size(w.toDouble(), 800);
      await tester.pump();
    }

    expect(sizeBuilds, greaterThan(50),
        reason: 'pixel-dependent widgets must still track the resize');
    expect(breakpointBuilds, 0,
        reason: 'the breakpoint class never changed, so nothing that reads '
            'only the breakpoint should have rebuilt');
    expect(orientationBuilds, 0, reason: 'orientation never changed');
  });

  testWidgets('crossing a breakpoint does rebuild breakpoint readers',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(500, 900);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(harness());
    expect(find.text('narrow'), findsOneWidget);

    breakpointBuilds = 0;

    // Compact -> expanded must propagate.
    tester.view.physicalSize = const Size(1200, 900);
    await tester.pumpAndSettle();

    expect(breakpointBuilds, greaterThan(0));
    expect(find.text('wide'), findsOneWidget);
  });

  testWidgets('rotation rebuilds orientation readers', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(900, 1200);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(harness());
    expect(find.text('portrait'), findsOneWidget);

    orientationBuilds = 0;
    tester.view.physicalSize = const Size(1200, 900);
    await tester.pumpAndSettle();

    expect(orientationBuilds, greaterThan(0));
    expect(find.text('landscape'), findsOneWidget);
  });

  testWidgets('a text-scale change rebuilds only what reads the scaler',
      (tester) async {
    // The scale is changed through the platform dispatcher rather than by
    // re-pumping, because re-pumping rebuilds the parent and would rebuild
    // every child regardless of which aspects it depends on — the test would
    // then prove nothing. Const child widgets keep the parent rebuild out of
    // the picture entirely.
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        builder: MagicAdaptive.builder(),
        home: const Column(
          children: <Widget>[_ScaleReader(), _BreakpointReader()],
        ),
      ),
    );

    _ScaleReader.builds = 0;
    _BreakpointReader.builds = 0;

    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    await tester.pumpAndSettle();

    expect(_ScaleReader.builds, greaterThan(0),
        reason: 'a widget reading the text scaler must follow the setting');
    expect(_BreakpointReader.builds, 0,
        reason: 'the viewport width did not change, so the breakpoint reader '
            'had no reason to rebuild');
  });

  testWidgets('observers are removed on dispose', (tester) async {
    // A leaked WidgetsBindingObserver would keep firing after teardown.
    await tester.pumpWidget(
      MaterialApp(builder: MagicAdaptive.builder(), home: const Text('x')),
    );
    await tester.pumpWidget(const MaterialApp(home: Text('replaced')));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(700, 700);
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('replaced'), findsOneWidget);
  });
}

class _ScaleReader extends StatelessWidget {
  const _ScaleReader();

  static int builds = 0;

  @override
  Widget build(BuildContext context) {
    builds++;
    return Text('${context.magicMetrics.textScaler.scale(10)}');
  }
}

class _BreakpointReader extends StatelessWidget {
  const _BreakpointReader();

  static int builds = 0;

  @override
  Widget build(BuildContext context) {
    builds++;
    return Text(context.breakpoint.name);
  }
}
