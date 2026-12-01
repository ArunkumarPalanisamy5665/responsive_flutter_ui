import 'package:flutter/material.dart';
import '../design/tone.dart';
import '../extensions/context_extensions.dart';
import 'adaptive_card.dart';
import 'magic_badge.dart';

/// Layout style for [MagicDeviceTile].
enum MagicDeviceTileVariant {
  /// Horizontal row with icon badge, name/location, live metric, and status/switch.
  row,

  /// Compact vertical/grid tile with progress bar and percentage (great for tablet grids).
  grid,
}

/// Reusable smart-device monitoring card with live reading, status pill,
/// optional power toggle, and optional load-share progress bar.
class MagicDeviceTile extends StatelessWidget {
  const MagicDeviceTile({
    super.key,
    required this.name,
    required this.icon,
    required this.reading,
    this.subtitle,
    this.tone = MagicTone.warning,
    this.statusLabel,
    this.statusTone = MagicTone.success,
    this.isActive = false,
    this.onToggle,
    this.shareFraction,
    this.variant = MagicDeviceTileVariant.row,
    this.onTap,
  });

  final String name;
  final IconData icon;
  final String reading;
  final String? subtitle;
  final MagicTone tone;
  final String? statusLabel;
  final MagicTone statusTone;
  final bool isActive;
  final ValueChanged<bool>? onToggle;
  final double? shareFraction;
  final MagicDeviceTileVariant variant;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;
    final toneColors = tone.resolve(scheme);

    if (variant == MagicDeviceTileVariant.grid) {
      final pct = shareFraction != null
          ? '${(shareFraction!.clamp(0.0, 1.0) * 100).round()}%'
          : null;
      return AdaptiveCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: toneColors.background.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(tokens.radiusSmall),
                  ),
                  child: Icon(icon, size: 18, color: toneColors.foreground),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        reading,
                        maxLines: 1,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (shareFraction != null) ...<Widget>[
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: shareFraction!.clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: scheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            toneColors.foreground),
                      ),
                    ),
                  ),
                  if (pct != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Text(
                      pct,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      );
    }

    return AdaptiveCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: toneColors.background.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(tokens.radiusMedium),
            ),
            child: Icon(icon, size: 20, color: toneColors.foreground),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            reading,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          if (statusLabel != null) ...<Widget>[
            const SizedBox(width: 10),
            MagicBadge(statusLabel!, tone: statusTone),
          ] else if (onToggle != null) ...<Widget>[
            const SizedBox(width: 6),
            Switch.adaptive(
              value: isActive,
              onChanged: onToggle,
            ),
          ],
        ],
      ),
    );
  }
}
