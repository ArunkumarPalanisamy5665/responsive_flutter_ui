import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

void main() {
  testWidgets('mg.dart exposes context-free .w, .h, .wp, .hp, .sp, and .gap',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    double? wFrac;
    double? hFrac;
    double? wSubPx;
    double? hSubPx;
    double? wPct;
    double? hPct;
    double? fontSp;
    double? wScaled;

    await tester.pumpWidget(
      MaterialApp(
        builder: MagicAdaptive.builder(),
        home: Scaffold(
          body: Builder(
            builder: (_) {
              wFrac = 0.30.vw;
              hFrac = 0.20.vh;
              wSubPx = 0.30.w;
              hSubPx = 0.20.h;
              wPct = 30.wp;
              hPct = 20.hp;
              fontSp = 16.sp;
              wScaled = 120.w;
              return Container(
                width: 0.30.vw,
                height: 20.hp,
                padding: 16.padAll,
                child: Column(
                  children: <Widget>[
                    Text('Hi', style: TextStyle(fontSize: 16.sp)),
                    8.vGap,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(wFrac, closeTo(300, 0.01));
    expect(hFrac, closeTo(160, 0.01));
    expect(wSubPx, lessThan(1.0));
    expect(hSubPx, lessThan(1.0));
    expect(wPct, closeTo(300, 0.01));
    expect(hPct, closeTo(160, 0.01));
    expect(fontSp, greaterThan(16));
    expect(wScaled, greaterThan(120));
    expect(tester.takeException(), isNull);
  });
}
