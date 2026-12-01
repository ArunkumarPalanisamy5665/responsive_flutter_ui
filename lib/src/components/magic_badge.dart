import 'package:flutter/material.dart';
import '../design/tone.dart';
import '../extensions/context_extensions.dart';

/// A compact tinted pill for statuses, counts and labels.
///
/// ```dart
/// MagicBadge('3 waiting', tone: MagicTone.warning)
/// MagicBadge('Active', tone: MagicTone.success, dot: true)
/// ```
class MagicBadge extends StatelessWidget {
  const MagicBadge(
    this.label, {
    super.key,
    this.tone = MagicTone.neutral,
    this.icon,
    this.dot = false,
  });

  final String label;
  final MagicTone tone;
  final IconData? icon;

  /// Shows a small filled dot before the label, for live statuses.
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = tone.resolve(scheme);
    final tokens = context.magicTokens;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: tokens.spaceSmall,
        vertical: tokens.spaceSmall * 0.4,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(tokens.radiusSmall),
        border: Border.all(
          color: colors.border ?? colors.foreground.withValues(alpha: 0.18),
          width: tokens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (dot) ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: colors.foreground),
            const SizedBox(width: 4),
          ],
          // Flexible, not a bare Text. A badge is a pill on a row with
          // other things, and a status string long enough to exceed the
          // space available used to push a RenderFlex overflow onto the
          // screen instead of simply ellipsising. One line is right here:
          // a pill that wraps to four lines is not a pill.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.foreground,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
