import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/demo/app_templates_suite.dart';
import 'package:magic_adaptive_ui_example/demo/component_gallery.dart';

void main() {
  Future<void> verifyScreen(
    WidgetTester tester,
    Widget screen,
    Size size,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: MagicThemeFactory.createTheme(
          preset: MagicPreset.modernFintech,
          brightness: Brightness.light,
        ),
        builder: MagicAdaptive.builder(),
        home: Scaffold(body: screen),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  }

  testWidgets('MagicComponentGallery renders on mobile and desktop', (
    tester,
  ) async {
    await verifyScreen(
      tester,
      const MagicComponentGallery(),
      const Size(390, 844),
    );
    await verifyScreen(
      tester,
      const MagicComponentGallery(),
      const Size(1280, 800),
    );
  });

  testWidgets(
    'SaasAnalyticsTemplate, ClinicBookingTemplate, LearningHubTemplate render cleanly',
    (tester) async {
      for (final screen in const <Widget>[
        SaasAnalyticsTemplate(),
        ClinicBookingTemplate(),
        LearningHubTemplate(),
      ]) {
        await verifyScreen(tester, screen, const Size(390, 844));
        await verifyScreen(tester, screen, const Size(1280, 800));
      }
    },
  );
}
