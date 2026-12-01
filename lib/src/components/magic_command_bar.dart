import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';
import 'magic_badge.dart';

/// One command entry inside [showMagicCommandBar].
@immutable
class MagicCommandItem {
  const MagicCommandItem({
    required this.label,
    required this.onSelect,
    this.icon,
    this.shortcut,
    this.group,
  });

  final String label;
  final VoidCallback onSelect;
  final IconData? icon;
  final String? shortcut;
  final String? group;
}

/// Opens a Cmd+K / Ctrl+K style command palette dialog.
Future<void> showMagicCommandBar(
  BuildContext context, {
  required List<MagicCommandItem> commands,
  String hintText = 'Type a command or search...',
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _MagicCommandDialog(
      commands: commands,
      hintText: hintText,
    ),
  );
}

class _MagicCommandDialog extends StatefulWidget {
  const _MagicCommandDialog({
    required this.commands,
    required this.hintText,
  });

  final List<MagicCommandItem> commands;
  final String hintText;

  @override
  State<_MagicCommandDialog> createState() => _MagicCommandDialogState();
}

class _MagicCommandDialogState extends State<_MagicCommandDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;
    final filtered = widget.commands
        .where((c) => c.label.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Dialog(
      backgroundColor: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusLarge),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: const Padding(
                    padding: EdgeInsets.all(8),
                    child: MagicBadge('ESC'),
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No matching commands',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final item = filtered[i];
                        return ListTile(
                          leading: item.icon != null
                              ? Icon(item.icon, size: 19)
                              : null,
                          title: Text(item.label),
                          trailing: item.shortcut != null
                              ? MagicBadge(item.shortcut!)
                              : null,
                          onTap: () {
                            Navigator.of(ctx).pop();
                            item.onSelect();
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
