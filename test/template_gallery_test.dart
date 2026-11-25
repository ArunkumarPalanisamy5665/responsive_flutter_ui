import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/testing.dart';
import 'package:magic_adaptive_ui_example/templates/template_gallery.dart';
import 'package:magic_adaptive_ui_example/templates/template_registry.dart';

Widget _app() => const MaterialApp(home: TemplateGallery());

void main() {
  test('the registry declares all six templates from the brief', () {
    expect(kTemplates, hasLength(6));
    expect(
      kTemplates.map((t) => t.id).toList(),
      <String>[
        'fintech',
        'saas',
        'ecommerce',
        'chat',
        'healthcare',
        'dark_admin',
      ],
    );
    for (final t in kTemplates) {
      expect(t.requirements, isNotEmpty, reason: '${t.id} has no brief');
      expect(t.title, isNotEmpty);
    }
  });

  test('a template is either ready with a builder, or honestly empty', () {
    for (final t in kTemplates) {
      if (t.status == TemplateStatus.ready) {
        expect(t.builder, isNotNull, reason: '${t.id} claims ready');
      } else {
        expect(t.builder, isNull, reason: '${t.id} should draw nothing');
      }
    }
  });

  testWidgets('the gallery lists every template', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    for (final t in kTemplates) {
      expect(find.text(t.title), findsWidgets, reason: t.id);
    }
  });

  testWidgets('an unbuilt template says so and lists what it needs',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Reference image not supplied'), findsOneWidget);
    // The requirements are shown verbatim, so the gap is visible.
    expect(find.textContaining('Account balance cards'), findsOneWidget);
  });

  testWidgets('selecting a template changes the detail pane', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('E-commerce').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Product listing grids'), findsOneWidget);
  });

  testWidgets('the viewport chips really resize the preview', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Phone').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Custom').first);
    await tester.pumpAndSettle();
    // Choosing Custom reveals the width and height fields.
    expect(find.widgetWithText(TextField, '900'), findsOneWidget);
    expect(find.widgetWithText(TextField, '700'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the theme toggle works', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // The gallery itself must satisfy the same responsive contract it is used
  // to check templates against.
  testAdaptiveWidgets(
    'the template gallery',
    (tester, viewport) => _app(),
    viewports: AdaptiveViewports.all,
    textScales: const <double>[1.0, 1.5],
  );
}
