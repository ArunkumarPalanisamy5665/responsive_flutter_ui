import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../extensions/context_extensions.dart';

/// A selectable pill or rounded card chip for categories, filters, and sizes.
class MagicChip extends StatefulWidget {
  const MagicChip({
    super.key,
    required this.label,
    this.subtitle,
    this.leading,
    this.selected = false,
    this.onTap,
    this.selectedColor,
    this.selectedForegroundColor,
    this.pill = false,
    this.vertical = false,
  });

  final String label;
  final String? subtitle;
  final Widget? leading;
  final bool selected;
  final VoidCallback? onTap;
  final Color? selectedColor;
  final Color? selectedForegroundColor;
  final bool pill;

  /// When true, stacks [leading] above [label] (useful for category tiles).
  final bool vertical;

  @override
  State<MagicChip> createState() => _MagicChipState();
}

class _MagicChipState extends State<MagicChip> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    final baseBg = widget.selected
        ? (widget.selectedColor ?? scheme.primary)
        : (_hovered
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerLowest);
    final fg = widget.selected
        ? (widget.selectedForegroundColor ?? scheme.onPrimary)
        : scheme.onSurface;
    final subFg =
        widget.selected ? fg.withValues(alpha: 0.85) : scheme.onSurfaceVariant;

    final radius = widget.pill
        ? BorderRadius.circular(999)
        : BorderRadius.circular(tokens.radiusMedium);

    return FocusableActionDetector(
      enabled: widget.onTap != null,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      child: Listener(
        onPointerDown: widget.onTap != null
            ? (_) => setState(() => _pressed = true)
            : null,
        onPointerUp: widget.onTap != null
            ? (_) => setState(() => _pressed = false)
            : null,
        onPointerCancel: widget.onTap != null
            ? (_) => setState(() => _pressed = false)
            : null,
        child: AnimatedScale(
          scale: (_pressed && !disableMotion) ? 0.96 : 1.0,
          duration: tokens.fastDuration,
          curve: tokens.defaultCurve,
          child: AnimatedContainer(
            duration: tokens.fastDuration,
            curve: tokens.defaultCurve,
            decoration: BoxDecoration(
              color: baseBg,
              borderRadius: radius,
              border: widget.selected
                  ? Border.all(
                      color: widget.selectedColor ?? scheme.primary,
                      width: tokens.borderWidth,
                    )
                  : Border.all(
                      color: _focused
                          ? scheme.primary
                          : (_hovered
                              ? scheme.outline
                              : scheme.outlineVariant.withValues(alpha: 0.85)),
                      width: tokens.borderWidth,
                    ),
              boxShadow: _focused
                  ? tokens.focusRingShadow(scheme.primary, alpha: 0.2)
                  : (widget.selected
                      ? tokens.subtleShadow(scheme.shadow)
                      : null),
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: radius,
              child: InkWell(
                onTap: widget.onTap == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        widget.onTap!();
                      },
                borderRadius: radius,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.subtitle != null ? 14 : 11,
                    vertical: widget.subtitle != null ? 8 : 5,
                  ),
                  child: widget.vertical
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (widget.leading != null) ...<Widget>[
                              widget.leading!,
                              const SizedBox(height: 6),
                            ],
                            Text(
                              widget.label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: fg,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (widget.subtitle != null) ...<Widget>[
                              const SizedBox(height: 2),
                              Text(
                                widget.subtitle!,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: subFg,
                                ),
                              ),
                            ],
                          ],
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (widget.leading != null) ...<Widget>[
                              widget.leading!,
                              const SizedBox(width: 6),
                            ],
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  widget.label,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: fg,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (widget.subtitle != null) ...<Widget>[
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.subtitle!,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: subFg,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
