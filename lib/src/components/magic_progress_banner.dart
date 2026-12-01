import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';
import 'adaptive_card.dart';

/// A soft-tinted banner with an icon badge, message, percentage pill, and
/// sleek gradient progress bar.
class MagicProgressBanner extends StatelessWidget {
  const MagicProgressBanner({
    super.key,
    required this.message,
    required this.progress,
    this.icon = Icons.local_shipping_outlined,
    this.accentColor,
    this.backgroundColor,
  });

  final String message;
  final double progress;
  final IconData icon;
  final Color? accentColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;
    final isDark = scheme.brightness == Brightness.dark;
    final accent = accentColor ?? scheme.primary;
    final clamped = progress.clamp(0.0, 1.0);
    final pct = (clamped * 100).round();

    return AdaptiveCard(
      outlined: true,
      borderSide: BorderSide(
        color: scheme.outlineVariant,
        width: tokens.borderWidth,
      ),
      color: backgroundColor ?? scheme.surfaceContainerLowest,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.20 : 0.10),
                  borderRadius: BorderRadius.circular(tokens.radiusSmall),
                ),
                child: Icon(icon, color: accent, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.20 : 0.10),
                  borderRadius: BorderRadius.circular(tokens.radiusSmall),
                ),
                child: Text(
                  '$pct%',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(999),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => Align(
                alignment: AlignmentDirectional.centerStart,
                child: AnimatedContainer(
                  duration: tokens.normalDuration,
                  curve: tokens.defaultCurve,
                  width: constraints.maxWidth * clamped,
                  height: 5,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
