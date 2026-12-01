@Tags(<String>['holdout'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'support/fonts.dart';

/// Renders holdout screenshots WITH exact ground truth.
///
/// The 16 reference screenshots have been used to tune detection, so scores
/// against them say less about generalisation each time something is
/// changed. These five layouts are deliberately unlike the references --
/// different shapes, different content, no metric-tile-row-plus-panel
/// pattern -- and are not used to tune anything.
///
/// The ground truth is not eyeballed. Each card's rectangle is read from the
/// render tree after layout, so `holdout/<name>.json` states exactly where
/// the cards are. `tool/holdout.py` then scores the detector against it.
///
/// Regenerate with:
///   flutter test test/holdout_test.dart --tags holdout
void main() {
  setUpAll(loadTestFonts);

  final updateHoldout = Platform.environment['UPDATE_HOLDOUT'] == '1';
  final outDir = updateHoldout
      ? Directory('test/holdout')
      : Directory.systemTemp.createTempSync('magic_holdout_');
  if (!updateHoldout) {
    tearDownAll(() {
      if (outDir.existsSync()) outDir.deleteSync(recursive: true);
    });
  }

  Future<void> capture(
    WidgetTester tester,
    String name,
    Size size,
    Widget child, {
    Brightness brightness = Brightness.light,
    MagicPreset preset = MagicPreset.modern,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MagicThemeFactory.createTheme(
          preset: preset,
          brightness: brightness,
        ),
        builder: MagicAdaptive.builder(),
        home: RepaintBoundary(key: key, child: child),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '$name threw');

    // Ground truth: the real on-screen rectangle of every card-like widget.
    final cards = <Map<String, int>>[];
    void collect(Finder finder) {
      for (final element in finder.evaluate()) {
        final box = element.renderObject;
        if (box is! RenderBox || !box.hasSize) continue;
        final origin = box.localToGlobal(Offset.zero);
        if (box.size.width < 24 || box.size.height < 24) continue;
        cards.add(<String, int>{
          'x': origin.dx.round(),
          'y': origin.dy.round(),
          'w': box.size.width.round(),
          'h': box.size.height.round(),
        });
      }
    }

    collect(find.byType(MagicStatCard));
    collect(find.byType(MagicPanel));

    if (!outDir.existsSync()) outDir.createSync(recursive: true);
    File('${outDir.path}/$name.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(<String, Object?>{
        'name': name,
        'width': size.width.round(),
        'height': size.height.round(),
        'cards': cards,
      }),
    );

    await expectLater(find.byKey(key), matchesGoldenFile('holdout/$name.png'));
  }

  testWidgets('h1_mobile_contact_list', (tester) async {
    await capture(
      tester,
      'h1_mobile_contact_list',
      const Size(390, 844),
      Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const FluidText('Contacts', role: FluidTextRole.headlineSmall),
                const MagicGapBox(height: 16),
                for (final c in const <List<String>>[
                  <String>['Priya Raman', 'Product design', 'Chennai'],
                  <String>['Daniel Okafor', 'Infrastructure', 'Lagos'],
                  <String>['Mei Lin', 'Data platform', 'Singapore'],
                  <String>['Sofia Alvarez', 'Customer success', 'Bogota'],
                  <String>['Tomas Novak', 'Security', 'Prague'],
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MagicPanel(
                      title: c[0],
                      subtitle: c[1],
                      child: Text(c[2]),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  });

  testWidgets('h2_desktop_kanban', (tester) async {
    await capture(
      tester,
      'h2_desktop_kanban',
      const Size(1440, 900),
      preset: MagicPreset.premiumSaaS,
      Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const FluidText(
                  'Delivery board',
                  role: FluidTextRole.headlineSmall,
                ),
                const MagicGapBox(height: 20),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final column in const <List<String>>[
                        <String>[
                          'Backlog',
                          'Rewrite importer',
                          'Audit permissions',
                          'Split billing job',
                        ],
                        <String>[
                          'In progress',
                          'Migrate search index',
                          'Harden webhooks',
                        ],
                        <String>['Review', 'Rate limit tuning'],
                        <String>['Shipped', 'Dark mode', 'Export to CSV'],
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  column.first,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const MagicGapBox(height: 10),
                                for (final card in column.skip(1))
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: MagicPanel(child: Text(card)),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  });

  testWidgets('h3_tablet_settings_form', (tester) async {
    await capture(
      tester,
      'h3_tablet_settings_form',
      const Size(834, 1112),
      preset: MagicPreset.minimal,
      Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AdaptiveContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const FluidText(
                    'Account settings',
                    role: FluidTextRole.headlineSmall,
                  ),
                  const MagicGapBox(height: 20),
                  MagicPanel(
                    title: 'Profile',
                    subtitle: 'How your name appears to other people',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const <Widget>[
                        Text('Display name'),
                        Text('Arun Kumar'),
                        MagicGapBox(height: 12),
                        Text('Email address'),
                        Text('arun@example.com'),
                      ],
                    ),
                  ),
                  const MagicGapBox(height: 16),
                  MagicPanel(
                    title: 'Notifications',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const <Widget>[
                        Text('Email digest  Weekly'),
                        MagicGapBox(height: 10),
                        Text('Mentions  Immediately'),
                        MagicGapBox(height: 10),
                        Text('Product news  Off'),
                      ],
                    ),
                  ),
                  const MagicGapBox(height: 16),
                  MagicPanel(
                    title: 'Danger zone',
                    subtitle: 'These actions cannot be undone',
                    child: const Text('Delete this workspace permanently'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  });

  testWidgets('h4_mobile_feed_dark', (tester) async {
    await capture(
      tester,
      'h4_mobile_feed_dark',
      const Size(390, 844),
      brightness: Brightness.dark,
      preset: MagicPreset.premiumSaaS,
      Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const FluidText('Today', role: FluidTextRole.headlineSmall),
                const MagicGapBox(height: 14),
                for (final story in const <List<String>>[
                  <String>[
                    'Harbour rebuild approved',
                    'The council voted eleven to three on Tuesday.',
                  ],
                  <String>[
                    'Ferry timetable changes',
                    'Winter sailings drop to four crossings a day.',
                  ],
                  <String>[
                    'Library reopens Saturday',
                    'The reading room keeps its original ceiling.',
                  ],
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: MagicPanel(title: story[0], child: Text(story[1])),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  });

  testWidgets('h5_desktop_report_rows', (tester) async {
    await capture(
      tester,
      'h5_desktop_report_rows',
      const Size(1440, 900),
      preset: MagicPreset.modern,
      Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const FluidText(
                  'Quarterly report',
                  role: FluidTextRole.headlineSmall,
                ),
                const MagicGapBox(height: 18),
                SmartGrid(
                  minItemWidth: 200,
                  balanceRows: true,
                  sizing: SmartGridSizing.intrinsic,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: const <Widget>[
                    MagicStatCard(label: 'Gross margin', value: '61.2%'),
                    MagicStatCard(label: 'Churn', value: '1.8%'),
                    MagicStatCard(label: 'Headcount', value: '214'),
                    MagicStatCard(label: 'Runway', value: '19 months'),
                    MagicStatCard(label: 'NPS', value: '46'),
                    MagicStatCard(label: 'Support load', value: '3.1 / seat'),
                  ],
                ),
                const MagicGapBox(height: 22),
                MagicPanel(
                  title: 'Regional breakdown',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const <Widget>[
                      Text('North America    42%'),
                      Text('Europe           31%'),
                      Text('Asia Pacific     19%'),
                      Text('Rest of world     8%'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  });
}
