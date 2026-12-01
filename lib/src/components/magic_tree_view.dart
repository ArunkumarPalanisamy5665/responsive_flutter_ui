import 'package:flutter/material.dart';

/// A node in [MagicTreeView].
@immutable
class MagicTreeNode<T> {
  const MagicTreeNode({
    required this.label,
    this.value,
    this.icon,
    this.children = const <MagicTreeNode<dynamic>>[],
  });

  final String label;
  final T? value;
  final IconData? icon;
  final List<MagicTreeNode<dynamic>> children;
}

/// An expandable hierarchical tree view for desktop sidebars & file browsers.
class MagicTreeView extends StatefulWidget {
  const MagicTreeView({
    super.key,
    required this.nodes,
    this.onNodeTap,
    this.indent = 16.0,
  });

  final List<MagicTreeNode<dynamic>> nodes;
  final ValueChanged<MagicTreeNode<dynamic>>? onNodeTap;
  final double indent;

  @override
  State<MagicTreeView> createState() => _MagicTreeViewState();
}

class _MagicTreeViewState extends State<MagicTreeView> {
  final Set<MagicTreeNode<dynamic>> _expanded = <MagicTreeNode<dynamic>>{};

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final node in widget.nodes) _buildNode(context, node, 0),
      ],
    );
  }

  Widget _buildNode(
    BuildContext context,
    MagicTreeNode<dynamic> node,
    int depth,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasChildren = node.children.isNotEmpty;
    final isOpen = _expanded.contains(node);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            if (hasChildren) {
              setState(() {
                if (isOpen) {
                  _expanded.remove(node);
                } else {
                  _expanded.add(node);
                }
              });
            }
            widget.onNodeTap?.call(node);
          },
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: depth * widget.indent + 8,
              end: 8,
              top: 7,
              bottom: 7,
            ),
            child: Row(
              children: <Widget>[
                if (hasChildren)
                  Icon(
                    isOpen
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_right_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  )
                else
                  const SizedBox(width: 16),
                const SizedBox(width: 4),
                Icon(
                  node.icon ??
                      (hasChildren
                          ? (isOpen
                              ? Icons.folder_open_rounded
                              : Icons.folder_rounded)
                          : Icons.insert_drive_file_outlined),
                  size: 16,
                  color: hasChildren ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    node.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight:
                          hasChildren ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasChildren && isOpen)
          for (final child in node.children)
            _buildNode(context, child, depth + 1),
      ],
    );
  }
}
