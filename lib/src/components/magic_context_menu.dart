import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// One action inside [MagicContextMenu].
@immutable
class MagicContextAction {
  const MagicContextAction({
    required this.label,
    required this.onTap,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool destructive;
}

/// Opens a right-click / long-press context menu at [globalPosition].
Future<void> showMagicContextMenu(
  BuildContext context, {
  required Offset globalPosition,
  required List<MagicContextAction> actions,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final tokens = context.magicTokens;
  final overlay =
      Navigator.of(context).overlay?.context.findRenderObject() as RenderBox?;
  final overlaySize = overlay?.size ?? MediaQuery.sizeOf(context);

  final selected = await showMenu<int>(
    context: context,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.radiusMedium),
      side: BorderSide(color: scheme.outlineVariant),
    ),
    color: scheme.surfaceContainerLowest,
    position: RelativeRect.fromLTRB(
      globalPosition.dx,
      globalPosition.dy,
      overlaySize.width - globalPosition.dx,
      overlaySize.height - globalPosition.dy,
    ),
    items: <PopupMenuEntry<int>>[
      for (var i = 0; i < actions.length; i++)
        PopupMenuItem<int>(
          value: i,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (actions[i].icon != null) ...<Widget>[
                Icon(
                  actions[i].icon,
                  size: 18,
                  color: actions[i].destructive
                      ? scheme.error
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
              ],
              Text(
                actions[i].label,
                style: TextStyle(
                  color:
                      actions[i].destructive ? scheme.error : scheme.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
    ],
  );

  if (selected != null && selected >= 0 && selected < actions.length) {
    actions[selected].onTap();
  }
}

/// Wraps [child] with right-click and long-press [showMagicContextMenu] support.
class MagicContextMenu extends StatelessWidget {
  const MagicContextMenu({
    super.key,
    required this.actions,
    required this.child,
  });

  final List<MagicContextAction> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onSecondaryTapDown: (d) => showMagicContextMenu(
        context,
        globalPosition: d.globalPosition,
        actions: actions,
      ),
      onLongPressStart: (d) => showMagicContextMenu(
        context,
        globalPosition: d.globalPosition,
        actions: actions,
      ),
      child: child,
    );
  }
}
