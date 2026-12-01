import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../extensions/context_extensions.dart';

/// One option inside a [MagicSegmentedControl].
@immutable
class MagicSegment<T> {
  const MagicSegment({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// An animated segmented pill control with keyboard & screen reader support.
class MagicSegmentedControl<T> extends StatelessWidget {
  const MagicSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expand = false,
  }) : assert(segments.length >= 2, 'Provide at least 2 segments.');

  final List<MagicSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;

    final isDark = scheme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest
            .withValues(alpha: isDark ? 0.9 : 0.85),
        borderRadius: BorderRadius.circular(tokens.radiusMedium),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.7),
          width: tokens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: <Widget>[
          for (final seg in segments)
            _buildSegment(context, theme, scheme, tokens, seg),
        ],
      ),
    );
  }

  Widget _buildSegment(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    dynamic tokens,
    MagicSegment<T> seg,
  ) {
    final isSelected = seg.value == selected;
    final isDark = scheme.brightness == Brightness.dark;
    final fg = isSelected ? scheme.onSurface : scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(tokens.radiusSmall);

    final child = Semantics(
      button: true,
      selected: isSelected,
      label: seg.label,
      child: AnimatedContainer(
        duration: tokens.normalDuration as Duration,
        curve: tokens.defaultCurve as Curve,
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark
                  ? scheme.surfaceContainerHighest
                  : scheme.surfaceContainerLowest)
              : Colors.transparent,
          borderRadius: radius,
          border: isSelected
              ? Border.all(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? 0.9 : 0.55,
                  ),
                  width: tokens.borderWidth,
                )
              : null,
          boxShadow: isSelected ? tokens.subtleShadow(scheme.shadow) : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          child: InkWell(
            onTap: () {
              if (!isSelected) {
                HapticFeedback.selectionClick();
              }
              onChanged(seg.value);
            },
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (seg.icon != null) ...<Widget>[
                    Icon(seg.icon, size: 16, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      seg.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: fg,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return expand ? Expanded(child: child) : child;
  }
}
