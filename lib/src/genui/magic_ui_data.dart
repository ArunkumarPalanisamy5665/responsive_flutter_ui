import 'package:flutter/foundation.dart';

/// The observable state a dynamic UI tree reads from and writes to.
///
/// Paths are JSON-Pointer-like and slash separated: `user/name`, `rows/0/id`.
/// A leading slash is accepted and ignored, so `/user/name` is the same path.
///
/// This is deliberately small. It is not a general state-management library
/// and is not meant to replace one: it exists so a tree described as data can
/// bind to values without the host having to hand-write a controller for
/// every generated screen.
class MagicUiDataModel extends ChangeNotifier {
  MagicUiDataModel([Map<String, Object?>? initial])
      : _root = <String, Object?>{...?initial};

  Map<String, Object?> _root;

  /// A read-only view of the whole store.
  Map<String, Object?> get snapshot => Map<String, Object?>.unmodifiable(_root);

  static List<String> _segments(String path) =>
      path.split('/').where((s) => s.isNotEmpty).toList();

  /// Reads [path], or `null` when any segment along the way is missing.
  Object? read(String path) {
    Object? node = _root;
    for (final key in _segments(path)) {
      if (node is Map) {
        node = node[key];
      } else if (node is List) {
        final i = int.tryParse(key);
        if (i == null || i < 0 || i >= node.length) return null;
        node = node[i];
      } else {
        return null;
      }
    }
    return node;
  }

  /// Writes [value] at [path], creating intermediate maps as needed.
  ///
  /// Writing the value a path already holds does not notify: a text field
  /// that echoes its own value back would otherwise rebuild the tree on
  /// every keystroke it did not change.
  void write(String path, Object? value) {
    final keys = _segments(path);
    if (keys.isEmpty) return;
    if (_identical(read(path), value)) return;

    Object? node = _root;
    for (var i = 0; i < keys.length - 1; i++) {
      final key = keys[i];
      if (node is Map) {
        final next = node[key];
        if (next is Map || next is List) {
          node = next;
        } else {
          final created = <String, Object?>{};
          node[key] = created;
          node = created;
        }
      } else if (node is List) {
        final idx = int.tryParse(key);
        if (idx == null || idx < 0 || idx >= node.length) return;
        node = node[idx];
      } else {
        return;
      }
    }

    final last = keys.last;
    if (node is Map) {
      node[last] = value;
    } else if (node is List) {
      final idx = int.tryParse(last);
      if (idx == null || idx < 0 || idx >= node.length) return;
      node[idx] = value;
    } else {
      return;
    }
    notifyListeners();
  }

  /// Merges [patch] into the store, one top-level key at a time.
  void update(Map<String, Object?> patch) {
    var changed = false;
    patch.forEach((key, value) {
      if (!_identical(_root[key], value)) {
        _root[key] = value;
        changed = true;
      }
    });
    if (changed) notifyListeners();
  }

  /// Replaces the whole store.
  void replace(Map<String, Object?> next) {
    _root = <String, Object?>{...next};
    notifyListeners();
  }

  static bool _identical(Object? a, Object? b) {
    if (identical(a, b)) return true;
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_identical(a[i], b[i])) return false;
      }
      return true;
    }
    if (a is Map && b is Map) {
      if (a.length != b.length) return false;
      for (final k in a.keys) {
        if (!b.containsKey(k) || !_identical(a[k], b[k])) return false;
      }
      return true;
    }
    return a == b;
  }
}

/// Resolves `${path}` references inside a property value.
///
/// `'Hello ${user/name}'` becomes `'Hello Ada'`. A whole-string reference
/// such as `'${rows}'` returns the underlying value with its type intact, so
/// a list stays a list rather than becoming its `toString()`.
class MagicUiBinding {
  const MagicUiBinding._();

  static final RegExp _ref = RegExp(r'\$\{([^}]*)\}');

  /// True when [value] contains at least one `${...}` reference.
  static bool isBound(Object? value) => value is String && _ref.hasMatch(value);

  /// Resolves [value] against [data]. Non-strings are returned unchanged.
  static Object? resolve(Object? value, MagicUiDataModel? data) {
    if (value is! String || data == null) return value;
    final whole = _ref.firstMatch(value);
    if (whole != null && whole.start == 0 && whole.end == value.length) {
      return data.read(whole.group(1)!.trim());
    }
    if (!_ref.hasMatch(value)) return value;
    return value.replaceAllMapped(_ref, (m) {
      final resolved = data.read(m.group(1)!.trim());
      return resolved?.toString() ?? '';
    });
  }
}
