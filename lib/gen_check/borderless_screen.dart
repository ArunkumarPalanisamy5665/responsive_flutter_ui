// GENERATED SCAFFOLD — review before use.
//
// Produced by tool/screenshot_to_flutter.py from:
//   example/test/screenshots/02_mobile_modern_dark.png  (390x844, portrait)
//
// What was MEASURED from the image:
//   background #121318   surface #0D0E13   accent #414658
//   corner radius ~8px   surfaces outlined
//   1 card-like region(s), about 1 per row
//   bottom navigation: yes, 5 destination(s)
//
// Text was READ from the image by apple-vision:
//   headings, metric labels and navigation names are reproduced as
//   static chrome. Metric VALUES are application data, so they are
//   emitted as placeholder fields marked `TODO: bind` rather than
//   written into the widget tree.
//   Region roles: 1 panel, 4 stat
//
// What is still NOT known, and is marked TODO below:
//   every binding to live data, the real icons, and the content of any region
//   that could not be classified. This file is a styled shell, not a
//   replacement for your screen. Move your existing widgets into it; never
//   paste values read off the screenshot over live data.
//   - A bottom navigation bar was not visible by colour, but the bottom row of text reads as destinations; treating it as one.
//   - Card fill re-measured from inside the recovered regions: #B3C5FF -> #0D0E13. The pixel pass had picked the most common non-page colour, which on this image is not a surface.
//   - No distinct card fill was found (1 region(s) by colour), so 6 region(s) were recovered from the text layout instead. Their bounds are inferred from where the text is, not measured from an edge, and the corner radius is the page default rather than a measurement.
//   - Navigation: geometry counted 0 item(s), OCR read 5 label(s) (Overview, Catalog, Reports, Inbox, Design). Using the labels.

import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// The brightness the reference screenshot was designed in, from the measured
/// page luminance. The measured palette is applied only at this brightness;
/// the other one falls back to the preset's own colours.
const Brightness borderlessscreenBrightness = Brightness.dark;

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
ThemeData borderlessscreenTheme(Brightness brightness, {String? fontFamily}) {
  final base = MagicThemeFactory.createTheme(
    preset: MagicPreset.premiumSaaS,
    brightness: brightness,
    fontFamily: fontFamily,
    seedColor: const Color(0xFF414658),
    tokens: (t) => t.copyWith(radiusLarge: 8, radiusMedium: 4, outlined: true),
  );
  if (brightness != borderlessscreenBrightness) return base;

  // Page and card colours measured from the reference. A preset supplies a
  // harmonious default pair, but the reference's own pair is the thing being
  // matched, and on this image the two differ by only a few steps -- exactly
  // the kind of distinction a generated palette loses.
  const page = Color(0xFF121318);
  const card = Color(0xFF0D0E13);
  return base.copyWith(
    scaffoldBackgroundColor: page,
    colorScheme: base.colorScheme.copyWith(
      surface: page,
      surfaceContainerLowest: card,
    ),
    cardTheme: base.cardTheme.copyWith(color: card),
  );
}

class BorderlessScreen extends StatefulWidget {
  const BorderlessScreen({super.key});

  @override
  State<BorderlessScreen> createState() => _BorderlessScreenState();
}

class _BorderlessScreenState extends State<BorderlessScreen> {
  int _navIndex = 0;

  // Placeholder data read from the reference image, kept here so it is
  // obvious what still needs binding. Replace each with your real
  // source; do not ship these values.
  // TODO: bind — Total revenue value
  final String totalRevenueValue = '\$48,260';
  // TODO: bind — Total revenue delta
  final String totalRevenueDelta = '+12.4%';
  // TODO: bind — Active users value
  final String activeUsersValue = '3,842';
  // TODO: bind — Active users delta
  final String activeUsersDelta = '+5.1%';
  // TODO: bind — Conversion value
  final String conversionValue = '4.7%';
  // TODO: bind — Conversion delta
  final String conversionDelta = '-0.3%';
  // TODO: bind — Avg. session value
  final String avgSessionValue = '6m 12s';
  // TODO: bind — Avg. session delta
  final String avgSessionDelta = '+48s';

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
                SmartFlex(
                  collapseBreakpoint: 560,
                  gap: 12,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SmartFlexItem(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          FluidText(
                            'Overview',
                            role: FluidTextRole.headlineSmall,
                          ),
                          const MagicGapBox(height: 4),
                          FluidText(
                            'Performance across your workspace for the last 30 days.',
                            role: FluidTextRole.bodyMedium,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                    SmartFlexItem(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          OutlinedButton.icon(
                            // TODO: wire this action.
                            onPressed: () {},
                            icon: Icon(Icons.tune),
                            label: Text('Filters'),
                          ),
                          OutlinedButton.icon(
                            // TODO: wire this action.
                            onPressed: () {},
                            icon: Icon(Icons.tune),
                            label: Text('Export'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const MagicGapBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SmartGrid(
                      minItemWidth: 163,
                      spacing: 16,
                      runSpacing: 16,
                      balanceRows: true,
                      sizing: SmartGridSizing.intrinsic,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: <Widget>[
                        MagicStatCard(
                          label: 'Total revenue',
                          value: totalRevenueValue,
                          icon: Icons.payments,
                          tone: MagicTone.success,
                          delta: totalRevenueDelta,
                          deltaTone: MagicTone.success,
                        ),
                        MagicStatCard(
                          label: 'Active users',
                          value: activeUsersValue,
                          icon: Icons.group_outlined,
                          tone: MagicTone.info,
                          delta: activeUsersDelta,
                          deltaTone: MagicTone.success,
                        ),
                        MagicStatCard(
                          label: 'Conversion',
                          value: conversionValue,
                          icon: Icons.percent,
                          tone: MagicTone.warning,
                          delta: conversionDelta,
                          deltaTone: MagicTone.danger,
                        ),
                        MagicStatCard(
                          label: 'Avg. session',
                          value: avgSessionValue,
                          icon: Icons.schedule,
                          tone: MagicTone.info,
                          delta: avgSessionDelta,
                          deltaTone: MagicTone.success,
                        ),
                      ],
                    ),
                    const MagicGapBox(height: 16),
                    MagicPanel(
                      title: 'Recent activity',
                      // TODO: replace these rows with your real collection.
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('View all'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('88'),
                          ),
                        ],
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
