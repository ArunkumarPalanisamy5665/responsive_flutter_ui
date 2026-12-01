import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  group('MagicScaleEngine tests', () {
    const engine = MagicScaleEngine(
      designSize: Size(390, 844),
      minScaleFactor: 0.8,
      maxScaleFactor: 1.35,
    );

    test('widthFactor clamps within bounds', () {
      // Extremely small viewport
      expect(engine.widthFactor(100), 0.8);
      // Base design size
      expect(engine.widthFactor(390), 1.0);
      // Large 4K desktop
      expect(engine.widthFactor(3840), 1.35);
    });

    test('scale clamps base dimension safely', () {
      final scaled = engine.scale(
        base: 20.0,
        factor: 1.2,
        min: 15.0,
        max: 30.0,
      );
      expect(scaled, 24.0);

      // Force min clamp
      final clampedMin = engine.scale(
        base: 20.0,
        factor: 0.5,
        min: 18.0,
        max: 30.0,
      );
      expect(clampedMin, 18.0);
    });

    test('scaleFont returns a geometric size without the text scaler', () {
      // The ambient TextScaler is applied by Flutter at paint time, so the
      // engine must not multiply it in here. See sizing_regression_test.dart.
      expect(engine.scaleFont(baseSize: 16.0, viewportWidth: 390.0), 16.0);

      // 1200 / 390 clamps to 1.35, damped by 0.6 => 1.21
      expect(
        engine.scaleFont(baseSize: 16.0, viewportWidth: 1200.0),
        closeTo(19.36, 0.0001),
      );
    });
  });
}
