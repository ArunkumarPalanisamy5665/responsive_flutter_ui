/// Minimal unified diff for preview output.
List<String> unifiedDiff(String before, String after, {int context = 2}) {
  final a = before.split('\n');
  final b = after.split('\n');

  // LCS table over lines. Screens are small; clarity beats cleverness here.
  final n = a.length, m = b.length;
  final lcs =
      List<List<int>>.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      lcs[i][j] = a[i] == b[j]
          ? lcs[i + 1][j + 1] + 1
          : (lcs[i + 1][j] > lcs[i][j + 1] ? lcs[i + 1][j] : lcs[i][j + 1]);
    }
  }

  final ops = <List<String>>[];
  var i = 0, j = 0;
  while (i < n && j < m) {
    if (a[i] == b[j]) {
      ops.add(<String>[' ', a[i]]);
      i++;
      j++;
    } else if (lcs[i + 1][j] >= lcs[i][j + 1]) {
      ops.add(<String>['-', a[i++]]);
    } else {
      ops.add(<String>['+', b[j++]]);
    }
  }
  while (i < n) {
    ops.add(<String>['-', a[i++]]);
  }
  while (j < m) {
    ops.add(<String>['+', b[j++]]);
  }

  // Keep only changed hunks plus context.
  final keep = List<bool>.filled(ops.length, false);
  for (var k = 0; k < ops.length; k++) {
    if (ops[k][0] != ' ') {
      for (var d = -context; d <= context; d++) {
        final idx = k + d;
        if (idx >= 0 && idx < ops.length) keep[idx] = true;
      }
    }
  }

  final out = <String>[];
  var gap = false;
  for (var k = 0; k < ops.length; k++) {
    if (!keep[k]) {
      if (!gap) {
        out.add('  ...');
        gap = true;
      }
      continue;
    }
    gap = false;
    out.add('${ops[k][0]} ${ops[k][1]}');
  }
  return out;
}
