@Tags(<String>['screenshots'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fonts.dart';

import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/main.dart';

/// Renders the real example application and writes PNGs of it.
///
/// These are genuine rasterisations of the shipped widget tree, produced by the
/// Flutter engine in test mode — not mockups. Regenerate with:
///
/// ```sh
/// cd example && flutter test --update-goldens test/screenshots_test.dart
/// ```
///
/// Output lands in `example/test/screenshots/`, deliberately separate from the
/// published assets in `doc/screenshots/` so nothing is overwritten without a
/// decision to promote it.
///
/// Real fonts are loaded from the Flutter SDK cache; without them the test
/// renderer substitutes a placeholder font and every glyph becomes a filled
/// box, which would make the images worthless as a visual review.
void main() {
  setUpAll(() async {
    await loadTestFonts();
  });

  const scenarios = <_Shot>[
    _Shot(
      '01_mobile_modern_light',
      Size(390, 844),
      MagicPreset.modern,
      Brightness.light,
    ),
    _Shot(
      '02_mobile_modern_dark',
      Size(390, 844),
      MagicPreset.modern,
      Brightness.dark,
    ),
    _Shot(
      '03_tablet_modern_light',
      Size(834, 1112),
      MagicPreset.modern,
      Brightness.light,
    ),
    _Shot(
      '04_desktop_modern_light',
      Size(1440, 900),
      MagicPreset.modern,
      Brightness.light,
    ),
    _Shot(
      '05_desktop_modern_dark',
      Size(1440, 900),
      MagicPreset.modern,
      Brightness.dark,
    ),
    _Shot(
      '06_desktop_premium_light',
      Size(1440, 900),
      MagicPreset.premium,
      Brightness.light,
    ),
    _Shot(
      '07_desktop_minimal_light',
      Size(1440, 900),
      MagicPreset.minimal,
      Brightness.light,
    ),
    _Shot(
      '08_desktop_enterprise_dark',
      Size(1440, 900),
      MagicPreset.enterprise,
      Brightness.dark,
    ),
    _Shot(
      '11_desktop_premium_saas_light',
      Size(1440, 900),
      MagicPreset.premiumSaaS,
      Brightness.light,
    ),
    _Shot(
      '12_mobile_premium_saas_light',
      Size(390, 844),
      MagicPreset.premiumSaaS,
      Brightness.light,
    ),
    _Shot(
      '13_desktop_premium_saas_dark',
      Size(1440, 900),
      MagicPreset.premiumSaaS,
      Brightness.dark,
    ),
    _Shot(
      '14_desktop_luxury_minimal_light',
      Size(1440, 900),
      MagicPreset.luxuryMinimal,
      Brightness.light,
    ),
    _Shot(
      '15_desktop_modern_fintech_light',
      Size(1440, 900),
      MagicPreset.modernFintech,
      Brightness.light,
    ),
    _Shot(
      '16_tablet_premium_saas_light',
      Size(834, 1112),
      MagicPreset.premiumSaaS,
      Brightness.light,
    ),
  ];

  for (final shot in scenarios) {
    testWidgets('screenshot ${shot.name}', (tester) async {
      await _pump(tester, shot);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screenshots/${shot.name}.png'),
      );
    });
  }

  testWidgets('screenshot 09_desktop_grid_tab', (tester) async {
    await _pump(
      tester,
      const _Shot('09', Size(1440, 900), MagicPreset.modern, Brightness.light),
    );

    // Navigate to the Smart Grid tab the way a user would.
    await tester.tap(find.text('Catalog').first);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/09_desktop_grid_tab.png'),
    );
  });

  testWidgets('screenshot 10_mobile_debug_hud', (tester) async {
    await _pump(
      tester,
      const _Shot('10', Size(390, 844), MagicPreset.modern, Brightness.light),
      debug: MagicDebugMode.enabled,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/10_mobile_debug_hud.png'),
    );
  });
}

class _Shot {
  const _Shot(this.name, this.size, this.preset, this.brightness);

  final String name;
  final Size size;
  final MagicPreset preset;
  final Brightness brightness;
}

Future<void> _pump(
  WidgetTester tester,
  _Shot shot, {
  MagicDebugMode debug = MagicDebugMode.none,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = shot.size;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      // fontFamily is supplied explicitly so the loaded Roboto is actually
      // used; a null family would fall back to the placeholder test font.
      theme: MagicThemeFactory.createTheme(
        preset: shot.preset,
        brightness: shot.brightness,
        fontFamily: 'Roboto',
      ),
      builder: MagicAdaptive.builder(
        config: MagicAdaptiveConfig(
          designSize: const Size(390, 844),
          debugMode: debug,
        ),
      ),
      home: HomeScreen(
        currentPreset: shot.preset,
        themeMode: shot.brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        onPresetChanged: (_) {},
        onThemeModeChanged: (_) {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}
