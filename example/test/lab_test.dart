import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/ai.dart';
import 'package:magic_adaptive_ui/genui.dart';
import 'package:magic_adaptive_ui_example/lab/lab_controller.dart';
import 'package:magic_adaptive_ui_example/lab/mock_adapter.dart';

/// Covers the lab's behaviour through its controller: every control in the
/// screen drives one of these, so what passes here is what the buttons do.
void main() {
  late LabController c;

  setUp(() => c = LabController());
  tearDown(() => c.dispose());

  test(
    'starts on the mock backend, so the lab works with nothing installed',
    () async {
      expect(c.backend, LabBackend.mock);
      await c.probe();
      expect(c.availability!.usable, isTrue);
      expect(c.availability!.detail, contains('mock'));
    },
  );

  test('generating from a prompt produces a renderable tree', () async {
    await c.generateFromText('a dashboard');
    expect(c.document?.isUsable, isTrue);
    expect(c.lastError, isNull);
    expect(c.history, hasLength(1));
    expect(c.unsupportedComponents, isEmpty);
  });

  test('a form prompt produces inputs, not a dashboard', () async {
    await c.generateFromText('a sign up form');
    expect(c.outline, contains('TextField'));
    expect(c.outline, contains('CheckBox'));
  });

  test('generating from a screenshot produces a tree', () async {
    await c.generateFromScreenshot(Uint8List.fromList(<int>[1, 2, 3]));
    expect(c.document?.isUsable, isTrue);
  });

  test('refining appends to the history and keeps the tree usable', () async {
    await c.generateFromText('a dashboard');
    await c.refine('add a stat');
    expect(c.history, hasLength(2));
    expect(c.history.first.label, startsWith('refine:'));
    expect(c.document?.isUsable, isTrue);
  });

  test('refining before anything exists does nothing', () async {
    await c.refine('add a stat');
    expect(c.history, isEmpty);
  });

  test('restoring an earlier entry brings its tree back', () async {
    await c.generateFromText('a dashboard');
    final first = c.history.first;
    await c.generateFromText('an inbox list');
    expect(c.documentJson, contains('Inbox'));
    c.restore(first);
    expect(c.document!.root, same(first.node));
  });

  test('cancelling stops the generation and reports it', () async {
    final future = c.generateFromText('a dashboard');
    c.cancel();
    await future;
    expect(c.lastError, isA<MagicModelCancelled>());
  });

  test('switching to a local backend that is not running reports it', () async {
    c.configure(
      backend: LabBackend.local,
      endpoint: 'http://127.0.0.1:1/v1',
      model: 'nothing',
    );
    await c.probe();
    expect(c.availability!.usable, isFalse);
    expect(c.availability!.detail, isNotEmpty);
  });

  test('the outline marks a component the registry does not have', () {
    c.document = MagicUiDocument.parse(
      '{"type":"Column","children":[{"type":"Hologram"}]}',
    );
    expect(c.unsupportedComponents, <String>['Hologram']);
    expect(c.outline, contains('not a component'));
  });

  test('framework errors are recorded and bounded', () {
    for (var i = 0; i < 60; i++) {
      c.recordFrameworkError('overflow $i');
    }
    expect(c.frameworkErrors, hasLength(50));
    expect(c.frameworkErrors.first, 'overflow 59');
  });

  testWidgets('the generated tree renders and its inputs are live', (
    tester,
  ) async {
    await tester.runAsync(() => c.generateFromText('a sign up form'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MagicUiView(
              document: c.document!,
              registry: c.registry,
              data: c.data,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Create account'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'me@example.com');
    await tester.pump();
    expect(c.data.read('form/email'), 'me@example.com');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a bound stat reads its value from the data model', (
    tester,
  ) async {
    await tester.runAsync(() => c.generateFromText('a dashboard'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MagicUiView(
              document: c.document!,
              registry: c.registry,
              data: c.data,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(r'$48,260'), findsOneWidget);
  });

  testWidgets('the generated tree survives a phone viewport without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.runAsync(() => c.generateFromText('a dashboard'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MagicUiView(
              document: c.document!,
              registry: c.registry,
              data: c.data,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('the mock reports token counts, so the cost readout is real', () async {
    final r = await MockModelAdapter(latency: Duration.zero)
        .complete(<MagicModelMessage>[const MagicModelMessage.user('hi')]);
    expect(r.promptTokens, isNotNull);
    expect(r.completionTokens, isNotNull);
  });
}
