// GENERATED SCAFFOLD — review before use.
//
// Produced by tool/screenshot_to_flutter.py from:
//   ../example/test/screenshots/04_desktop_modern_light.png  (1440x900, landscape)
//
// What was MEASURED from the image:
//   background #FCFBFE   surface #DEDCE0   accent #4A5D92
//   corner radius ~8px   surfaces outlined
//   1 card-like region(s), about 1 per row
//   bottom navigation: yes, 5 destination(s)
//
// Text was READ from the image by apple-vision:
//   headings, metric labels and navigation names are reproduced as
//   static chrome. Metric VALUES are application data, so they are
//   emitted as placeholder fields marked `TODO: bind` rather than
//   written into the widget tree.
//   Region roles: 1 list, 5 panel, 4 stat
//
// What is still NOT known, and is marked TODO below:
//   every binding to live data, the real icons, and the content of any region
//   that could not be classified. This file is a styled shell, not a
//   replacement for your screen. Move your existing widgets into it; never
//   paste values read off the screenshot over live data.
//   - Side navigation read from the 260px sidebar: 5 destination(s).
//   - No distinct card fill was found (1 region(s) by colour), so 11 region(s) were recovered from the text layout instead. Their bounds are inferred from where the text is, not measured from an edge, and the corner radius is the page default rather than a measurement.
//   - Navigation: geometry counted 0 item(s), OCR read 5 label(s) (Overview, Reports, Inbox, Design, Members). Using the labels.
// A sidebar 260px wide was detected; AdaptiveScaffold renders one
// automatically at the expanded and large breakpoints.

import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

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
ThemeData flatscreenTheme(Brightness brightness, {String? fontFamily}) {
  return MagicThemeFactory.createTheme(
    preset: MagicPreset.premiumSaaS,
    brightness: brightness,
    fontFamily: fontFamily,
    seedColor: const Color(0xFF4A5D92),
    tokens: (t) => t.copyWith(radiusLarge: 8, radiusMedium: 4, outlined: true),
  );
}

class FlatScreen extends StatefulWidget {
  const FlatScreen({super.key});

  @override
  State<FlatScreen> createState() => _FlatScreenState();
}

class _FlatScreenState extends State<FlatScreen> {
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
            section: 'Workspace',
          ),
          AdaptiveNavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Reports',
            section: 'Analyze',
          ),
          AdaptiveNavigationDestination(
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(Icons.inbox),
            label: 'Inbox',
            section: 'Analyze',
          ),
          AdaptiveNavigationDestination(
            icon: Icon(Icons.palette_outlined),
            selectedIcon: Icon(Icons.palette),
            label: 'Design',
            section: 'Settings',
          ),
          AdaptiveNavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Members',
            section: 'Settings',
          ),
        ],
        selectedIndex: _navIndex,
        onSelectedIndexChange: (i) => setState(() => _navIndex = i),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(28),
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
                        ],
                      ),
                    ),
                  ],
                ),
                const MagicGapBox(height: 20),
                SmartGrid(
                  minItemWidth: 300,
                  balanceRows: true,
                  sizing: SmartGridSizing.intrinsic,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: <Widget>[
                    MagicStatCard(
                      label: 'Total revenue',
                      value: totalRevenueValue,
                      icon: Icons.payments,
                      delta: totalRevenueDelta,
                      deltaTone: MagicTone.success,
                    ),
                    MagicStatCard(
                      label: 'Active users',
                      value: activeUsersValue,
                      icon: Icons.group_outlined,
                      delta: activeUsersDelta,
                      deltaTone: MagicTone.success,
                    ),
                    MagicStatCard(
                      label: 'Conversion',
                      value: conversionValue,
                      icon: Icons.percent,
                      delta: conversionDelta,
                      deltaTone: MagicTone.danger,
                    ),
                    MagicStatCard(
                      label: 'Avg. session',
                      value: avgSessionValue,
                      icon: Icons.schedule,
                      delta: avgSessionDelta,
                      deltaTone: MagicTone.success,
                    ),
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
                            title: Text(
                              'Across every workspace you can access',
                            ),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('orkspace create'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('2m ago'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('orthwind migratio'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Report exported'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('18m ago'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Q3 performance summary'),
                          ),
                        ],
                      ),
                    ),
                    MagicPanel(
                      title: '2 waiting',
                      // TODO: replace these rows with your real collection.
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Queue'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Northwind import'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Processing'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Weekly digest'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Queued'),
                          ),
                        ],
                      ),
                    ),
                    MagicPanel(
                      title: 'Untitled',
                      // TODO: replace these rows with your real collection.
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Quick actions'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('New workspace'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Start from a template'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Invite a member'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('g+'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Seats remaining: 4'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Build a report'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Six presets available'),
                          ),
                        ],
                      ),
                    ),
                    MagicPanel(
                      title: 'Alerts',
                      // TODO: move the existing subtree for this panel here.
                      child: const SizedBox.shrink(),
                    ),
                    MagicPanel(
                      title: 'Nothing needs attention',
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
