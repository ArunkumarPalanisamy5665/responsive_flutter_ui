import 'package:flutter/material.dart';
import '../design/tone.dart';
import 'adaptive_button.dart';
import 'adaptive_card.dart';

/// Semantic kind for [MagicStateView].
enum MagicStateKind { empty, error, success, offline }

/// A unified empty, error, success, or offline state view with tinted icon,
/// clear copy, and optional primary/secondary actions.
class MagicStateView extends StatelessWidget {
  const MagicStateView({
    super.key,
    required this.title,
    required this.message,
    this.kind = MagicStateKind.empty,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondaryAction,
  });

  final String title;
  final String message;
  final MagicStateKind kind;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryAction;

  MagicTone get _tone {
    switch (kind) {
      case MagicStateKind.empty:
        return MagicTone.neutral;
      case MagicStateKind.error:
        return MagicTone.danger;
      case MagicStateKind.success:
        return MagicTone.success;
      case MagicStateKind.offline:
        return MagicTone.warning;
    }
  }

  IconData get _defaultIcon {
    switch (kind) {
      case MagicStateKind.empty:
        return Icons.inbox_outlined;
      case MagicStateKind.error:
        return Icons.error_outline_rounded;
      case MagicStateKind.success:
        return Icons.check_circle_outline_rounded;
      case MagicStateKind.offline:
        return Icons.wifi_off_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = _tone.resolve(scheme);

    return AdaptiveCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colors.background,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon ?? _defaultIcon,
              color: colors.foreground,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: <Widget>[
                AdaptiveButton(
                  pill: true,
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
                if (secondaryLabel != null && onSecondaryAction != null)
                  AdaptiveButton(
                    isPrimary: false,
                    pill: true,
                    onPressed: onSecondaryAction,
                    child: Text(secondaryLabel!),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
