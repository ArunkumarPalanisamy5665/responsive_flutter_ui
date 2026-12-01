import 'package:flutter/material.dart';
import 'adaptive_button.dart';
import 'adaptive_card.dart';

/// A promotional hero banner card with eyebrow, bold headline, subtitle,
/// optional pill CTA, and trailing visual.
class MagicPromoBanner extends StatelessWidget {
  const MagicPromoBanner({
    super.key,
    required this.headline,
    this.eyebrow,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.trailing,
    this.gradient,
    this.backgroundColor,
    this.actionColor,
    this.actionForegroundColor,
  });

  final String headline;
  final String? eyebrow;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color? actionColor;
  final Color? actionForegroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AdaptiveCard(
      outlined: false,
      padding: const EdgeInsets.all(16),
      color: backgroundColor ?? scheme.primaryContainer,
      gradient: gradient,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (eyebrow != null) ...<Widget>[
                  Text(
                    eyebrow!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  headline,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                if (actionLabel != null && onAction != null) ...<Widget>[
                  const SizedBox(height: 12),
                  AdaptiveButton(
                    pill: true,
                    backgroundColor: actionColor,
                    foregroundColor: actionForegroundColor,
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}
