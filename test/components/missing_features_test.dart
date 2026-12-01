import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  Widget host(Widget child) {
    return MaterialApp(
      theme: MagicThemeFactory.createTheme(
        preset: MagicPreset.modernFintech,
        brightness: Brightness.light,
      ),
      builder: MagicAdaptive.builder(),
      home: Scaffold(body: child),
    );
  }

  testWidgets('wp/hp, MagicScaledBox, SmartMasonryGrid render cleanly',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);

    late double halfWidth;
    late double quarterHeight;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) {
            halfWidth = 50.wp(context);
            quarterHeight = context.hp(25);
            return SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  const MagicScaledBox(
                    designWidth: 200,
                    child: Text('Scaled'),
                  ),
                  SmartMasonryGrid(
                    children: const <Widget>[
                      SizedBox(height: 60, child: Text('A')),
                      SizedBox(height: 90, child: Text('B')),
                      SizedBox(height: 50, child: Text('C')),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(halfWidth, 200);
    expect(quarterHeight, 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Breadcrumbs, TreeView, Calendar, TimePicker, SelectionGroups, ThemeSwitcher, Animations render',
      (tester) async {
    var preset = MagicPreset.modern;
    var brightness = Brightness.light;
    var selectedDate = DateTime(2026, 11, 25);
    var checked = <String>{'a'};
    var radio = 'r1';

    await tester.pumpWidget(
      host(
        SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: <Widget>[
              MagicBreadcrumbs(
                items: <MagicBreadcrumbItem>[
                  MagicBreadcrumbItem(label: 'Home', onTap: () {}),
                  const MagicBreadcrumbItem(label: 'Orders'),
                ],
              ),
              const MagicTreeView(
                nodes: <MagicTreeNode<String>>[
                  MagicTreeNode<String>(
                    label: 'lib',
                    children: <MagicTreeNode<String>>[
                      MagicTreeNode<String>(label: 'main.dart'),
                    ],
                  ),
                ],
              ),
              MagicCalendar(
                selectedDate: selectedDate,
                onDateSelected: (d) => selectedDate = d,
              ),
              MagicTimePickerField(
                label: 'Time',
                value: const TimeOfDay(hour: 14, minute: 30),
                onChanged: (_) {},
              ),
              MagicCheckboxGroup<String>(
                label: 'Alerts',
                selected: checked,
                onChanged: (s) => checked = s,
                options: const <MagicChoiceOption<String>>[
                  MagicChoiceOption<String>(value: 'a', label: 'Email'),
                ],
              ),
              MagicRadioGroup<String>(
                label: 'Plan',
                value: radio,
                onChanged: (v) => radio = v ?? radio,
                options: const <MagicChoiceOption<String>>[
                  MagicChoiceOption<String>(value: 'r1', label: 'Pro'),
                ],
              ),
              MagicThemeSwitcher(
                preset: preset,
                brightness: brightness,
                onPresetChanged: (p) => preset = p,
                onBrightnessChanged: (b) => brightness = b,
              ),
              MagicStaggeredList(
                children: <Widget>[
                  const Text('One').magicFadeIn(),
                  const Text('Two').magicSlideIn(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap tree node to expand child
    await tester.tap(find.text('lib'));
    await tester.pumpAndSettle();
    expect(find.text('main.dart'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('showMagicPopover and showMagicCommandBar open cleanly',
      (tester) async {
    var ran = false;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => Column(
            children: <Widget>[
              ElevatedButton(
                onPressed: () => showMagicPopover<void>(
                  context,
                  builder: (_) => const Text('Popover Content'),
                ),
                child: const Text('Popover'),
              ),
              ElevatedButton(
                onPressed: () => showMagicCommandBar(
                  context,
                  commands: <MagicCommandItem>[
                    MagicCommandItem(
                      label: 'Create Order',
                      shortcut: 'N',
                      onSelect: () => ran = true,
                    ),
                  ],
                ),
                child: const Text('CmdK'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Popover'));
    await tester.pumpAndSettle();
    expect(find.text('Popover Content'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('CmdK'));
    await tester.pumpAndSettle();
    expect(find.text('Create Order'), findsOneWidget);
    await tester.tap(find.text('Create Order'));
    await tester.pumpAndSettle();
    expect(ran, isTrue);
  });

  testWidgets(
      'MG* aliases, MagicSplitView, MagicTooltip, MagicContextMenu, namedBreakpoint, and multi-seed theme work',
      (tester) async {
    final multiTheme = MGTheme.createTheme(
      preset: MGPreset.modernFintech,
      brightness: Brightness.light,
      seedColor: const Color(0xFF2563EB),
      secondarySeed: const Color(0xFF7C3AED),
      tertiarySeed: const Color(0xFF0F766E),
      surfaceBlend: 0.08,
    );
    expect(multiTheme.colorScheme.secondary, isNotNull);

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);

    late String tier;
    await tester.pumpWidget(
      MaterialApp(
        theme: multiTheme,
        builder: MagicAdaptive.builder(),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              tier = context.namedBreakpoint<String>(
                thresholds: <double, String>{600: 'tab', 1200: 'wide'},
                fallback: 'phone',
              );
              return Column(
                children: <Widget>[
                  const MGTooltip(
                    message: 'Info tooltip',
                    child: Text('Hover me'),
                  ),
                  Expanded(
                    child: MGSplitView(
                      leading: MGContextMenu(
                        actions: <MagicContextAction>[
                          MagicContextAction(label: 'Rename', onTap: () {}),
                        ],
                        child: const Text('Left Pane'),
                      ),
                      trailing: const Text('Right Pane'),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tier, 'wide');
    expect(find.text('Left Pane'), findsOneWidget);
    expect(find.text('Right Pane'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MagicSplitView renders cleanly inside SingleChildScrollView',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        builder: MagicAdaptive.builder(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: MGSplitView(
              leading: LayoutBuilder(
                builder: (_, __) =>
                    const SizedBox(height: 120, child: Text('Scroll Left')),
              ),
              trailing: LayoutBuilder(
                builder: (_, __) =>
                    const SizedBox(height: 180, child: Text('Scroll Right')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scroll Left'), findsOneWidget);
    expect(find.text('Scroll Right'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
