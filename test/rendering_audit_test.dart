import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/genui.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui/testing.dart';

/// Phase 2's acceptance check: every package widget, at every supported
/// size, with the reader's text enlarged, in both themes.
///
/// A failure here names the widget and the exact viewport, and lists every
/// overflow rather than only the first, so a screen that breaks in four
/// places does not look like a screen with one problem.
Widget _host(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: MagicThemeFactory.createTheme(
      preset: MagicPreset.premiumSaaS,
      brightness: brightness,
    ),
    builder: MagicAdaptive.builder(),
    home: Scaffold(body: SafeArea(child: child)),
  );
}

/// Long, unbroken and non-Latin text, because that is what actually breaks
/// a layout: a word with no spaces cannot wrap.
const String _long =
    'Supercalifragilisticexpialidocious Donaudampfschifffahrtsgesellschaft '
    'சென்னை மாநகராட்சி பேருந்து நிலையம் 一二三四五六七八九十';

List<Widget> get _statCards => <Widget>[
      const MagicStatCard(
        label: 'Total revenue',
        value: r'$48,260',
        delta: '+12.4%',
        deltaTone: MagicTone.success,
        icon: Icons.payments_outlined,
      ),
      const MagicStatCard(label: 'Churn', value: '1.8%'),
      MagicStatCard(label: _long, value: _long),
      const MagicStatCard(
        label: 'Avg. session',
        value: '6m 12s',
        caption: 'across every workspace you can access',
      ),
    ];

void main() {
  testAdaptiveWidgets(
    'SmartGrid of stat cards',
    (tester, vp) => _host(
      SingleChildScrollView(
        child: SmartGrid(
          minItemWidth: 220,
          balanceRows: true,
          sizing: SmartGridSizing.intrinsic,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: _statCards,
        ),
      ),
    ),
    viewports: AdaptiveViewports.all,
    textScales: const <double>[1.0, 1.3, 2.0],
  );

  testAdaptiveWidgets(
    'SmartFlex with long children',
    (tester, vp) => _host(
      SingleChildScrollView(
        child: SmartFlex(
          gap: 16,
          children: <Widget>[
            SmartFlexItem(child: MagicPanel(title: _long, child: Text(_long))),
            SmartFlexItem(
                child: MagicPanel(title: 'Short', child: Text(_long))),
          ],
        ),
      ),
    ),
    viewports: AdaptiveViewports.all,
    textScales: const <double>[1.0, 2.0],
  );

  testAdaptiveWidgets(
    'MagicPanel, badges and empty state',
    (tester, vp) => _host(
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            MagicPanel(
              title: _long,
              subtitle: _long,
              actionLabel: 'View all',
              onAction: () {},
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final tone in MagicTone.values)
                    MagicBadge(tone.name, tone: tone),
                  MagicBadge(_long, tone: MagicTone.info),
                ],
              ),
            ),
            const MagicGapBox(height: 16),
            MagicEmptyState(title: _long, message: _long, icon: Icons.inbox),
          ],
        ),
      ),
    ),
    viewports: AdaptiveViewports.all,
    textScales: const <double>[1.0, 2.0],
  );

  testAdaptiveWidgets(
    'FluidText across the whole type scale',
    (tester, vp) => _host(
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final role in FluidTextRole.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: FluidText(_long, role: role),
              ),
          ],
        ),
      ),
    ),
    viewports: AdaptiveViewports.all,
    textScales: const <double>[1.0, 2.0],
  );

  testAdaptiveWidgets(
    'AdaptiveContainer nested in a scroll view',
    (tester, vp) => _host(
      SingleChildScrollView(
        child: AdaptiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              FluidText(_long, role: FluidTextRole.headlineSmall),
              const MagicGapBox(height: 12),
              SmartGrid(
                minItemWidth: 200,
                sizing: SmartGridSizing.intrinsic,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: _statCards,
              ),
            ],
          ),
        ),
      ),
    ),
    viewports: AdaptiveViewports.all,
  );

  testAdaptiveWidgets(
    'AdaptiveTwoPane',
    (tester, vp) => _host(
      AdaptiveTwoPane(
        startPane: ListView(
          children: <Widget>[
            for (var i = 0; i < 12; i++) ListTile(title: Text('Item $i')),
          ],
        ),
        endPane: SingleChildScrollView(
          child: MagicPanel(title: 'Detail', child: Text(_long)),
        ),
      ),
    ),
    viewports: AdaptiveViewports.all,
    includeRotated: true,
  );

  testAdaptiveWidgets(
    'a dynamic UI document',
    (tester, vp) => _host(
      SingleChildScrollView(
        child: MagicUiView(
          document: MagicUiDocument.parse('''
            {"type":"Column","properties":{"gap":16},"children":[
              {"type":"Text","properties":{"text":"$_long","role":"headlineSmall"}},
              {"type":"Grid","properties":{"minItemWidth":200},"children":[
                {"type":"Stat","properties":{"label":"$_long","value":"42"}},
                {"type":"Stat","properties":{"label":"B","value":"$_long"}},
                {"type":"Stat","properties":{"label":"C","value":"7"}},
                {"type":"Stat","properties":{"label":"D","value":"8"}}
              ]},
              {"type":"Row","properties":{"gap":12},"children":[
                {"type":"Button","properties":{"label":"$_long"}},
                {"type":"Button","properties":{"label":"Export","variant":"outlined"}}
              ]},
              {"type":"Panel","properties":{"title":"$_long"},"children":[
                {"type":"TextField","properties":{"label":"$_long"}},
                {"type":"ChoicePicker","properties":{"label":"Language","options":["English","Spanish"]}},
                {"type":"Slider","properties":{"min":0,"max":10,"value":5}}
              ]}
            ]}'''),
          registry: magicUiCatalog(),
          data: MagicUiDataModel(),
        ),
      ),
    ),
    viewports: AdaptiveViewports.all,
    textScales: const <double>[1.0, 1.5],
  );

  testAdaptiveWidgets(
    'the same tree in dark mode',
    (tester, vp) => _host(
      brightness: Brightness.dark,
      SingleChildScrollView(
        child: Column(
          children: <Widget>[
            SmartGrid(
              minItemWidth: 220,
              sizing: SmartGridSizing.intrinsic,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: _statCards,
            ),
            MagicPanel(title: _long, child: Text(_long)),
          ],
        ),
      ),
    ),
    viewports: AdaptiveViewports.core,
  );

  testWidgets('a keyboard inset does not break a form', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        // A keyboard covering half the screen is the classic way a form
        // starts overflowing.
        data: const MediaQueryData(
          size: Size(390, 844),
          viewInsets: EdgeInsets.only(bottom: 420),
        ),
        child: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  for (var i = 0; i < 6; i++)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: TextField(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
