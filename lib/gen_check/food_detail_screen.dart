// GENERATED SCAFFOLD — review before use.
//
// Produced by tool/screenshot_to_flutter.py from:
//   /tmp/food_screen2_detail.png  (355x720, portrait)
//
// What was MEASURED from the image:
//   background #C9D3DC   surface #FEFEFE   accent #FCC912
//   corner radius ~0px   surfaces outlined
//   1 card-like region(s), about 1 per row
//   bottom navigation: none detected
//
// Text was READ from the image by apple-vision:
//   headings, metric labels and navigation names are reproduced as
//   static chrome. Metric VALUES are application data, so they are
//   emitted as placeholder fields marked `TODO: bind` rather than
//   written into the widget tree.
//   Region roles: 3 panel
//
// What is still NOT known, and is marked TODO below:
//   every binding to live data, the real icons, and the content of any region
//   that could not be classified. This file is a styled shell, not a
//   replacement for your screen. Move your existing widgets into it; never
//   paste values read off the screenshot over live data.
//   - No distinct card fill was found (1 region(s) by colour), so 3 region(s) were recovered from the text layout instead. Their bounds are inferred from where the text is, not measured from an edge, and the corner radius is the page default rather than a measurement.

import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// The brightness the reference screenshot was designed in, from the measured
/// page luminance. The measured palette is applied only at this brightness;
/// the other one falls back to the preset's own colours.
const Brightness fooddetailscreenBrightness = Brightness.light;

/// Theme matching the reference screenshot.
///
/// The preset was chosen by scoring the measured radius and surface treatment
/// against each built-in preset; the seed is the accent colour sampled from
/// the image.
///
/// [fontFamily] is left null by default, which means the platform font. Pass
/// your brand family to apply it everywhere, including button labels. Widget
/// tests that capture this screen should pass a family they have registered,
/// since a null family has no font to fall back to under the test renderer.
ThemeData fooddetailscreenTheme(Brightness brightness, {String? fontFamily}) {
  final base = MagicThemeFactory.createTheme(
    preset: MagicPreset.luxuryMinimal,
    brightness: brightness,
    fontFamily: fontFamily,
    seedColor: const Color(0xFFFCC912),
    tokens: (t) => t.copyWith(radiusLarge: 0, radiusMedium: 2, outlined: true),
  );
  if (brightness != fooddetailscreenBrightness) return base;

  // Page and card colours measured from the reference. A preset supplies a
  // harmonious default pair, but the reference's own pair is the thing being
  // matched, and on this image the two differ by only a few steps -- exactly
  // the kind of distinction a generated palette loses.
  const page = Color(0xFFC9D3DC);
  const card = Color(0xFFFEFEFE);
  return base.copyWith(
    scaffoldBackgroundColor: page,
    colorScheme: base.colorScheme.copyWith(
      surface: page,
      surfaceContainerLowest: card,
    ),
    cardTheme: base.cardTheme.copyWith(color: card),
  );
}

class FoodDetailScreen extends StatefulWidget {
  const FoodDetailScreen({super.key});

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  @override
  Widget build(BuildContext context) {
    // MagicAdaptiveApp sits below the Theme and resolves fluid typography
    // against the real viewport, so headings grow on a desktop window while
    // body copy holds its reading size. Without it this screen would paint
    // phone-sized type on a 1920px display.
    return MagicAdaptiveApp(
      child: Scaffold(
        body: SingleChildScrollView(
          padding: EdgeInsets.all(12),
          child: AdaptiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SmartGrid(
                  minItemWidth: 300,
                  spacing: 16,
                  runSpacing: 16,
                  balanceRows: true,
                  sizing: SmartGridSizing.intrinsic,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: <Widget>[
                    MagicPanel(
                      title: 'Primavera',
                      // TODO: replace these rows with your real collection.
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Pizza'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('\$5.99'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Size'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Medium 14"'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Crust'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Thin Crust'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Delivery in'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('30 min'),
                          ),
                        ],
                      ),
                    ),
                    MagicPanel(
                      title: 'Ingredients',
                      // TODO: move the existing subtree for this panel here.
                      child: const SizedBox.shrink(),
                    ),
                    MagicPanel(
                      title: 'Place an Order ›',
                      // TODO: move the existing subtree for this panel here.
                      child: const SizedBox.shrink(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
