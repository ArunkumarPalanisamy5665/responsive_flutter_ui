import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';
import 'magic_icon_button.dart';

/// A responsive pagination bar that shows numbered page pills on tablet/desktop
/// and a compact `Page X of Y` readout on mobile.
class MagicPagination extends StatelessWidget {
  const MagicPagination({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
    this.previousTooltip = 'Previous page',
    this.nextTooltip = 'Next page',
  }) : assert(totalPages >= 1, 'totalPages must be at least 1.');

  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageChanged;

  /// Tooltip for the previous-page button.
  final String previousTooltip;

  /// Tooltip for the next-page button.
  final String nextTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MagicIconButton(
          icon: Icons.chevron_left_rounded,
          variant: MagicIconButtonVariant.outlined,
          size: MagicIconButtonSize.sm,
          tooltip: previousTooltip,
          onPressed:
              currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
        ),
        const SizedBox(width: 8),
        if (context.isCompact || totalPages > 7)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Page $currentPage of $totalPages',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        else
          for (var p = 1; p <= totalPages; p++) ...<Widget>[
            AnimatedContainer(
              duration: tokens.fastDuration,
              curve: tokens.defaultCurve,
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: p == currentPage
                    ? scheme.primary
                    : scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(tokens.radiusSmall),
                border: p == currentPage
                    ? Border.all(
                        color: Color.lerp(scheme.primary, Colors.black, 0.14) ??
                            scheme.primary,
                        width: tokens.borderWidth,
                      )
                    : Border.all(
                        color: scheme.outlineVariant,
                        width: tokens.borderWidth,
                      ),
                boxShadow: p == currentPage
                    ? <BoxShadow>[
                        BoxShadow(
                          color: scheme.primary.withValues(alpha: 0.22),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : tokens.subtleShadow(scheme.shadow),
              ),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(tokens.radiusSmall),
                child: InkWell(
                  onTap: () => onPageChanged(p),
                  borderRadius: BorderRadius.circular(tokens.radiusSmall),
                  child: Center(
                    child: Text(
                      '$p',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: p == currentPage
                            ? scheme.onPrimary
                            : scheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (p < totalPages) const SizedBox(width: 6),
          ],
        const SizedBox(width: 8),
        MagicIconButton(
          icon: Icons.chevron_right_rounded,
          variant: MagicIconButtonVariant.outlined,
          size: MagicIconButtonSize.sm,
          tooltip: nextTooltip,
          onPressed: currentPage < totalPages
              ? () => onPageChanged(currentPage + 1)
              : null,
        ),
      ],
    );
  }
}
