import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../genui/magic_ui_catalog.dart';
import '../genui/magic_ui_node.dart';
import '../genui/magic_ui_registry.dart';
import '../genui/magic_ui_renderer.dart';
import 'magic_model.dart';
import 'magic_ui_prompt.dart';

/// One attempt at getting a usable tree out of a model.
@immutable
class MagicGenerationAttempt {
  const MagicGenerationAttempt({
    required this.index,
    required this.raw,
    required this.issues,
    required this.elapsed,
    this.promptTokens,
    this.completionTokens,
  });

  final int index;

  /// Exactly what the model returned, kept so a failure can be inspected
  /// rather than guessed at.
  final String raw;

  final List<MagicUiIssue> issues;
  final Duration elapsed;
  final int? promptTokens;
  final int? completionTokens;

  bool get clean => issues.isEmpty;
}

/// The outcome of a generation, successful or not.
@immutable
class MagicGenerationResult {
  const MagicGenerationResult({
    required this.document,
    required this.attempts,
    required this.elapsed,
    this.error,
  });

  final MagicUiDocument document;

  /// Every attempt made, in order. More than one means a repair was needed.
  final List<MagicGenerationAttempt> attempts;
  final Duration elapsed;

  /// Set when no usable tree was produced at all.
  final Object? error;

  bool get succeeded => error == null && document.isUsable;

  /// Problems that remained in the tree that was finally accepted.
  List<MagicUiIssue> get issues => document.issues;

  int? get totalTokens {
    var any = false;
    var sum = 0;
    for (final a in attempts) {
      if (a.promptTokens != null) {
        sum += a.promptTokens!;
        any = true;
      }
      if (a.completionTokens != null) {
        sum += a.completionTokens!;
        any = true;
      }
    }
    return any ? sum : null;
  }
}

/// Turns a description or a screenshot into a renderable UI tree.
///
/// This is the orchestration layer and nothing else: it owns the prompt, the
/// validation loop and the bookkeeping, and knows nothing about which model
/// is behind [adapter].
class MagicUiGenerator {
  MagicUiGenerator({
    required this.adapter,
    MagicUiRegistry? registry,
    this.maxRepairAttempts = 2,
  }) : registry = registry ?? magicUiCatalog();

  final MagicModelAdapter adapter;
  final MagicUiRegistry registry;

  /// How many times a malformed answer is sent back for correction.
  ///
  /// Two is a measured compromise, not a guess at a good number: a model
  /// that cannot produce valid JSON in three tries is misconfigured, and
  /// each retry costs a full round trip.
  final int maxRepairAttempts;

  /// Generates a screen from a natural-language description.
  Future<MagicGenerationResult> fromDescription(
    String description, {
    MagicCancelToken? cancel,
  }) {
    return _run(
      <MagicModelMessage>[
        MagicModelMessage.system(MagicUiPrompt.system(registry)),
        MagicModelMessage.user(MagicUiPrompt.fromDescription(description)),
      ],
      cancel: cancel,
    );
  }

  /// Generates a screen from a screenshot.
  ///
  /// Throws [MagicModelException] before spending anything if the adapter
  /// cannot accept images, rather than sending the request and failing with
  /// a server error the caller has to decode.
  Future<MagicGenerationResult> fromScreenshot(
    Uint8List pngBytes, {
    String? notes,
    MagicCancelToken? cancel,
  }) {
    if (!adapter.supportsVision) {
      throw MagicModelException(
        '${adapter.name} is a text-only adapter; a screenshot needs a '
        'vision model such as Qwen3-VL',
      );
    }
    return _run(
      <MagicModelMessage>[
        MagicModelMessage.system(MagicUiPrompt.system(registry)),
        MagicModelMessage.user(
          MagicUiPrompt.fromScreenshot(notes: notes),
          images: <Uint8List>[pngBytes],
        ),
      ],
      cancel: cancel,
    );
  }

  /// Applies a follow-up instruction to a tree that already exists.
  Future<MagicGenerationResult> refine(
    MagicUiNode current,
    String instruction, {
    MagicCancelToken? cancel,
  }) {
    final encoded =
        const JsonEncoder.withIndent('  ').convert(current.toJson());
    return _run(
      <MagicModelMessage>[
        MagicModelMessage.system(MagicUiPrompt.system(registry)),
        MagicModelMessage.user(MagicUiPrompt.refine(instruction, encoded)),
      ],
      cancel: cancel,
    );
  }

  Future<MagicGenerationResult> _run(
    List<MagicModelMessage> messages, {
    MagicCancelToken? cancel,
  }) async {
    final started = DateTime.now();
    final attempts = <MagicGenerationAttempt>[];
    var turns = List<MagicModelMessage>.of(messages);
    MagicUiDocument? best;

    for (var i = 0; i <= maxRepairAttempts; i++) {
      final MagicModelResponse response;
      try {
        response = await adapter.complete(turns, cancel: cancel);
      } on MagicModelCancelled catch (e) {
        return MagicGenerationResult(
          document: best ?? const MagicUiDocument(),
          attempts: attempts,
          elapsed: DateTime.now().difference(started),
          error: e,
        );
      } catch (e) {
        return MagicGenerationResult(
          document: best ?? const MagicUiDocument(),
          attempts: attempts,
          elapsed: DateTime.now().difference(started),
          error: e,
        );
      }

      final document = MagicUiDocument.parse(response.text);
      final problems = _problems(document);
      attempts.add(MagicGenerationAttempt(
        index: i,
        raw: response.text,
        issues: document.issues,
        elapsed: response.elapsed,
        promptTokens: response.promptTokens,
        completionTokens: response.completionTokens,
      ));

      // Keep the best tree seen so far: a later repair that comes back worse
      // must not lose a usable earlier answer.
      if (document.isUsable &&
          (best == null || problems.length < _problems(best).length)) {
        best = document;
      }
      if (document.isUsable && problems.isEmpty) break;
      if (i == maxRepairAttempts) break;

      turns = <MagicModelMessage>[
        ...messages,
        MagicModelMessage(role: 'assistant', text: response.text),
        MagicModelMessage.user(
          MagicUiPrompt.repair(problems, response.text),
        ),
      ];
    }

    return MagicGenerationResult(
      document: best ?? const MagicUiDocument(),
      attempts: attempts,
      elapsed: DateTime.now().difference(started),
      error: best == null ? StateError('no usable tree was produced') : null,
    );
  }

  /// Everything worth asking a model to fix.
  ///
  /// Structural problems found while parsing, plus any component the
  /// registry does not have -- that second check is the one that matters,
  /// because an unknown component is the most common thing a model gets
  /// wrong and the renderer would otherwise show a placeholder box.
  List<String> _problems(MagicUiDocument document) {
    final out = <String>[
      for (final issue in document.issues) issue.toString(),
    ];
    final root = document.root;
    if (root == null) return out;
    final unknown = <String>{};
    void walk(MagicUiNode n) {
      if (!registry.contains(n.type)) unknown.add(n.type);
      n.children.forEach(walk);
    }

    walk(root);
    for (final name in unknown) {
      out.add('"$name" is not a component; use one of: '
          '${registry.names.join(', ')}');
    }
    return out;
  }
}
