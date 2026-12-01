import 'dart:convert';
import 'dart:io';

import 'package:magic_adaptive_ui_cli/src/diff.dart';
import 'package:magic_adaptive_ui_cli/src/logic_guard.dart';
import 'package:magic_adaptive_ui_cli/src/snapshot_store.dart';
import 'package:magic_adaptive_ui_cli/src/transform.dart';
import 'package:path/path.dart' as p;

/// Screenshot-driven upgrade for a single screen.
///
///   dart run magic_adaptive_ui_cli:upgrade \
///     --screen=BasicOrdersScreen --spec=design_spec.json [--apply]
///
/// Without --apply nothing is written: the default is preview.
int main(List<String> argv) {
  String? screen, specPath, root;
  var apply = false;
  for (final a in argv) {
    if (a.startsWith('--screen=')) {
      screen = a.substring(9);
    } else if (a.startsWith('--spec=')) {
      specPath = a.substring(7);
    } else if (a.startsWith('--project=')) {
      root = a.substring(10);
    } else if (a == '--apply') {
      apply = true;
    }
  }
  root ??= Directory.current.path;

  if (screen == null) {
    stderr.writeln('usage: upgrade --screen=<ClassName> '
        '[--spec=<design_spec.json>] [--project=<dir>] [--apply]');
    return 2;
  }

  // --- Discover the screen by class declaration, not by filename.
  final hits = <String>[];
  for (final f in Directory(p.join(root, 'lib'))
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))) {
    final src = f.readAsStringSync();
    if (RegExp('class\\s+$screen\\b').hasMatch(src)) {
      hits.add(p.relative(f.path, from: root));
    }
  }
  if (hits.isEmpty) {
    stderr.writeln('error: no class named "$screen" under lib/');
    return 1;
  }
  if (hits.length > 1) {
    stderr.writeln('error: "$screen" is declared in ${hits.length} files:');
    for (final h in hits) {
      stderr.writeln('  $h');
    }
    stderr.writeln('refusing to guess — pass an unambiguous name.');
    return 1;
  }

  final rel = hits.single;
  final abs = p.join(root, rel);
  final before = File(abs).readAsStringSync();

  final spec = specPath != null && File(specPath).existsSync()
      ? DesignSpec.fromJson(
          (jsonDecode(File(specPath).readAsStringSync()) as Map)
              .cast<String, Object?>())
      : DesignSpec(radius: 16, spacing: 16, outlined: true);

  final raw = Transformer(spec).run(before);
  // Imports are added after transformation so the emitted file compiles
  // without a manual follow-up edit.
  final result = TransformResult(
    ensureImports(raw.source),
    raw.edits,
    raw.skipped,
  );

  print('Screen      $screen');
  print('File        $rel');
  print('Spec        radius ${spec.radius}  spacing ${spec.spacing}  '
      'outlined ${spec.outlined}');
  print('');

  if (result.edits.isEmpty) {
    print('No applicable transformations. Nothing to do.');
    for (final s in result.skipped) {
      print('  skipped: $s');
    }
    return 0;
  }

  final byRule = <String, int>{};
  for (final e in result.edits) {
    byRule[e.rule] = (byRule[e.rule] ?? 0) + 1;
  }
  print('Proposed transformations');
  byRule.forEach((r, n) => print('  $r  x$n'));
  if (result.skipped.isNotEmpty) {
    print('');
    print('Skipped (reported, not guessed)');
    for (final s in result.skipped) {
      print('  $s');
    }
  }

  // --- Hard gate: the structural logic check runs before anything is written.
  final diffs =
      LogicFingerprint.of(before).diff(LogicFingerprint.of(result.source));
  print('');
  if (diffs.isNotEmpty) {
    print('REJECTED — the patch changes non-presentation structure:');
    for (final d in diffs) {
      print('  $d');
    }
    print('');
    print('Nothing was written.');
    return 1;
  }
  print('Logic guard  PASS — awaits, callbacks, navigation, fields, control '
      'flow and endpoints are unchanged.');

  print('');
  print('Diff');
  for (final l in unifiedDiff(before, result.source)) {
    print('  $l');
  }

  if (!apply) {
    print('');
    print('Preview only. No files were modified. Re-run with --apply to '
        'snapshot and write.');
    return 0;
  }

  final store = SnapshotStore(root);
  final txn = store.commit(
    newContent: <String, String>{rel: result.source},
    screens: <String>[screen],
    reference: specPath,
    validation: <String, Object?>{
      'logicGuard': 'pass',
      'edits': result.edits.length,
    },
  );
  print('');
  print('Applied. Transaction ${txn.id}');
  print('Revert with: dart run magic_adaptive_ui_cli:revert --screen=$screen');
  return 0;
}
