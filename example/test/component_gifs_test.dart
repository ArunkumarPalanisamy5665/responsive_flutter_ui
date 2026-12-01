@Tags(<String>['screenshots'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(() async => loadTestFonts());

  Future<void> snap(
    WidgetTester tester,
    String fileName,
    Widget child, {
    Size size = const Size(520, 220),
    Brightness brightness = Brightness.light,
    MagicPreset preset = MagicPreset.premiumSaaS,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MGTheme.createTheme(
          preset: preset,
          brightness: brightness,
          fontFamily: 'Plus Jakarta Sans',
        ),
        builder: MGAdaptive.builder(),
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 280));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/comp_frames/$fileName'),
    );
  }

  Widget labeledFrame(String badge, Widget child) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        MGBadge(badge, tone: MGTone.info),
        10.vGap,
        child,
      ],
    );
  }

  // 1. MGButton: Mobile -> Desktop -> Loading -> Dark
  testWidgets('button frames', (tester) async {
    Widget buttons({bool loading = false}) => Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            MGButton(
              pill: true,
              isLoading: loading,
              onPressed: () {},
              child: Text(loading ? 'Saving...' : 'Save Changes'),
            ),
            MGButton(
              isPrimary: false,
              pill: true,
              onPressed: () {},
              child: const Text('Cancel'),
            ),
            MGIconButton(
              icon: Icons.notifications_none_rounded,
              variant: MagicIconButtonVariant.filled,
              showDot: true,
              onPressed: () {},
            ),
          ],
        );

    await snap(
      tester,
      'btn_1_mobile.png',
      labeledFrame('Mobile (48dp touch target)', buttons()),
      size: const Size(420, 170),
    );
  });

  testWidgets('button desktop frame', (tester) async {
    await snap(
      tester,
      'btn_2_desktop.png',
      labeledFrame(
        'Desktop (40dp compact)',
        Wrap(
          spacing: 10,
          children: <Widget>[
            MGButton(
                pill: true,
                onPressed: () {},
                child: const Text('Save Changes')),
            MGButton(
                isPrimary: false,
                pill: true,
                onPressed: () {},
                child: const Text('Cancel')),
            MGIconButton(
              icon: Icons.notifications_none_rounded,
              variant: MagicIconButtonVariant.filled,
              showDot: true,
              onPressed: () {},
            ),
          ],
        ),
      ),
      size: const Size(540, 170),
    );
  });

  testWidgets('button loading frame', (tester) async {
    await snap(
      tester,
      'btn_3_loading.png',
      labeledFrame(
        'Loading state (isLoading: true)',
        Wrap(
          spacing: 10,
          children: <Widget>[
            MGButton(
              pill: true,
              isLoading: true,
              onPressed: () {},
              child: const Text('Saving...'),
            ),
            MGButton(
                isPrimary: false,
                pill: true,
                onPressed: () {},
                child: const Text('Cancel')),
          ],
        ),
      ),
      size: const Size(540, 170),
    );
  });

  testWidgets('button dark frame', (tester) async {
    await snap(
      tester,
      'btn_4_dark.png',
      labeledFrame(
        'Dark mode',
        Wrap(
          spacing: 10,
          children: <Widget>[
            MGButton(
                pill: true,
                onPressed: () {},
                child: const Text('Save Changes')),
            MGButton(
                isPrimary: false,
                pill: true,
                onPressed: () {},
                child: const Text('Cancel')),
            MGIconButton(
              icon: Icons.notifications_none_rounded,
              variant: MagicIconButtonVariant.filled,
              showDot: true,
              onPressed: () {},
            ),
          ],
        ),
      ),
      size: const Size(540, 170),
      brightness: Brightness.dark,
    );
  });

  // 2. MGSegmented: Day -> Week -> Month -> Dark
  for (final entry in <String, (String, Brightness)>{
    'seg_1_day.png': ('day', Brightness.light),
    'seg_2_week.png': ('week', Brightness.light),
    'seg_3_month.png': ('month', Brightness.light),
    'seg_4_dark.png': ('week', Brightness.dark),
  }.entries) {
    testWidgets('segmented ${entry.key}', (tester) async {
      await snap(
        tester,
        entry.key,
        MGSegmented<String>(
          selected: entry.value.$1,
          onChanged: (_) {},
          segments: const <MagicSegment<String>>[
            MagicSegment(value: 'day', label: 'Day'),
            MagicSegment(value: 'week', label: 'Week'),
            MagicSegment(value: 'month', label: 'Month'),
          ],
        ),
        size: const Size(420, 120),
        brightness: entry.value.$2,
      );
    });
  }

  // 3. MGDataTable: Mobile stacked cards <-> Desktop full-width table
  const columns = <MagicTableColumn<
      ({String id, String name, String status, String amount})>>[
    MagicTableColumn(label: 'ID', cellBuilder: _idCell),
    MagicTableColumn(label: 'Account', cellBuilder: _nameCell),
    MagicTableColumn(label: 'Status', cellBuilder: _statusCell),
    MagicTableColumn(label: 'MRR', numeric: true, cellBuilder: _amountCell),
  ];
  const rows = <({String id, String name, String status, String amount})>[
    (id: 'AC-01', name: 'Acme Cloud', status: 'Active', amount: r'$4,200'),
    (id: 'AC-02', name: 'Northstar AI', status: 'Trial', amount: r'$2,850'),
  ];

  testWidgets('table mobile frame', (tester) async {
    await snap(
      tester,
      'tbl_1_mobile.png',
      labeledFrame(
        'Mobile (< 600dp): Stacked Cards',
        MGDataTable(columns: columns, rows: rows),
      ),
      size: const Size(380, 360),
    );
  });

  testWidgets('table desktop frame', (tester) async {
    await snap(
      tester,
      'tbl_2_desktop.png',
      labeledFrame(
        'Desktop (>= 600dp): Full-Width Table',
        MGDataTable(columns: columns, rows: rows),
      ),
      size: const Size(680, 260),
    );
  });

  testWidgets('table dark frame', (tester) async {
    await snap(
      tester,
      'tbl_3_dark.png',
      labeledFrame(
        'Dark Mode Table',
        MGDataTable(columns: columns, rows: rows),
      ),
      size: const Size(680, 260),
      brightness: Brightness.dark,
    );
  });

  // 4. MGTextField + MGSearchBar: Light -> Error -> Dark
  testWidgets('inputs light frame', (tester) async {
    await snap(
      tester,
      'inp_1_light.png',
      Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MGSearchBar(hintText: 'Search components...', onFilterTap: () {}),
          12.vGap,
          const MGTextField(
            label: 'Workspace Name',
            hintText: 'Magic Studio',
            prefixIcon: Icons.workspaces_outline,
          ),
        ],
      ),
      size: const Size(480, 210),
    );
  });

  testWidgets('inputs error frame', (tester) async {
    await snap(
      tester,
      'inp_2_error.png',
      Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MGSearchBar(hintText: 'Search components...', onFilterTap: () {}),
          12.vGap,
          const MGTextField(
            label: 'Workspace Name',
            hintText: 'Magic Studio',
            errorText: 'Workspace name is required',
            prefixIcon: Icons.workspaces_outline,
          ),
        ],
      ),
      size: const Size(480, 210),
    );
  });

  testWidgets('inputs dark frame', (tester) async {
    await snap(
      tester,
      'inp_3_dark.png',
      Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MGSearchBar(hintText: 'Search components...', onFilterTap: () {}),
          12.vGap,
          const MGTextField(
            label: 'Workspace Name',
            hintText: 'Magic Studio',
            prefixIcon: Icons.workspaces_outline,
          ),
        ],
      ),
      size: const Size(480, 210),
      brightness: Brightness.dark,
    );
  });

  // 5. MGStatCard + MGBadge + MGChip: Light <-> Dark
  testWidgets('cards light frame', (tester) async {
    await snap(
      tester,
      'crd_1_light.png',
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const MGStatCard(
            icon: Icons.trending_up_rounded,
            label: 'Monthly Recurring Revenue',
            value: r'$48,260',
            delta: '+18.2%',
            deltaTone: MGTone.success,
          ),
          10.vGap,
          Wrap(
            spacing: 8,
            children: const <Widget>[
              MGBadge('Active', tone: MGTone.success, dot: true),
              MGBadge('Trial', tone: MGTone.warning, dot: true),
              MGChip(label: 'Design', selected: true),
              MGChip(label: 'Engineering'),
            ],
          ),
        ],
      ),
      size: const Size(440, 240),
    );
  });

  testWidgets('cards dark frame', (tester) async {
    await snap(
      tester,
      'crd_2_dark.png',
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const MGStatCard(
            icon: Icons.trending_up_rounded,
            label: 'Monthly Recurring Revenue',
            value: r'$48,260',
            delta: '+18.2%',
            deltaTone: MGTone.success,
          ),
          10.vGap,
          Wrap(
            spacing: 8,
            children: const <Widget>[
              MGBadge('Active', tone: MGTone.success, dot: true),
              MGBadge('Trial', tone: MGTone.warning, dot: true),
              MGChip(label: 'Design', selected: true),
              MGChip(label: 'Engineering'),
            ],
          ),
        ],
      ),
      size: const Size(440, 240),
      brightness: Brightness.dark,
    );
  });

  // 6. MGTabs: Tab 0 -> Tab 1 -> Tab 2
  for (var i = 0; i < 3; i++) {
    testWidgets('tabs frame $i', (tester) async {
      await snap(
        tester,
        'tab_${i + 1}.png',
        MGTabs(
          selectedIndex: i,
          onSelected: (_) {},
          tabs: const <MagicTabItem>[
            MagicTabItem(label: 'Overview', badge: '12'),
            MagicTabItem(label: 'Active', badge: '8'),
            MagicTabItem(label: 'Archived', badge: '4'),
          ],
        ),
        size: const Size(420, 110),
      );
    });
  }
}

Widget _idCell(({String id, String name, String status, String amount}) r) =>
    Text(r.id);
Widget _nameCell(({String id, String name, String status, String amount}) r) =>
    Text(r.name, style: const TextStyle(fontWeight: FontWeight.w600));
Widget _statusCell(
        ({String id, String name, String status, String amount}) r) =>
    MGBadge(
      r.status,
      tone: r.status == 'Active' ? MGTone.success : MGTone.warning,
      dot: true,
    );
Widget _amountCell(
        ({String id, String name, String status, String amount}) r) =>
    Text(r.amount);
