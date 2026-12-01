import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// Visual variant for [MagicIconButton].
enum MagicIconButtonVariant { filled, tonal, outlined, ghost }

/// Size tier for [MagicIconButton].
enum MagicIconButtonSize { sm, md, lg }

/// An accessible, token-driven icon button with variants, loading state,
/// optional badge dot, and keyboard focus ring.
class MagicIconButton extends StatefulWidget {
  const MagicIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.variant = MagicIconButtonVariant.tonal,
    this.size = MagicIconButtonSize.md,
    this.tooltip,
    this.loading = false,
    this.showDot = false,
    this.dotColor,
    this.backgroundColor,
    this.foregroundColor,
    this.circular = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final MagicIconButtonVariant variant;
  final MagicIconButtonSize size;
  final String? tooltip;
  final bool loading;
  final bool showDot;
  final Color? dotColor;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool circular;

  @override
  State<MagicIconButton> createState() => _MagicIconButtonState();
}

class _MagicIconButtonState extends State<MagicIconButton> {
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  double get _dimension {
    switch (widget.size) {
      case MagicIconButtonSize.sm:
        return 34;
      case MagicIconButtonSize.md:
        return 42;
      case MagicIconButtonSize.lg:
        return 50;
    }
  }

  double get _iconSize {
    switch (widget.size) {
      case MagicIconButtonSize.sm:
        return 17;
      case MagicIconButtonSize.md:
        return 20;
      case MagicIconButtonSize.lg:
        return 24;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.magicTokens;
    final enabled = widget.onPressed != null && !widget.loading;

    Color bg;
    Color fg;
    BorderSide? border;

    switch (widget.variant) {
      case MagicIconButtonVariant.filled:
        bg = widget.backgroundColor ?? scheme.primary;
        fg = widget.foregroundColor ?? scheme.onPrimary;
      case MagicIconButtonVariant.tonal:
        bg = widget.backgroundColor ?? scheme.secondaryContainer;
        fg = widget.foregroundColor ?? scheme.onSecondaryContainer;
      case MagicIconButtonVariant.outlined:
        bg = widget.backgroundColor ?? scheme.surfaceContainerLowest;
        fg = widget.foregroundColor ?? scheme.onSurface;
        border = BorderSide(
          color: scheme.outlineVariant,
          width: tokens.borderWidth,
        );
      case MagicIconButtonVariant.ghost:
        bg = widget.backgroundColor ?? Colors.transparent;
        fg = widget.foregroundColor ?? scheme.onSurface;
    }

    final radius = widget.circular
        ? BorderRadius.circular(999)
        : BorderRadius.circular(tokens.radiusSmall + 2);

    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final effectiveBg = _hovered && enabled
        ? (widget.variant == MagicIconButtonVariant.ghost
            ? scheme.surfaceContainerHigh
            : Color.lerp(bg, scheme.onSurface, 0.06) ?? bg)
        : bg;

    Widget button = FocusableActionDetector(
      enabled: enabled,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      child: Listener(
        onPointerDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onPointerUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onPointerCancel:
            enabled ? (_) => setState(() => _pressed = false) : null,
        child: AnimatedScale(
          scale: (_pressed && !disableMotion) ? 0.94 : 1.0,
          duration: tokens.fastDuration,
          curve: tokens.defaultCurve,
          child: Opacity(
            opacity: enabled ? 1.0 : tokens.disabledOpacity,
            child: AnimatedContainer(
              duration: tokens.fastDuration,
              curve: tokens.defaultCurve,
              width: _dimension,
              height: _dimension,
              decoration: BoxDecoration(
                color: effectiveBg,
                borderRadius: radius,
                border: _focused
                    ? Border.all(
                        color: scheme.primary,
                        width: tokens.focusRingWidth,
                      )
                    : (border != null
                        ? Border.fromBorderSide(
                            _hovered && enabled
                                ? border.copyWith(color: scheme.outline)
                                : border,
                          )
                        : null),
                boxShadow: _focused
                    ? tokens.focusRingShadow(scheme.primary, alpha: 0.2)
                    : null,
              ),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: enabled ? widget.onPressed : null,
                  borderRadius: radius,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      if (widget.loading)
                        SizedBox(
                          width: _iconSize - 2,
                          height: _iconSize - 2,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: fg,
                          ),
                        )
                      else
                        Icon(widget.icon, size: _iconSize, color: fg),
                      if (widget.showDot)
                        PositionedDirectional(
                          end: 8,
                          top: 8,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: widget.dotColor ?? scheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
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

    final hitDimension =
        context.isDesktop ? _dimension : math.max(_dimension, 48.0);
    if (hitDimension > _dimension) {
      button = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? widget.onPressed : null,
        child: SizedBox(
          width: hitDimension,
          height: hitDimension,
          child: Center(child: button),
        ),
      );
    }

    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.tooltip,
      child: button,
    );
  }
}
