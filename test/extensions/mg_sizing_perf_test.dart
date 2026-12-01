import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

class _ConstSizingWidget extends StatelessWidget {
  const _ConstSizingWidget();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey<String>('const_child_box'),
      width: 120.w,
      height: 40.h,
    );
  }
}

class _ContextSizeProbe extends StatelessWidget {
  const _ContextSizeProbe({required this.onBuild});
  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return SizedBox(width: context.w(120));
  }
}

class _ContextBreakpointProbe extends StatelessWidget {
  const _ContextBreakpointProbe({required this.onBuild});
  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return Text(context.isDesktop ? 'desktop' : 'other');
  }
}

class _MgSizeProbe extends StatelessWidget {
  const _MgSizeProbe({required this.onBuild});
  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return SizedBox(width: 120.w);
  }
}

void main() {
  setUp(MagicAdaptiveRegistry.reset);
  tearDown(MagicAdaptiveRegistry.reset);

  testWidgets(
    'context-free sizing updates on resize inside const widget, LayoutBuilder, and lazy ListView.builder',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      var builtLazyItems = 0;

      await tester.pumpWidget(
        MaterialApp(
          builder: MagicAdaptive.builder(),
          home: Scaffold(
            body: Column(
              children: <Widget>[
                const _ConstSizingWidget(),
                LayoutBuilder(
                  builder: (_, __) => SizedBox(
                    key: const ValueKey<String>('layout_builder_box'),
                    width: 100.w,
                    height: 20.h,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: 500,
                    itemBuilder: (_, index) {
                      builtLazyItems++;
                      return Builder(
                        builder: (_) => SizedBox(
                          key: ValueKey<int>(index),
                          width: 80.w,
                          height: 40.h,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final wConst1 = tester
          .getSize(find.byKey(const ValueKey<String>('const_child_box')))
          .width;
      final wLb1 = tester
          .getSize(find.byKey(const ValueKey<String>('layout_builder_box')))
          .width;
      final hList1 = tester.getSize(find.byKey(const ValueKey<int>(0))).height;
      expect(builtLazyItems, lessThan(40));

      // Resize & rotate (taller height so .h increases too).
      tester.view.physicalSize = const Size(1024, 1400);
      await tester.pump();

      final wConst2 = tester
          .getSize(find.byKey(const ValueKey<String>('const_child_box')))
          .width;
      final wLb2 = tester
          .getSize(find.byKey(const ValueKey<String>('layout_builder_box')))
          .width;
      final hList2 = tester.getSize(find.byKey(const ValueKey<int>(0))).height;

      expect(wConst2, greaterThan(wConst1));
      expect(wLb2, greaterThan(wLb1));
      expect(hList2, greaterThan(hList1));
    },
  );

  testWidgets(
      'measures rebuild counts and elapsed time with and without mg shortcuts',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // 1. Without mg shortcuts (scoped context.* only).
    MagicAdaptiveRegistry.reset();
    tester.view.physicalSize = const Size(1200, 800);
    var scopedSizeBuilds = 0;
    var scopedBpBuilds = 0;

    await tester.pumpWidget(
      MaterialApp(
        builder: MagicAdaptive.builder(),
        home: Column(
          children: <Widget>[
            for (var i = 0; i < 10; i++)
              _ContextSizeProbe(onBuild: () => scopedSizeBuilds++),
            for (var i = 0; i < 10; i++)
              _ContextBreakpointProbe(onBuild: () => scopedBpBuilds++),
          ],
        ),
      ),
    );
    scopedSizeBuilds = 0;
    scopedBpBuilds = 0;

    final swWithout = Stopwatch()..start();
    for (var i = 1; i <= 30; i++) {
      tester.view.physicalSize = Size(1200.0 + i, 800);
      await tester.pump();
    }
    swWithout.stop();

    expect(scopedSizeBuilds, 300);
    expect(scopedBpBuilds, 0);

    // 2. With mg shortcuts (context-free 120.w).
    MagicAdaptiveRegistry.reset();
    tester.view.physicalSize = const Size(1200, 800);
    var mgSizeBuilds = 0;
    var mgBpBuilds = 0;

    await tester.pumpWidget(
      MaterialApp(
        builder: MagicAdaptive.builder(),
        home: Column(
          children: <Widget>[
            for (var i = 0; i < 10; i++)
              _MgSizeProbe(onBuild: () => mgSizeBuilds++),
            for (var i = 0; i < 10; i++)
              _ContextBreakpointProbe(onBuild: () => mgBpBuilds++),
          ],
        ),
      ),
    );
    mgSizeBuilds = 0;
    mgBpBuilds = 0;

    final swWith = Stopwatch()..start();
    for (var i = 1; i <= 30; i++) {
      tester.view.physicalSize = Size(1200.0 + i, 800);
      await tester.pump();
    }
    swWith.stop();

    expect(mgSizeBuilds, greaterThanOrEqualTo(300));
    expect(mgBpBuilds, greaterThan(0));

    debugPrint(
      'PERF(debug-test, 30 frames): '
      'without_mg=[sizeBuilds=$scopedSizeBuilds, bpBuilds=$scopedBpBuilds, ms=${swWithout.elapsedMilliseconds}] '
      'with_mg=[sizeBuilds=$mgSizeBuilds, bpBuilds=$mgBpBuilds, ms=${swWith.elapsedMilliseconds}]',
    );
  });
}
