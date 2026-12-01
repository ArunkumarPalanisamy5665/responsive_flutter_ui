import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';
import 'magic_stat_card.dart' show MagicGapBox;

/// A calm placeholder for "nothing here yet".
///
/// Empty states are where polished apps and unfinished ones differ most
/// visibly: an unstyled "No data" string is the fastest way to make a screen
/// look broken. This centres a muted icon, a title and an optional action.
///
/// ```dart
/// MagicEmptyState(
///   icon: Icons.inbox_outlined,
///   title: 'Nothing scheduled',
///   message: 'New items will appear here as they arrive.',
/// )
/// ```
class MagicEmptyState extends StatelessWidget {
  const MagicEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.action,
    this.compact = false,
  });

  final String title;
  final String? message;
  final IconData? icon;

  /// Optional call to action, usually a button.
  final Widget? action;

  /// Tightens the vertical padding, for use inside a small panel.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;

    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: compact ? tokens.spaceMedium : tokens.spaceXLarge,
        horizontal: tokens.spaceMedium,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Container(
              padding: EdgeInsets.all(tokens.spaceMedium),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(
                  color: scheme.outlineVariant,
                  width: tokens.borderWidth,
                ),
              ),
              child: Icon(
                icon,
                size: compact ? 20 : 26,
                color: scheme.onSurfaceVariant,
              ),
            ),
            MagicGapBox(height: tokens.spaceMedium),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (message != null) ...<Widget>[
            const MagicGapBox(height: 4),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          if (action != null) ...<Widget>[
            MagicGapBox(height: tokens.spaceMedium),
            action!,
          ],
        ],
      ),
    );
  }
}
