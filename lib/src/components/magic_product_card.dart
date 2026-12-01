import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';
import 'adaptive_card.dart';

/// A modern product/item card with media, favorite toggle, title, price, and
/// quick-add action button.
class MagicProductCard extends StatelessWidget {
  const MagicProductCard({
    super.key,
    required this.title,
    required this.price,
    required this.media,
    this.subtitle,
    this.isFavorite = false,
    this.onFavoriteTap,
    this.onAddTap,
    this.onTap,
    this.outlined = false,
    this.accentColor,
  });

  final String title;
  final String price;
  final Widget media;
  final String? subtitle;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onAddTap;
  final VoidCallback? onTap;
  final bool outlined;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;
    final accent = accentColor ?? scheme.primary;

    return AdaptiveCard(
      outlined: outlined,
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      boxShadow: outlined ? null : tokens.ambientShadow(scheme.shadow),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (onFavoriteTap != null)
            Align(
              alignment: AlignmentDirectional.topEnd,
              child: Material(
                color: isFavorite
                    ? scheme.errorContainer.withValues(alpha: 0.65)
                    : scheme.surfaceContainerLow,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onFavoriteTap,
                  customBorder: const CircleBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 16,
                      color:
                          isFavorite ? scheme.error : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          Flexible(
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: media),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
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
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  price,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (onAddTap != null)
                Material(
                  color: accent,
                  borderRadius: BorderRadius.circular(tokens.radiusSmall),
                  child: InkWell(
                    onTap: onAddTap,
                    borderRadius: BorderRadius.circular(tokens.radiusSmall),
                    child: SizedBox(
                      width: 30,
                      height: 30,
                      child: Icon(
                        Icons.add_rounded,
                        color: scheme.onPrimary,
                        size: 18,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
