import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: MGTheme.createTheme(
      preset: MGPreset.modern,
      brightness: Brightness.light,
    ),
    builder: MGAdaptive.builder(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('MGTrendChart / MagicTrendChart renders series and legend', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MGTrendChart(
          series: <MagicTrendSeries>[
            MagicTrendSeries(
              name: 'Solar',
              values: <double>[1.2, 2.5, 3.8, 2.9],
              color: Colors.amber,
            ),
          ],
          xLabels: <String>['06:00', '09:00', '12:00', '15:00'],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(MagicTrendChart), findsOneWidget);
    expect(find.text('Solar'), findsOneWidget);
  });

  testWidgets('MGDeviceTile / MagicDeviceTile renders row and grid variants', (
    tester,
  ) async {
    var toggled = false;

    await tester.pumpWidget(
      _wrap(
        Column(
          children: <Widget>[
            MGDeviceTile(
              name: 'Heat Pump',
              icon: Icons.heat_pump,
              reading: '2.4 kW',
              subtitle: 'Living room',
              isActive: true,
              onToggle: (v) => toggled = v,
            ),
            const MGDeviceTile(
              name: 'EV Charger',
              icon: Icons.ev_station,
              reading: '7.2 kW',
              variant: MagicDeviceTileVariant.grid,
              shareFraction: 0.65,
            ),
          ],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(MagicDeviceTile), findsNWidgets(2));
    expect(find.text('Heat Pump'), findsOneWidget);
    expect(find.text('65%'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(toggled, isFalse);
  });
}
