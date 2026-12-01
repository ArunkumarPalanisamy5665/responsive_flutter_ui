import 'package:flutter/material.dart';

/// One segment in [MagicBreadcrumbs].
@immutable
class MagicBreadcrumbItem {
  const MagicBreadcrumbItem({
    required this.label,
    this.icon,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
}

/// A responsive horizontal breadcrumb trail for deep navigation hierarchies.
class MagicBreadcrumbs extends StatelessWidget {
  const MagicBreadcrumbs({
    super.key,
    required this.items,
    this.separator = '/',
  });

  final List<MagicBreadcrumbItem> items;
  final String separator;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < items.length; i++) ...<Widget>[
            _buildItem(context, theme, scheme, items[i], i == items.length - 1),
            if (i < items.length - 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  separator,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildItem(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    MagicBreadcrumbItem item,
    bool isLast,
  ) {
    final color = isLast ? scheme.primary : scheme.onSurfaceVariant;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (item.icon != null) ...<Widget>[
          Icon(item.icon, size: 15, color: color),
          const SizedBox(width: 4),
        ],
        Text(
          item.label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: isLast ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );

    if (item.onTap == null || isLast) {
      return isLast
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(6),
              ),
              child: content,
            )
          : content;
    }
    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: content,
      ),
    );
  }
}
