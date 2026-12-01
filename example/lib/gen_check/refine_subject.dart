// GENERATED SCAFFOLD — review before use.
//
// Produced by tool/screenshot_to_flutter.py from:
//   example/test/screenshots/01_mobile_modern_light.png  (390x844, portrait)
//
// What was MEASURED from the image:
//   background #FAF8FF   surface #C8C6CC   accent #4A5D91
//   corner radius ~11px   surfaces outlined
//   4 card-like region(s), about 3 per row
//   bottom navigation: yes, 5 destination(s)
//
// Text was READ from the image by apple-vision:
//   headings, metric labels and navigation names are reproduced as
//   static chrome. Metric VALUES are application data, so they are
//   emitted as placeholder fields marked `TODO: bind` rather than
//   written into the widget tree.
//   Region roles: 1 panel, 1 stat, 2 unknown
//
// What is still NOT known, and is marked TODO below:
//   every binding to live data, the real icons, and the content of any region
//   that could not be classified. This file is a styled shell, not a
//   replacement for your screen. Move your existing widgets into it; never
//   paste values read off the screenshot over live data.
//   - A bottom navigation bar was not visible by colour, but the bottom row of text reads as destinations; treating it as one.
//   - Navigation: geometry counted 0 item(s), OCR read 5 label(s) (Overview, Catalog, Reports, Inbox, Design). Using the labels.
//   - 2 of 4 region(s) could not be classified and are emitted as placeholders.

import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// The brightness the reference screenshot was designed in, from the measured
/// page luminance. The measured palette is applied only at this brightness;
/// the other one falls back to the preset's own colours.
const Brightness refinesubjectBrightness = Brightness.light;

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
ThemeData refinesubjectTheme(Brightness brightness, {String? fontFamily}) {
  final base = MagicThemeFactory.createTheme(
    preset: MagicPreset.premiumSaaS,
    brightness: brightness,
    fontFamily: fontFamily,
    seedColor: const Color(0xFF4A5D91),
    tokens: (t) => t.copyWith(radiusLarge: 11, radiusMedium: 7, outlined: true),
  );
  if (brightness != refinesubjectBrightness) return base;

  // Page and card colours measured from the reference. A preset supplies a
  // harmonious default pair, but the reference's own pair is the thing being
  // matched, and on this image the two differ by only a few steps -- exactly
  // the kind of distinction a generated palette loses.
  const page = Color(0xFFFAF8FF);
  const card = Color(0xFFC8C6CC);
  return base.copyWith(
    scaffoldBackgroundColor: page,
    colorScheme: base.colorScheme.copyWith(
      surface: page,
      surfaceContainerLowest: card,
    ),
    cardTheme: base.cardTheme.copyWith(color: card),
  );
}

class RefineSubject extends StatefulWidget {
  const RefineSubject({super.key});

  @override
  State<RefineSubject> createState() => _RefineSubjectState();
}

class _RefineSubjectState extends State<RefineSubject> {
  int _navIndex = 0;

  @override
  Widget build(BuildContext context) {
    // MagicAdaptiveApp sits below the Theme and resolves fluid typography
    // against the real viewport, so headings grow on a desktop window while
    // body copy holds its reading size. Without it this screen would paint
    // phone-sized type on a 1920px display.
    return MagicAdaptiveApp(
      child: AdaptiveScaffold(
        // Destinations: labels read from the screenshot.
        // Icons are guessed from each label's wording, not from the image.
        // AdaptiveScaffold renders these as a bottom bar on a phone, a rail on
        // a tablet and a permanent side drawer on a desktop window.
        destinations: const <AdaptiveNavigationDestination>[
          AdaptiveNavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: 'Overview',
          ),
          AdaptiveNavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Catalog',
          ),
          AdaptiveNavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Reports',
          ),
          AdaptiveNavigationDestination(
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(Icons.inbox),
            label: 'Inbox',
          ),
          AdaptiveNavigationDestination(
            icon: Icon(Icons.palette_outlined),
            selectedIcon: Icon(Icons.palette),
            label: 'Design',
          ),
        ],
        selectedIndex: _navIndex,
        onSelectedIndexChange: (i) => setState(() => _navIndex = i),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(12),
          child: AdaptiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    FluidText('Overview', role: FluidTextRole.headlineSmall),
                    const MagicGapBox(height: 4),
                    FluidText(
                      'Performance across your workspace for the last 30 days.',
                      role: FluidTextRole.bodyMedium,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const MagicGapBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    MagicPanel(
                      title: 'Ü Export',
                      // TODO: move the existing subtree for this panel here.
                      child: const SizedBox.shrink(),
                    ),
                    const MagicGapBox(height: 16),
                    // icon block measured 20x19 at (29,785); its content was NOT
                    // identified. Replace this placeholder with the real widget.
                    MagicEmptyState(
                      icon: Icons.widgets_outlined,
                      title: 'Unidentified icon region',
                      message:
                          'Measured 20x19 in the reference. Nothing was invented for it.',
                    ),
                    const MagicGapBox(height: 16),
                    // UNSUPPORTED region 18x19 at (108,785): no title or rows were recognised,
                    const MagicGapBox(height: 16),
                    // icon block measured 18x19 at (264,785); its content was NOT
                    // identified. Replace this placeholder with the real widget.
                    MagicEmptyState(
                      icon: Icons.widgets_outlined,
                      title: 'Unidentified icon region',
                      message:
                          'Measured 18x19 in the reference. Nothing was invented for it.',
                    ),
                  ],
                ),
                const MagicGapBox(height: 24),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FluidText(
                        '#F Filters',
                        role: FluidTextRole.titleMedium,
                      ),
                    ),
                  ],
                ),
                const MagicGapBox(height: 24),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FluidText(
                        '+12.4%',
                        role: FluidTextRole.titleMedium,
                      ),
                    ),
                  ],
                ),
                const MagicGapBox(height: 24),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FluidText(
                        '\$48,260',
                        role: FluidTextRole.titleMedium,
                      ),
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
