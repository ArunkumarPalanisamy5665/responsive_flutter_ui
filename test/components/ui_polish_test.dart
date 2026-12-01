import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

void main() {
  testWidgets('AdaptiveButton.isLoading shows spinner and blocks taps', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: MGTheme.createTheme(
          preset: MGPreset.modern,
          brightness: Brightness.light,
        ),
        builder: MGAdaptive.builder(),
        home: Scaffold(
          body: Center(
            child: MGButton(
              isLoading: true,
              onPressed: () => tapped++,
              child: const Text('Save'),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(tapped, 0);
  });

  testWidgets('MGTheme.createTheme sets textSelectionTheme from primary color',
      (
    tester,
  ) async {
    final theme = MGTheme.createTheme(
      preset: MGPreset.premiumSaaS,
      brightness: Brightness.light,
    );
    expect(theme.textSelectionTheme.cursorColor, theme.colorScheme.primary);
    expect(
      theme.textSelectionTheme.selectionHandleColor,
      theme.colorScheme.primary,
    );
    expect(theme.textSelectionTheme.selectionColor, isNotNull);
  });

  testWidgets('MGPopup.toast forwards tone to MagicToast', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MGTheme.createTheme(
          preset: MGPreset.modern,
          brightness: Brightness.light,
        ),
        builder: MGAdaptive.builder(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => MGPopup.toast(
                context,
                message: 'Saved!',
                tone: MGTone.success,
              ),
              child: const Text('Trigger'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Trigger'));
    await tester.pump();

    expect(find.text('Saved!'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
  });

  testWidgets('MagicTabs scrolls selected tab and supports fadeEdges', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: MGTheme.createTheme(
          preset: MGPreset.modern,
          brightness: Brightness.light,
        ),
        builder: MGAdaptive.builder(),
        home: Scaffold(
          body: SizedBox(
            width: 240,
            child: StatefulBuilder(
              builder: (context, setState) => MGTabs(
                selectedIndex: selected,
                onSelected: (i) => setState(() => selected = i),
                tabs: const <MagicTabItem>[
                  MagicTabItem(label: 'Overview'),
                  MagicTabItem(label: 'Analytics'),
                  MagicTabItem(label: 'Transactions'),
                  MagicTabItem(label: 'Settings'),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(ShaderMask), findsOneWidget);
    await tester.tap(find.text('Analytics'));
    await tester.pumpAndSettle();
    expect(selected, 1);
  });

  testWidgets('MagicWidgetExtensions and MG aliases work cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: MGAdaptive.builder(),
        home: Scaffold(
          body: Row(
            children: <Widget>[
              const Text('A').padOnly(left: 8).flexible(),
              12.gap,
              const Text('B').sized(width: 40, height: 24),
            ],
          ),
        ),
      ),
    );

    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
  });
}
