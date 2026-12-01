@Tags(<String>['screenshots'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/demo/app_templates_suite.dart';
import 'package:magic_adaptive_ui_example/demo/component_gallery.dart';
import 'package:magic_adaptive_ui_example/demo/ecommerce_demo.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(() async => loadTestFonts());

  Future<void> captureFrame(
    WidgetTester tester,
    String fileName,
    Widget child, {
    required Size size,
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
      matchesGoldenFile('screenshots/gif_frames/$fileName'),
    );
  }

  testWidgets('render gallery responsive frames', (tester) async {
    await captureFrame(
      tester,
      'gallery_1_mobile.png',
      const MagicComponentGallery(),
      size: const Size(390, 844),
      brightness: Brightness.light,
    );
  });

  testWidgets('render gallery tablet frame', (tester) async {
    await captureFrame(
      tester,
      'gallery_2_tablet.png',
      const MagicComponentGallery(),
      size: const Size(768, 960),
      brightness: Brightness.light,
    );
  });

  testWidgets('render gallery desktop light frame', (tester) async {
    await captureFrame(
      tester,
      'gallery_3_desktop.png',
      const MagicComponentGallery(),
      size: const Size(1280, 860),
      brightness: Brightness.light,
    );
  });

  testWidgets('render gallery desktop dark frame', (tester) async {
    await captureFrame(
      tester,
      'gallery_4_desktop_dark.png',
      const MagicComponentGallery(),
      size: const Size(1280, 860),
      brightness: Brightness.dark,
    );
  });

  testWidgets('render saas responsive frames', (tester) async {
    await captureFrame(
      tester,
      'saas_1_mobile.png',
      const SaasAnalyticsTemplate(),
      size: const Size(390, 844),
    );
  });

  testWidgets('render saas tablet frame', (tester) async {
    await captureFrame(
      tester,
      'saas_2_tablet.png',
      const SaasAnalyticsTemplate(),
      size: const Size(768, 960),
    );
  });

  testWidgets('render saas desktop frame', (tester) async {
    await captureFrame(
      tester,
      'saas_3_desktop.png',
      const SaasAnalyticsTemplate(),
      size: const Size(1280, 860),
    );
  });

  testWidgets('render ecom mobile frame', (tester) async {
    await captureFrame(
      tester,
      'ecom_1_mobile.png',
      const EcommerceStoreScreen(),
      size: const Size(390, 844),
      preset: MagicPreset.modern,
    );
  });

  testWidgets('render ecom tablet frame', (tester) async {
    await captureFrame(
      tester,
      'ecom_2_tablet.png',
      const EcommerceStoreScreen(),
      size: const Size(768, 960),
      preset: MagicPreset.modern,
    );
  });

  testWidgets('render ecom desktop frame', (tester) async {
    await captureFrame(
      tester,
      'ecom_3_desktop.png',
      const EcommerceStoreScreen(),
      size: const Size(1280, 860),
      preset: MagicPreset.modern,
    );
  });
}
