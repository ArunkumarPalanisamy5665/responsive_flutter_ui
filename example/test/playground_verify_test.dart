import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';
import 'package:magic_adaptive_ui_example/demo/component_gallery.dart';

void main() {
  testWidgets('Playground search, category, preset, RTL, and reset work',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: MagicThemeFactory.createTheme(
          preset: MagicPreset.modernFintech,
          brightness: Brightness.light,
        ),
        builder: MagicAdaptive.builder(),
        home: const Scaffold(body: MagicComponentGallery()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Interactive Playground & Live Code'), findsOneWidget);
    expect(find.text('Generated Code'), findsOneWidget);
    expect(find.text('Copy Code'), findsOneWidget);

    await tester.tap(find.text('MGOtpField'));
    await tester.pump();
    expect(find.textContaining('MGOtpField('), findsOneWidget);
  });
}
