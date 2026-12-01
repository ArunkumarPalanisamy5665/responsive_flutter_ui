import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';
import 'adaptive_card.dart';
import 'magic_stat_card.dart' show MagicGapBox;

/// A titled card: heading row, optional trailing action, body, optional footer.
///
/// This is the workhorse container of a dashboard — "Recent activity",
/// "Quick actions", "Pending items". Hand-rolling it is where spacing and type
/// hierarchy usually drift between screens.
///
/// ```dart
/// MagicPanel(
///   title: 'Recent activity',
///   actionLabel: 'View all',
///   onAction: _openActivity,
///   child: Column(children: rows),
/// )
/// ```
class MagicPanel extends StatelessWidget {
  const MagicPanel({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.actionLabel,
    this.onAction,
    this.footer,
    this.padding,
  });

  final Widget child;
  final String? title;
  final String? subtitle;

  /// Widget shown before the title, usually an icon.
  final Widget? leading;

  /// Widget shown at the end of the heading row.
  ///
  /// Takes precedence over [actionLabel]; use it for a badge or a menu.
  final Widget? trailing;

  /// Convenience text action rendered at the end of the heading row.
  final String? actionLabel;
  final VoidCallback? onAction;

  final Widget? footer;
  final EdgeInsetsGeometry? padding;

  bool get _hasHeader =>
      title != null ||
      leading != null ||
      trailing != null ||
      actionLabel != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;

    return AdaptiveCard(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (_hasHeader) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (leading != null) ...<Widget>[
                  leading!,
                  MagicGapBox(width: tokens.spaceSmall),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (title != null)
                        Text(
                          title!,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (subtitle != null) ...<Widget>[
                        const MagicGapBox(height: 2),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null)
                  trailing!
                else if (actionLabel != null)
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: EdgeInsets.symmetric(
                        horizontal: tokens.spaceSmall,
                        vertical: 4,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(actionLabel!),
                  ),
              ],
            ),
            MagicGapBox(height: tokens.spaceMedium),
          ],
          child,
          if (footer != null) ...<Widget>[
            MagicGapBox(height: tokens.spaceMedium),
            footer!,
          ],
        ],
      ),
    );
  }
}
