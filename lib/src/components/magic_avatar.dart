import 'package:flutter/material.dart';

/// Size tier for [MagicAvatar].
enum MagicAvatarSize { sm, md, lg, xl }

/// A responsive user avatar supporting network/image providers, initials,
/// fallback icon, and an optional online status indicator dot.
class MagicAvatar extends StatelessWidget {
  const MagicAvatar({
    super.key,
    this.image,
    this.name,
    this.size = MagicAvatarSize.md,
    this.showStatus = false,
    this.online = true,
    this.backgroundColor,
    this.foregroundColor,
  });

  final ImageProvider? image;
  final String? name;
  final MagicAvatarSize size;
  final bool showStatus;
  final bool online;
  final Color? backgroundColor;
  final Color? foregroundColor;

  double get _radius {
    switch (size) {
      case MagicAvatarSize.sm:
        return 16;
      case MagicAvatarSize.md:
        return 22;
      case MagicAvatarSize.lg:
        return 30;
      case MagicAvatarSize.xl:
        return 42;
    }
  }

  String get _initials {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final r = _radius;
    final bg = backgroundColor ?? scheme.primaryContainer;
    final fg = foregroundColor ?? scheme.onPrimaryContainer;

    final avatar = CircleAvatar(
      radius: r,
      backgroundColor: bg,
      foregroundImage: image,
      child: image == null
          ? (_initials.isNotEmpty
              ? Text(
                  _initials,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                    fontSize: r * 0.65,
                  ),
                )
              : Icon(Icons.person_rounded, color: fg, size: r * 0.95))
          : null,
    );

    if (!showStatus) return avatar;

    final dotSize = (r * 0.45).clamp(8.0, 14.0);
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        avatar,
        PositionedDirectional(
          end: 0,
          bottom: 0,
          child: Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: online ? const Color(0xFF16A34A) : scheme.outline,
              shape: BoxShape.circle,
              border: Border.all(
                color: scheme.surfaceContainerLowest,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
