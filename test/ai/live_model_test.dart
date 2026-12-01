@Tags(<String>['live'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/ai.dart';
import 'package:magic_adaptive_ui/genui.dart';

/// End-to-end tests against a REAL model server.
///
/// Skipped unless `MAGIC_LIVE_MODEL=1`, because they need a runtime that most
/// machines will not have and take minutes rather than milliseconds:
///
///   ollama serve &
///   ollama pull qwen3-vl:4b
///   MAGIC_LIVE_MODEL=1 MAGIC_LIVE_MODEL_NAME=qwen3-vl:4b flutter test \
///       test/ai/live_model_test.dart
///
/// Nothing here is mocked. If these pass, a real vision-language model
/// produced a renderable, validated UI tree through the public API.
void main() {
  final env = Platform.environment;
  final live = env['MAGIC_LIVE_MODEL'] == '1';
  final modelName = env['MAGIC_LIVE_MODEL_NAME'] ?? 'qwen3-vl:4b';
  final host = env['MAGIC_LIVE_MODEL_HOST'] ?? 'http://localhost:11434';

  final config = MagicModelConfig(
    endpoint: '$host/v1',
    model: modelName,
    // A small vision model on a laptop is slow. A short timeout here would
    // report a model failure that is really an impatient client.
    // Measured on this machine: a 4B model at roughly 5-12 tokens a second
    // needs two to five minutes for a screen-sized tree.
    timeout: const Duration(minutes: 20),
    temperature: 0.1,
  );

  late MagicOpenAiAdapter adapter;
  late MagicUiGenerator generator;
  final report = StringBuffer();

  // Everything the model actually produced, saved so the results can be
  // inspected afterwards and used to build the walkthrough video. These are
  // real model outputs, not fixtures.
  final captured = <String, Object?>{};

  setUpAll(() {
    // flutter_test installs an HttpOverrides whose client answers every
    // request with an empty HTTP 400, so that unit tests cannot reach the
    // network by accident. These tests are supposed to reach the network, so
    // the override is removed for them -- and only for them.
    HttpOverrides.global = null;
    adapter = MagicOpenAiAdapter(config: config);
    // One repair, not two. Each round trip costs minutes here, and a model
    // that cannot produce a valid tree in two tries will not manage it in
    // three; the extra attempt only tripled the wall clock.
    generator = MagicUiGenerator(adapter: adapter, maxRepairAttempts: 1);
  });

  tearDownAll(() {
    adapter.dispose();
    // A normal `flutter test` run reaches here with the group skipped, and
    // writing then replaced a real report with an empty one named after
    // whichever model happened to be the default. Only a live run reports.
    if (!live) return;
    if (report.isNotEmpty) {
      // ignore: avoid_print
      print('\n===== LIVE MODEL REPORT =====\n$report');
    }
    final out = env['MAGIC_LIVE_OUT'] ?? 'build/live_model_report.json';
    final file = File(out);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(<String, Object?>{
        'model': modelName,
        'host': host,
        'generatedAt': DateTime.now().toIso8601String(),
        'log': report.toString(),
        'runs': captured,
      }),
    );
    // ignore: avoid_print
    print('wrote ${file.path}');
  });

  void record(String label, MagicGenerationResult r) {
    final names = <String>{};
    void walk(MagicUiNode n) {
      names.add(n.type);
      n.children.forEach(walk);
    }

    if (r.document.root != null) walk(r.document.root!);
    report.writeln(
      '$label: ${r.succeeded ? 'ok' : 'FAILED'} · '
      '${r.elapsed.inMilliseconds} ms · ${r.attempts.length} attempt(s) · '
      'tokens ${r.totalTokens ?? 'not reported'} · '
      '${r.issues.length} issue(s) · components ${names.join(', ')}',
    );
    if (r.error != null) report.writeln('    error: ${r.error}');

    captured[label] = <String, Object?>{
      'succeeded': r.succeeded,
      'elapsedMs': r.elapsed.inMilliseconds,
      'attempts': r.attempts.length,
      'tokens': r.totalTokens,
      'issues': r.issues.map((i) => i.toString()).toList(),
      'components': names.toList()..sort(),
      'tree': r.document.root?.toJson(),
      'rawFirstAttempt': r.attempts.isEmpty ? null : r.attempts.first.raw,
    };
  }

  /// Every component the model named must be one the registry really has.
  void expectOnlyKnownComponents(MagicGenerationResult r) {
    final registry = generator.registry;
    final unknown = <String>{};
    void walk(MagicUiNode n) {
      if (!registry.contains(n.type)) unknown.add(n.type);
      n.children.forEach(walk);
    }

    expect(r.document.root, isNotNull,
        reason: 'no tree was produced: ${r.error}');
    walk(r.document.root!);
    expect(unknown, isEmpty, reason: 'invented components: $unknown');
  }

  int nodeCount(MagicUiNode n) =>
      1 + n.children.fold<int>(0, (a, c) => a + nodeCount(c));

  group('live model', () {
    test('the runtime is reachable and serves a vision model', () async {
      final a = await adapter.probe();
      report.writeln('probe: ${a.detail}');
      report.writeln('models served: ${a.models.join(', ')}');
      expect(a.reachable, isTrue, reason: a.detail);
      expect(a.modelPresent, isTrue, reason: a.detail);
    }, timeout: const Timeout(Duration(minutes: 2)));

    for (final prompt in <String, String>{
      'login': 'A login screen with an email field, a password field, a '
          '"remember me" checkbox and a sign-in button.',
      'ecommerce': 'An e-commerce product listing with a search field, three '
          'filter buttons and a responsive grid of six product cards, each '
          'with a title and a price.',
      'analytics': 'An analytics dashboard with four metric cards across the '
          'top and a recent-activity panel below them.',
      'settings': 'A settings page with sections for notifications and '
          'privacy, using switches and a choice picker for the language.',
      'booking': 'A table booking screen with a date field, a party-size '
          'picker, a notes field and a confirm button.',
      'chat': 'A chat interface with a list of three messages and a message '
          'input with a send button.',
    }.entries) {
      test('text to UI: ${prompt.key}', () async {
        final r = await generator.fromDescription(prompt.value);
        record('text/${prompt.key}', r);
        expect(r.succeeded, isTrue, reason: '${r.error}');
        expectOnlyKnownComponents(r);
        expect(nodeCount(r.document.root!), greaterThan(2));
      }, timeout: const Timeout(Duration(minutes: 10)));
    }

    testWidgets('a generated screen renders at phone and desktop widths',
        (tester) async {
      late MagicGenerationResult r;
      await tester.runAsync(() async {
        r = await generator.fromDescription(
          'An admin dashboard with four metric cards and a table of recent '
          'users, each row showing a name and a status badge.',
        );
      });
      record('render/admin', r);
      expect(r.succeeded, isTrue, reason: '${r.error}');

      for (final size in <Size>[
        const Size(320, 568),
        const Size(390, 844),
        const Size(834, 1112),
        const Size(1440, 900),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MagicUiView(
                document: r.document,
                registry: generator.registry,
                data: MagicUiDataModel(),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull,
            reason: 'threw at ${size.width}x${size.height}');
      }
      tester.view.reset();
    }, timeout: const Timeout(Duration(minutes: 10)));

    testWidgets('screenshot to UI reproduces structure from a real reference',
        (tester) async {
      final png = File(
        'example/test/screenshots/12_mobile_premium_saas_light.png',
      ).readAsBytesSync();

      late MagicGenerationResult r;
      await tester.runAsync(() async {
        r = await generator.fromScreenshot(png);
      });
      record('screenshot/12_mobile_premium_saas_light', r);
      expect(r.succeeded, isTrue, reason: '${r.error}');
      expectOnlyKnownComponents(r);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MagicUiView(
              document: r.document,
              registry: generator.registry,
              data: MagicUiDataModel(),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      report.writeln(
        '    tree: ${const JsonEncoder().convert(r.document.root!.toJson())}',
      );
    }, timeout: const Timeout(Duration(minutes: 12)));

    testWidgets('a second screenshot of a different complexity also works',
        (tester) async {
      final png = File(
        'example/test/screenshots/09_desktop_grid_tab.png',
      ).readAsBytesSync();
      late MagicGenerationResult r;
      await tester.runAsync(() async {
        r = await generator.fromScreenshot(png);
      });
      record('screenshot/09_desktop_grid_tab', r);
      expect(r.succeeded, isTrue, reason: '${r.error}');
      expectOnlyKnownComponents(r);
    }, timeout: const Timeout(Duration(minutes: 12)));

    test('refinement changes the screen without discarding it', () async {
      final first = await generator.fromDescription(
        'A settings page with a notifications section containing two '
        'switches.',
      );
      expect(first.succeeded, isTrue, reason: '${first.error}');

      final second = await generator.refine(
        first.document.root!,
        'Add a "Language" choice picker with English, Spanish and Tamil.',
      );
      record('refine/settings', second);
      expect(second.succeeded, isTrue, reason: '${second.error}');
      expectOnlyKnownComponents(second);

      // The refinement must not have thrown the screen away.
      expect(nodeCount(second.document.root!), greaterThan(2));
    }, timeout: const Timeout(Duration(minutes: 15)));
  }, skip: live ? false : 'set MAGIC_LIVE_MODEL=1 with a runtime available');
}
