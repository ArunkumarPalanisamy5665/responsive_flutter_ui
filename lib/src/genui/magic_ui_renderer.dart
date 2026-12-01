import 'dart:convert';

import 'package:flutter/material.dart';

import 'magic_ui_data.dart';
import 'magic_ui_node.dart';
import 'magic_ui_registry.dart';

/// The result of reading a UI description: what could be built, and what
/// could not.
@immutable
class MagicUiDocument {
  const MagicUiDocument({this.root, this.issues = const <MagicUiIssue>[]});

  final MagicUiNode? root;
  final List<MagicUiIssue> issues;

  bool get isUsable => root != null;
  List<MagicUiIssue> get errors =>
      issues.where((i) => i.fatal).toList(growable: false);
  List<MagicUiIssue> get warnings =>
      issues.where((i) => !i.fatal).toList(growable: false);

  /// Reads a description from decoded JSON.
  ///
  /// Accepts either a bare node (`{"type": ...}`) or an envelope with a
  /// `root` key, because both shapes appear in practice and rejecting one of
  /// them buys nothing.
  factory MagicUiDocument.fromJson(Object? raw) {
    final issues = <MagicUiIssue>[];
    Object? node = raw;
    if (raw is Map && raw['type'] == null) {
      node = raw['root'] ?? raw['surface'] ?? raw['ui'];
      if (node == null) {
        issues.add(const MagicUiIssue(
          '/',
          'no "type" and no "root": nothing to render',
          fatal: true,
        ));
        return MagicUiDocument(issues: issues);
      }
    }
    return MagicUiDocument(
      root: MagicUiNode.fromJson(node, issues),
      issues: issues,
    );
  }

  /// Reads a description from a JSON string.
  ///
  /// Tolerates the ```json fences a chat model adds even when told not to,
  /// and leading prose before the first brace. That is not sloppiness: it is
  /// the difference between a usable integration and one that fails on the
  /// model's ordinary behaviour.
  factory MagicUiDocument.parse(String source) {
    final cleaned = _unwrap(source);
    if (cleaned == null) {
      return const MagicUiDocument(issues: <MagicUiIssue>[
        MagicUiIssue('/', 'no JSON object found in the response', fatal: true),
      ]);
    }
    try {
      return MagicUiDocument.fromJson(jsonDecode(cleaned));
    } on FormatException catch (e) {
      return MagicUiDocument(issues: <MagicUiIssue>[
        MagicUiIssue('/', 'invalid JSON: ${e.message}', fatal: true),
      ]);
    }
  }

  static String? _unwrap(String source) {
    var s = source.trim();
    final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(s);
    if (fence != null) s = fence.group(1)!.trim();
    final start = s.indexOf('{');
    final end = s.lastIndexOf('}');
    if (start < 0 || end <= start) return null;
    return s.substring(start, end + 1);
  }

  Map<String, Object?> toJson() => <String, Object?>{'root': root?.toJson()};
}

/// Renders a [MagicUiDocument] with the components in a [MagicUiRegistry].
///
/// Unknown components do not break the screen. They render as a visible,
/// labelled placeholder and are reported through [onIssues], because a
/// generated screen that silently omits a third of itself is worse than one
/// that says what it could not build.
class MagicUiView extends StatefulWidget {
  const MagicUiView({
    super.key,
    required this.document,
    required this.registry,
    this.data,
    this.onEvent,
    this.onIssues,
    this.showPlaceholders = true,
  });

  final MagicUiDocument document;
  final MagicUiRegistry registry;
  final MagicUiDataModel? data;
  final MagicUiEventHandler? onEvent;

  /// Called after each build with everything that went wrong in it.
  final void Function(List<MagicUiIssue> issues)? onIssues;

  /// When false, an unsupported component renders as nothing at all rather
  /// than as a placeholder. Useful for screenshots, wrong for development.
  final bool showPlaceholders;

  @override
  State<MagicUiView> createState() => _MagicUiViewState();
}

class _MagicUiViewState extends State<MagicUiView> {
  @override
  void initState() {
    super.initState();
    widget.data?.addListener(_onData);
  }

  @override
  void didUpdateWidget(covariant MagicUiView old) {
    super.didUpdateWidget(old);
    if (old.data != widget.data) {
      old.data?.removeListener(_onData);
      widget.data?.addListener(_onData);
    }
  }

  @override
  void dispose() {
    widget.data?.removeListener(_onData);
    super.dispose();
  }

  void _onData() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final root = widget.document.root;
    final issues = <MagicUiIssue>[...widget.document.issues];
    final child = root == null
        ? _unbuildable(context, 'nothing to render')
        : _build(context, root, '', issues);

    if (widget.onIssues != null) {
      // After the frame: reporting during build would rebuild the host
      // mid-build, which Flutter rightly refuses.
      final report = List<MagicUiIssue>.unmodifiable(issues);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.onIssues?.call(report),
      );
    }
    return child;
  }

  Widget _build(
    BuildContext context,
    MagicUiNode node,
    String path,
    List<MagicUiIssue> issues,
  ) {
    final component = widget.registry.lookup(node.type);
    final here = '$path/${node.type}';
    if (component == null) {
      issues.add(MagicUiIssue(here, 'unsupported component "${node.type}"'));
      return widget.showPlaceholders
          ? _unsupported(context, node.type)
          : const SizedBox.shrink();
    }
    if (!component.acceptsChildren && node.children.isNotEmpty) {
      issues.add(MagicUiIssue(
        here,
        '"${node.type}" takes no children; ${node.children.length} ignored',
      ));
    }

    final ui = MagicUiContext(
      node: node,
      data: widget.data,
      issues: issues,
      path: here,
      onEvent: widget.onEvent,
      buildChild: (child, childPath) =>
          _build(context, child, childPath, issues),
    );

    try {
      return component.builder(context, ui);
    } catch (error, stack) {
      // One component throwing must not take the screen with it.
      issues.add(MagicUiIssue(here, 'failed to build: $error', fatal: true));
      assert(() {
        debugPrint('MagicUiView: ${node.type} at $here threw\n$error\n$stack');
        return true;
      }());
      return widget.showPlaceholders
          ? _unbuildable(context, '${node.type} failed')
          : const SizedBox.shrink();
    }
  }

  Widget _unsupported(BuildContext context, String type) {
    final scheme = Theme.of(context).colorScheme;
    return _Placeholder(
      label: 'Unsupported: $type',
      color: scheme.outline,
      background: scheme.surfaceContainerHighest,
    );
  }

  Widget _unbuildable(BuildContext context, String message) {
    final scheme = Theme.of(context).colorScheme;
    return _Placeholder(
      label: message,
      color: scheme.error,
      background: scheme.errorContainer,
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.label,
    required this.color,
    required this.background,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: background,
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style:
              Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
        ),
      ),
    );
  }
}
