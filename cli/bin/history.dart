import 'dart:io';

import 'package:magic_adaptive_ui_cli/src/snapshot_store.dart';

int main(List<String> argv) {
  var root = Directory.current.path;
  for (final a in argv) {
    if (a.startsWith('--project=')) root = a.substring(10);
  }
  final txns = SnapshotStore(root).readManifest();
  if (txns.isEmpty) {
    print('no upgrade history');
    return 0;
  }
  for (var i = 0; i < txns.length; i++) {
    final t = txns[i];
    print('[${i + 1}] ${t.id}');
    print('    when    ${t.timestamp}');
    print('    screens ${t.screens.join(", ")}');
    if (t.reference != null) print('    ref     ${t.reference}');
    print('    files   ${t.files.map((f) => f.path).join(", ")}');
    print('    checks  ${t.validation}');
  }
  return 0;
}
