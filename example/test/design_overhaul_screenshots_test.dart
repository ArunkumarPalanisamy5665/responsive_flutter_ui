@Tags(<String>['screenshots'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/demo/app_templates_suite.dart';
import 'package:magic_adaptive_ui_example/demo/component_gallery.dart';
import 'package:magic_adaptive_ui_example/demo/ecommerce_demo.dart';
import 'package:magic_adaptive_ui_example/demo/food_delivery_demo.dart';

import 'support/fonts.dart';

const String _stage =
    String.fromEnvironment('OVERHAUL_STAGE', defaultValue: 'before');

void main() {
  setUpAll(() async => loadTestFonts());

  Future<void> captureWidget(
    WidgetTester tester,
    String fileName,
    Widget child, {
    Size size = const Size(1280, 900),
    MagicPreset preset = MagicPreset.premiumSaaS,
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MagicThemeFactory.createTheme(
          preset: preset,
          brightness: brightness,
          fontFamily: 'Plus Jakarta Sans',
        ),
        builder: MagicAdaptive.builder(),
        home: Scaffold(body: child),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/$_stage/$fileName'),
    );
  }

  testWidgets('capture gallery light desktop & mobile', (tester) async {
    await captureWidget(
      tester,
      'gallery_desktop_light.png',
      const MagicComponentGallery(),
      size: const Size(1280, 900),
      preset: MagicPreset.premiumSaaS,
      brightness: Brightness.light,
    );
  });

  testWidgets('capture gallery dark desktop', (tester) async {
    await captureWidget(
      tester,
      'gallery_desktop_dark.png',
      const MagicComponentGallery(),
      size: const Size(1280, 900),
      preset: MagicPreset.premiumSaaS,
      brightness: Brightness.dark,
    );
  });

  testWidgets('capture gallery light mobile', (tester) async {
    await captureWidget(
      tester,
      'gallery_mobile_light.png',
      const MagicComponentGallery(),
      size: const Size(390, 844),
      preset: MagicPreset.modernFintech,
      brightness: Brightness.light,
    );
  });

  testWidgets('capture templates', (tester) async {
    await captureWidget(
      tester,
      'template_saas_desktop.png',
      const SaasAnalyticsTemplate(),
      size: const Size(1280, 860),
      preset: MagicPreset.premiumSaaS,
    );
    await captureWidget(
      tester,
      'template_clinic_desktop.png',
      const ClinicBookingTemplate(),
      size: const Size(1280, 860),
      preset: MagicPreset.modern,
    );
    await captureWidget(
      tester,
      'template_learning_desktop.png',
      const LearningHubTemplate(),
      size: const Size(1280, 860),
      preset: MagicPreset.modernFintech,
    );
    await captureWidget(
      tester,
      'template_ecom_desktop.png',
      const EcommerceStoreScreen(),
      size: const Size(1280, 860),
      preset: MagicPreset.luxuryMinimal,
    );
    await captureWidget(
      tester,
      'template_food_mobile.png',
      const FoodHomeScreen(),
      size: const Size(390, 844),
      preset: MagicPreset.modern,
    );
  });
}
