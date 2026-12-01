import 'dart:io';

import 'package:magic_adaptive_ui_cli/src/snapshot_store.dart';

int main(List<String> argv) {
  String? screen, root, id;
  var force = false;
  for (final a in argv) {
    if (a.startsWith('--screen=')) {
      screen = a.substring(9);
    } else if (a.startsWith('--project=')) {
      root = a.substring(10);
    } else if (a.startsWith('--id=')) {
      id = a.substring(5);
    } else if (a == '--force') {
      force = true;
    }
  }
  root ??= Directory.current.path;

  final store = SnapshotStore(root);
  final txns = store.readManifest();
  if (txns.isEmpty) {
    stderr.writeln('no upgrade history in .magic_adaptive/');
    return 1;
  }

  final candidates = txns.where((t) {
    if (id != null) return t.id == id;
    if (screen != null) return t.screens.contains(screen);
    return true;
  }).toList();
  if (candidates.isEmpty) {
    stderr.writeln('no transaction matches');
    return 1;
  }

  final txn = candidates.last;
  final r = store.revert(txn, screen: screen, force: force);

  if (!r.ok) {
    stderr.writeln('REFUSED — ${r.conflicts.length} conflict(s):');
    for (final c in r.conflicts) {
      stderr.writeln('  $c');
    }
    stderr.writeln('');
    stderr.writeln('Nothing was restored. A partial revert is more dangerous '
        'than none.');
    return 1;
  }

  print('Reverted ${txn.id}');
  for (final f in r.restored) {
    print('  restored $f');
  }
  if (r.restored.isEmpty) print('  (already at original content)');
  return 0;
}
