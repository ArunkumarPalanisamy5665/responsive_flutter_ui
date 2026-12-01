import 'dart:io';

import 'package:magic_adaptive_ui_cli/src/logic_guard.dart';
import 'package:magic_adaptive_ui_cli/src/snapshot_store.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const original = '''
import 'package:flutter/material.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _controller = TextEditingController();
  double _total = 0;

  Future<void> _submit() async {
    final res = await api.post('/orders', body: {'amount': _total});
    if (res.ok) {
      Navigator.pushNamed(context, '/receipt');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Color(0xFFEEEEEE),
        padding: EdgeInsets.all(8.0),
        child: ElevatedButton(
          onPressed: _submit,
          child: Text('Pay'),
        ),
      ),
    );
  }
}
''';

void main() {
  group('LogicFingerprint', () {
    test('a pure restyle is accepted', () {
      // Only presentation changed: container -> card, colour -> theme,
      // padding widened. Every binding is untouched.
      const restyled = '''
import 'package:flutter/material.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _controller = TextEditingController();
  double _total = 0;

  Future<void> _submit() async {
    final res = await api.post('/orders', body: {'amount': _total});
    if (res.ok) {
      Navigator.pushNamed(context, '/receipt');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AdaptiveCard(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: FilledButton(
            onPressed: _submit,
            child: Text('Pay'),
          ),
        ),
      ),
    );
  }
}
''';
      final diff =
          LogicFingerprint.of(original).diff(LogicFingerprint.of(restyled));
      expect(diff, isEmpty, reason: diff.join('\n'));
    });

    test('a dropped callback is rejected', () {
      final broken =
          original.replaceAll('onPressed: _submit', 'onPressed: () {}');
      final diff =
          LogicFingerprint.of(original).diff(LogicFingerprint.of(broken));
      expect(diff.any((d) => d.contains('callbackTargets')), isTrue,
          reason: 'dropping onPressed: _submit must be caught');
    });

    test('a changed API endpoint is rejected', () {
      final broken = original.replaceAll("'/orders'", "'/v2/orders'");
      final diff =
          LogicFingerprint.of(original).diff(LogicFingerprint.of(broken));
      expect(diff, isNotEmpty);
      expect(diff.any((d) => d.contains('/orders')), isTrue);
    });

    test('a removed navigation call is rejected', () {
      final broken =
          original.replaceAll("Navigator.pushNamed(context, '/receipt');", '');
      final diff =
          LogicFingerprint.of(original).diff(LogicFingerprint.of(broken));
      expect(diff.any((d) => d.contains('navigation')), isTrue);
    });

    test('a dropped controller field is rejected', () {
      final broken = original.replaceAll(
          'final _controller = TextEditingController();', '');
      final diff =
          LogicFingerprint.of(original).diff(LogicFingerprint.of(broken));
      expect(diff.any((d) => d.contains('fieldDeclarations')), isTrue);
    });

    test('a removed conditional is rejected', () {
      final broken = original.replaceAll('if (res.ok) {', 'if (true) {');
      final diff =
          LogicFingerprint.of(original).diff(LogicFingerprint.of(broken));
      expect(diff.any((d) => d.contains('controlFlow')), isTrue);
    });
  });

  group('SnapshotStore', () {
    late Directory tmp;
    late SnapshotStore store;
    const rel = 'lib/checkout_screen.dart';

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('magic_snap_test');
      final f = File(p.join(tmp.path, rel));
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(original);
      store = SnapshotStore(tmp.path);
    });

    tearDown(() => tmp.deleteSync(recursive: true));

    String current() => File(p.join(tmp.path, rel)).readAsStringSync();

    test('commit writes the new content and records the original', () {
      final txn = store.commit(
        newContent: <String, String>{rel: '// upgraded\n'},
        screens: <String>['CheckoutScreen'],
      );
      expect(current(), '// upgraded\n');
      expect(txn.files.single.hashBefore, sha256Of(original));
      expect(store.readManifest(), hasLength(1));
    });

    test('revert restores the original byte-for-byte', () {
      final txn = store.commit(
        newContent: <String, String>{rel: '// upgraded\n'},
        screens: <String>['CheckoutScreen'],
      );
      final r = store.revert(txn);
      expect(r.ok, isTrue, reason: r.conflicts.join('\n'));
      expect(current(), original);
    });

    test('a file edited after the upgrade is a conflict, not an overwrite', () {
      final txn = store.commit(
        newContent: <String, String>{rel: '// upgraded\n'},
        screens: <String>['CheckoutScreen'],
      );
      // The developer keeps working on the upgraded file.
      File(p.join(tmp.path, rel))
          .writeAsStringSync('// upgraded\n// my work\n');

      final r = store.revert(txn);
      expect(r.ok, isFalse);
      expect(r.conflicts.single.reason, contains('modified after the upgrade'));
      expect(current(), '// upgraded\n// my work\n',
          reason: 'the developer edit must survive a refused revert');
    });

    test('nothing is restored when any file conflicts', () {
      const relB = 'lib/other_screen.dart';
      File(p.join(tmp.path, relB))
        ..createSync(recursive: true)
        ..writeAsStringSync('// B original\n');

      final txn = store.commit(
        newContent: <String, String>{
          rel: '// A upgraded\n',
          relB: '// B upgraded\n',
        },
        screens: <String>['CheckoutScreen', 'OtherScreen'],
      );
      // Only B is edited afterwards.
      File(p.join(tmp.path, relB))
          .writeAsStringSync('// B upgraded\n// mine\n');

      final r = store.revert(txn);
      expect(r.ok, isFalse);
      expect(current(), '// A upgraded\n',
          reason: 'A must NOT be rolled back while B is in conflict — a '
              'partial revert is worse than none');
    });

    test('force overrides a conflict when explicitly asked', () {
      final txn = store.commit(
        newContent: <String, String>{rel: '// upgraded\n'},
        screens: <String>['CheckoutScreen'],
      );
      File(p.join(tmp.path, rel)).writeAsStringSync('// edited\n');
      final r = store.revert(txn, force: true);
      expect(r.ok, isTrue);
      expect(current(), original);
    });

    test('reverting twice is safe', () {
      final txn = store.commit(
        newContent: <String, String>{rel: '// upgraded\n'},
        screens: <String>['CheckoutScreen'],
      );
      expect(store.revert(txn).ok, isTrue);
      final second = store.revert(txn);
      expect(second.ok, isTrue, reason: 'already-original files are no-ops');
      expect(current(), original);
    });
  });
}
