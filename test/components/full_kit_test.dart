import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  Widget host(
    Widget child, {
    Brightness brightness = Brightness.light,
  }) {
    return MaterialApp(
      theme: MagicThemeFactory.createTheme(
        preset: MagicPreset.modernFintech,
        brightness: brightness,
      ),
      builder: MagicAdaptive.builder(),
      home: Scaffold(body: child),
    );
  }

  testWidgets('all new UI components render in light and dark modes', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      var seg = 'a';
      var switched = false;
      var page = 1;
      var slider = 50.0;
      var tab = 0;

      await tester.pumpWidget(
        host(
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: <Widget>[
                MagicIconButton(
                  icon: Icons.add,
                  tooltip: 'Add',
                  showDot: true,
                  onPressed: () {},
                ),
                MagicSegmentedControl<String>(
                  selected: seg,
                  onChanged: (v) => seg = v,
                  segments: const <MagicSegment<String>>[
                    MagicSegment<String>(value: 'a', label: 'Alpha'),
                    MagicSegment<String>(value: 'b', label: 'Beta'),
                  ],
                ),
                const MagicTextField(
                  label: 'Email',
                  hintText: 'you@example.com',
                  clearable: true,
                ),
                MagicDropdown<String>(
                  label: 'Tier',
                  value: 'pro',
                  onChanged: (_) {},
                  items: const <MagicDropdownItem<String>>[
                    MagicDropdownItem<String>(value: 'pro', label: 'Pro'),
                  ],
                ),
                const MagicOtpField(length: 4),
                MagicSwitchTile(
                  title: 'Alerts',
                  value: switched,
                  onChanged: (v) => switched = v,
                ),
                const MagicAvatar(name: 'Jane Doe', showStatus: true),
                MagicSkeleton.text(lines: 2),
                const MagicStateView(
                  kind: MagicStateKind.error,
                  title: 'Error',
                  message: 'Something went wrong',
                ),
                const MagicAccordion(
                  title: 'FAQ',
                  child: Text('Answer'),
                ),
                MagicPagination(
                  currentPage: page,
                  totalPages: 4,
                  onPageChanged: (p) => page = p,
                ),
                MagicSlider(
                  label: 'Volume',
                  value: slider,
                  onChanged: (v) => slider = v,
                ),
                MagicDatePickerField(
                  label: 'Date',
                  value: DateTime(2026, 11, 25),
                  onChanged: (_) {},
                ),
                const MagicCarousel(
                  height: 120,
                  items: <Widget>[
                    AdaptiveCard(child: Text('Slide 1')),
                    AdaptiveCard(child: Text('Slide 2')),
                  ],
                ),
                MagicTabs(
                  selectedIndex: tab,
                  onSelected: (i) => tab = i,
                  tabs: const <MagicTabItem>[
                    MagicTabItem(label: 'All', badge: '4'),
                    MagicTabItem(label: 'Active'),
                  ],
                ),
              ],
            ),
          ),
          brightness: brightness,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'MagicDataTable adapts between mobile cards and desktop DataTable',
      (tester) async {
    final table = MagicDataTable<({String name, String role})>(
      columns: <MagicTableColumn<({String name, String role})>>[
        MagicTableColumn(label: 'Name', cellBuilder: (r) => Text(r.name)),
        MagicTableColumn(label: 'Role', cellBuilder: (r) => Text(r.role)),
      ],
      rows: const <({String name, String role})>[
        (name: 'Ada', role: 'Architect'),
      ],
    );

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(host(table));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsNothing);
    expect(find.text('Ada'), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpWidget(host(table));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
  });

  testWidgets('MagicToast and showMagicBottomSheet work cleanly',
      (tester) async {
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => Column(
            children: <Widget>[
              ElevatedButton(
                onPressed: () => MagicToast.show(
                  context,
                  message: 'Saved!',
                  tone: MagicTone.success,
                ),
                child: const Text('Toast'),
              ),
              ElevatedButton(
                onPressed: () => showMagicBottomSheet<void>(
                  context,
                  title: 'Sheet Title',
                  builder: (_) => const Text('Sheet Body'),
                ),
                child: const Text('Sheet'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Toast'));
    await tester.pump();
    expect(find.text('Saved!'), findsOneWidget);

    await tester.tap(find.text('Sheet'));
    await tester.pumpAndSettle();
    expect(find.text('Sheet Title'), findsOneWidget);
    expect(find.text('Sheet Body'), findsOneWidget);
  });
}
