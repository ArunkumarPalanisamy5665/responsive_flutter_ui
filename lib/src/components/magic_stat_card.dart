import 'package:flutter/material.dart';
import '../design/tone.dart';
import '../extensions/context_extensions.dart';
import 'adaptive_card.dart';
import 'adaptive_text.dart';

/// A metric tile: tinted icon, large value, label and an optional delta.
///
/// The single most repeated card in dashboards, and the one most often
/// hand-rolled inconsistently. Sizing, tint and type all come from the active
/// preset, so a row of these stays coherent with the rest of the app.
///
/// ```dart
/// MagicStatCard(
///   icon: Icons.trending_up,
///   label: 'Total revenue',
///   value: r'$48,260',
///   delta: '+12.4%',
///   deltaTone: MagicTone.success,
/// )
/// ```
class MagicStatCard extends StatelessWidget {
  const MagicStatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.leadingIcon = false,
    this.tone = MagicTone.info,
    this.delta,
    this.deltaTone,
    this.caption,
    this.progress,
    this.progressColor,
    this.backgroundColor,
    this.gradient,
    this.onTap,
  });

  /// Short description of the metric, shown under the value.
  final String label;

  /// The metric itself, shown large.
  final String value;

  final IconData? icon;

  /// When true, renders [icon] in a circular tinted badge on the leading side
  /// beside the label and value (modern KPI card layout).
  final bool leadingIcon;

  /// Tint of the icon tile.
  final MagicTone tone;

  /// Optional change indicator, such as `'+12.4%'`.
  final String? delta;

  /// Tone of [delta]. Defaults to [MagicTone.neutral].
  final MagicTone? deltaTone;

  /// Optional secondary line under the label.
  final String? caption;

  /// Optional 0.0..1.0 progress bar rendered at the bottom of the card.
  final double? progress;

  /// Optional explicit color for [progress].
  final Color? progressColor;

  /// Optional card background color override.
  final Color? backgroundColor;

  /// Optional subtle background gradient.
  final Gradient? gradient;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;
    final iconColors = tone.resolve(scheme);

    Widget buildDeltaBadge() {
      final dColors = (deltaTone ?? MagicTone.neutral).resolve(scheme);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: dColors.background,
          borderRadius: BorderRadius.circular(tokens.radiusSmall),
        ),
        child: Text(
          delta!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: dColors.foreground,
            fontWeight: FontWeight.w600,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    Widget buildProgressBar() {
      final clamped = progress!.clamp(0.0, 1.0);
      final barColor = progressColor ?? iconColors.foreground;
      return Column(
        children: <Widget>[
          const MagicGapBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: clamped,
              minHeight: 5,
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      );
    }

    if (leadingIcon) {
      return AdaptiveCard(
        onTap: onTap,
        color: backgroundColor,
        gradient: gradient,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: iconColors.background.withValues(alpha: 0.78),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 20, color: iconColors.foreground),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      AdaptiveText(
                        label,
                        maxLines: 1,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const MagicGapBox(height: 2),
                      AdaptiveText(
                        value,
                        maxLines: 1,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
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
            if (delta != null || caption != null) ...<Widget>[
              const MagicGapBox(height: 8),
              Row(
                children: <Widget>[
                  if (delta != null) buildDeltaBadge(),
                  if (delta != null && caption != null)
                    const SizedBox(width: 8),
                  if (caption != null)
                    Expanded(
                      child: AdaptiveText(
                        caption!,
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            if (progress != null) buildProgressBar(),
          ],
        ),
      );
    }

    return AdaptiveCard(
      onTap: onTap,
      color: backgroundColor,
      gradient: gradient,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: AdaptiveText(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (icon != null) ...<Widget>[
                const SizedBox(width: 8),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: iconColors.background.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(tokens.radiusSmall),
                  ),
                  child: Icon(icon, size: 15, color: iconColors.foreground),
                ),
              ],
            ],
          ),
          const MagicGapBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: AdaptiveText(
                  value,
                  maxLines: 1,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
              if (delta != null) ...<Widget>[
                const SizedBox(width: 8),
                buildDeltaBadge(),
              ] else if (onTap != null)
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
          if (caption != null) ...<Widget>[
            const MagicGapBox(height: 3),
            AdaptiveText(
              caption!,
              maxLines: 1,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          if (progress != null) buildProgressBar(),
        ],
      ),
    );
  }
}

/// A plain fixed-height spacer used inside package components.
///
/// Deliberately not the public `MagicGap`, which scales with the viewport;
/// internal component rhythm is driven by the preset's spacing tokens
/// instead, so it must not be scaled a second time.
class MagicGapBox extends StatelessWidget {
  const MagicGapBox({super.key, this.height = 0, this.width = 0});

  final double height;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(height: height, width: width);
}
