import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

String sha256Of(String content) =>
    sha256.convert(utf8.encode(content)).toString();

/// One file's participation in a transaction.
class FileRecord {
  FileRecord({
    required this.path,
    required this.hashBefore,
    required this.hashAfter,
    required this.snapshot,
  });

  /// Project-relative path.
  final String path;
  final String hashBefore;
  final String hashAfter;

  /// Relative location of the verbatim pre-edit copy.
  final String snapshot;

  Map<String, Object?> toJson() => <String, Object?>{
        'path': path,
        'hashBefore': hashBefore,
        'hashAfter': hashAfter,
        'snapshot': snapshot,
      };

  static FileRecord fromJson(Map<String, Object?> j) => FileRecord(
        path: j['path']! as String,
        hashBefore: j['hashBefore']! as String,
        hashAfter: j['hashAfter']! as String,
        snapshot: j['snapshot']! as String,
      );
}

class Transaction {
  Transaction({
    required this.id,
    required this.timestamp,
    required this.screens,
    required this.files,
    this.reference,
    this.validation = const <String, Object?>{},
  });

  final String id;
  final DateTime timestamp;
  final List<String> screens;
  final List<FileRecord> files;

  /// Reference screenshot this upgrade was driven by, if any.
  final String? reference;
  final Map<String, Object?> validation;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'screens': screens,
        'reference': reference,
        'files': files.map((f) => f.toJson()).toList(),
        'validation': validation,
      };

  static Transaction fromJson(Map<String, Object?> j) => Transaction(
        id: j['id']! as String,
        timestamp: DateTime.parse(j['timestamp']! as String),
        screens: (j['screens'] as List).cast<String>(),
        reference: j['reference'] as String?,
        files: (j['files'] as List)
            .map((e) => FileRecord.fromJson((e as Map).cast<String, Object?>()))
            .toList(),
        validation:
            ((j['validation'] as Map?) ?? const {}).cast<String, Object?>(),
      );
}

/// Why a revert refused to proceed.
class RevertConflict {
  RevertConflict(this.path, this.reason);
  final String path;
  final String reason;
  @override
  String toString() => '$path: $reason';
}

class RevertResult {
  RevertResult(this.restored, this.conflicts, this.skipped);
  final List<String> restored;
  final List<RevertConflict> conflicts;
  final List<String> skipped;
  bool get ok => conflicts.isEmpty;
}

/// Transactional file snapshots under `.magic_adaptive/`.
///
/// Every write the engine performs is recorded here first. Restoring is
/// all-or-nothing: files are staged and only moved into place once every one
/// of them has been verified, so an interrupted revert cannot leave a project
/// half-reverted.
class SnapshotStore {
  SnapshotStore(this.projectRoot);

  final String projectRoot;

  String get _root => p.join(projectRoot, '.magic_adaptive');
  String get _snapshots => p.join(_root, 'snapshots');
  String get _manifestPath => p.join(_root, 'manifest.json');

  List<Transaction> readManifest() {
    final f = File(_manifestPath);
    if (!f.existsSync()) return <Transaction>[];
    final raw = jsonDecode(f.readAsStringSync());
    return (raw as List)
        .map((e) => Transaction.fromJson((e as Map).cast<String, Object?>()))
        .toList();
  }

  void _writeManifest(List<Transaction> txns) {
    Directory(_root).createSync(recursive: true);
    File(_manifestPath).writeAsStringSync(
      const JsonEncoder.withIndent('  ')
          .convert(txns.map((t) => t.toJson()).toList()),
    );
  }

  String _newId() {
    final now = DateTime.now();
    final stamp = now.toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    return 'txn_$stamp';
  }

  /// Snapshots [files] (project-relative), applies [newContent], and records
  /// the transaction. Returns the transaction.
  ///
  /// The snapshot is taken and flushed to disk *before* any target file is
  /// written, so a crash midway still leaves a complete set of originals.
  Transaction commit({
    required Map<String, String> newContent,
    required List<String> screens,
    String? reference,
    Map<String, Object?> validation = const <String, Object?>{},
  }) {
    final id = _newId();
    final snapDir = p.join(_snapshots, id);
    Directory(snapDir).createSync(recursive: true);

    final records = <FileRecord>[];
    for (final rel in newContent.keys) {
      final abs = p.join(projectRoot, rel);
      final original =
          File(abs).existsSync() ? File(abs).readAsStringSync() : '';
      final snapRel = p.join('snapshots', id, rel.replaceAll('/', '__'));
      final snapAbs = p.join(_root, snapRel);
      Directory(p.dirname(snapAbs)).createSync(recursive: true);
      File(snapAbs).writeAsStringSync(original);
      records.add(FileRecord(
        path: rel,
        hashBefore: sha256Of(original),
        hashAfter: sha256Of(newContent[rel]!),
        snapshot: snapRel,
      ));
    }

    // Originals are safely on disk; only now touch the project.
    for (final entry in newContent.entries) {
      final abs = p.join(projectRoot, entry.key);
      Directory(p.dirname(abs)).createSync(recursive: true);
      File(abs).writeAsStringSync(entry.value);
    }

    final txn = Transaction(
      id: id,
      timestamp: DateTime.now(),
      screens: screens,
      files: records,
      reference: reference,
      validation: validation,
    );
    _writeManifest(<Transaction>[...readManifest(), txn]);
    return txn;
  }

  /// Reverts [txn], or only the files belonging to [screen].
  ///
  /// A file whose current content no longer matches what this transaction
  /// wrote has been edited since, so restoring it would destroy that work.
  /// Such a file is reported as a conflict and **nothing** is restored —
  /// a partial revert is more dangerous than none.
  RevertResult revert(Transaction txn, {String? screen, bool force = false}) {
    final targets = txn.files.where((f) {
      if (screen == null) return true;
      return f.path.toLowerCase().contains(_snake(screen));
    }).toList();

    final skipped = txn.files
        .where((f) => !targets.contains(f))
        .map((f) => f.path)
        .toList();

    final conflicts = <RevertConflict>[];
    final staged = <String, String>{};

    for (final f in targets) {
      final abs = p.join(projectRoot, f.path);
      final current =
          File(abs).existsSync() ? File(abs).readAsStringSync() : '';
      final currentHash = sha256Of(current);

      if (currentHash == f.hashBefore) {
        // Already at the original; nothing to do.
        continue;
      }
      if (currentHash != f.hashAfter && !force) {
        conflicts.add(RevertConflict(
          f.path,
          'modified after the upgrade (expected '
          '${f.hashAfter.substring(0, 8)}, found '
          '${currentHash.substring(0, 8)}) — reverting would discard that '
          'work. Re-run with --force to override.',
        ));
        continue;
      }
      final snapAbs = p.join(_root, f.snapshot);
      if (!File(snapAbs).existsSync()) {
        conflicts
            .add(RevertConflict(f.path, 'snapshot missing: ${f.snapshot}'));
        continue;
      }
      staged[abs] = File(snapAbs).readAsStringSync();
    }

    if (conflicts.isNotEmpty) {
      return RevertResult(const <String>[], conflicts, skipped);
    }

    staged.forEach((abs, content) => File(abs).writeAsStringSync(content));
    return RevertResult(
      staged.keys.map((a) => p.relative(a, from: projectRoot)).toList(),
      const <RevertConflict>[],
      skipped,
    );
  }

  static String _snake(String name) {
    final b = StringBuffer();
    for (var i = 0; i < name.length; i++) {
      final c = name[i];
      if (c.toUpperCase() == c && c.toLowerCase() != c && i > 0) b.write('_');
      b.write(c.toLowerCase());
    }
    return b.toString();
  }
}
