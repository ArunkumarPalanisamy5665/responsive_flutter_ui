import 'package:flutter/foundation.dart';

/// A single problem found while reading a UI description.
///
/// Validation never throws on bad input. A model that is asked for JSON will
/// sooner or later return JSON that is almost right, and dropping the whole
/// screen because one node is malformed is the wrong trade: the rest of the
/// tree is usually fine and the author needs to see which part was not.
@immutable
class MagicUiIssue {
  const MagicUiIssue(this.path, this.message, {this.fatal = false});

  /// Where the problem is, as a slash path from the root, e.g. `/root/2/text`.
  final String path;
  final String message;

  /// A fatal issue means the node could not be built at all; a non-fatal one
  /// means it was built with a fallback.
  final bool fatal;

  @override
  String toString() => '${fatal ? 'error' : 'warning'} at $path: $message';
}

/// One node of a declarative UI tree.
///
/// The shape follows the A2UI family of generative-UI protocols closely
/// enough to be familiar -- a `type`, a flat `properties` map and a list of
/// `children` -- but this is an independent implementation. It is not an
/// A2UI client and makes no compatibility claim; see `doc/dynamic-ui.md`.
@immutable
class MagicUiNode {
  const MagicUiNode({
    required this.type,
    this.id,
    this.properties = const <String, Object?>{},
    this.children = const <MagicUiNode>[],
  });

  /// The component name, matched against the registry.
  final String type;

  /// Optional stable identity, used for state and for event reporting.
  final String? id;

  final Map<String, Object?> properties;
  final List<MagicUiNode> children;

  MagicUiNode copyWith({
    String? type,
    String? id,
    Map<String, Object?>? properties,
    List<MagicUiNode>? children,
  }) {
    return MagicUiNode(
      type: type ?? this.type,
      id: id ?? this.id,
      properties: properties ?? this.properties,
      children: children ?? this.children,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'type': type,
        if (id != null) 'id': id,
        if (properties.isNotEmpty) 'properties': properties,
        if (children.isNotEmpty)
          'children': children.map((c) => c.toJson()).toList(),
      };

  /// Reads a node tree, collecting problems into [issues] instead of throwing.
  ///
  /// Returns `null` only when nothing usable could be recovered at this
  /// position; the caller decides whether that is fatal for the whole tree
  /// or just for one child.
  static MagicUiNode? fromJson(
    Object? raw,
    List<MagicUiIssue> issues, {
    String path = '',
    int depth = 0,
    List<int>? nodeCount,
  }) {
    final counter = nodeCount ?? <int>[0];
    if (counter[0] >= maxNodes) {
      if (counter[0] == maxNodes) {
        counter[0]++;
        issues.add(MagicUiIssue(
          path.isEmpty ? '/' : path,
          'node count exceeded $maxNodes limit and was truncated',
          fatal: true,
        ));
      }
      return null;
    }
    counter[0]++;
    // A model that loops produces a tree that nests forever. Flutter would
    // hit its own stack limit eventually; failing here names the cause.
    if (depth > maxDepth) {
      issues.add(MagicUiIssue(
        path.isEmpty ? '/' : path,
        'nesting deeper than $maxDepth levels was cut off',
        fatal: true,
      ));
      return null;
    }
    if (raw is! Map) {
      issues.add(MagicUiIssue(
        path.isEmpty ? '/' : path,
        'expected an object, found ${_describe(raw)}',
        fatal: true,
      ));
      return null;
    }

    final type = raw['type'];
    if (type is! String || type.trim().isEmpty) {
      issues.add(MagicUiIssue(
        '$path/type',
        'every node needs a non-empty "type"',
        fatal: true,
      ));
      return null;
    }

    final idRaw = raw['id'];
    final String? id = idRaw is String && idRaw.isNotEmpty ? idRaw : null;
    if (idRaw != null && id == null) {
      issues.add(MagicUiIssue('$path/id', '"id" must be a non-empty string'));
    }

    var properties = const <String, Object?>{};
    final propsRaw = raw['properties'];
    if (propsRaw is Map) {
      properties = propsRaw.map(
        (k, v) => MapEntry(k.toString(), v),
      );
    } else if (propsRaw != null) {
      issues.add(MagicUiIssue(
        '$path/properties',
        'expected an object, found ${_describe(propsRaw)}; ignored',
      ));
    }

    final children = <MagicUiNode>[];
    final childRaw = raw['children'];
    if (childRaw is List) {
      for (var i = 0; i < childRaw.length; i++) {
        if (counter[0] > maxNodes) break;
        final child = fromJson(
          childRaw[i],
          issues,
          path: '$path/$type[$i]',
          depth: depth + 1,
          nodeCount: counter,
        );
        // A bad child is dropped and reported. The siblings still render.
        if (child != null) children.add(child);
      }
    } else if (childRaw != null) {
      issues.add(MagicUiIssue(
        '$path/children',
        'expected a list, found ${_describe(childRaw)}; ignored',
      ));
    }

    return MagicUiNode(
      type: type,
      id: id,
      properties: properties,
      children: children,
    );
  }

  /// Guards against a self-referential or runaway tree.
  static const int maxDepth = 64;

  /// Guards against excessively wide/large trees.
  static const int maxNodes = 500;

  static String _describe(Object? v) {
    if (v == null) return 'null';
    if (v is List) return 'a list';
    if (v is Map) return 'an object';
    return '${v.runtimeType}';
  }

  @override
  String toString() => 'MagicUiNode($type, ${children.length} children)';
}
