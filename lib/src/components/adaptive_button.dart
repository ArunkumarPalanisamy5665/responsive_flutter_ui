import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../extensions/context_extensions.dart';

/// Visual variant for [AdaptiveButton], inspired by Shadcn UI and Forui.
enum MagicButtonVariant { primary, secondary, outline, ghost, destructive }

/// An adaptive button that scales touch targets, internal padding, and tactile
/// press/hover/focus feedback based on device class.
class AdaptiveButton extends StatefulWidget {
  const AdaptiveButton({
    super.key,
    required this.onPressed,
    this.child,
    this.text,
    this.icon,
    this.isPrimary = true,
    this.variant,
    this.isLoading = false,
    this.backgroundColor,
    this.foregroundColor,
    this.expand = false,
    this.pill = false,
    this.borderRadius,
  }) : assert(
          child != null || text != null,
          'Provide either child or text to AdaptiveButton.',
        );

  final VoidCallback? onPressed;

  /// Button content widget. Optional when [text] is provided.
  final Widget? child;

  /// Optional shorthand label used when [child] is omitted.
  final String? text;
  final Widget? icon;
  final bool isPrimary;

  /// Optional explicit visual variant. When null, falls back to [isPrimary]
  /// (`primary` when true, `outline` when false) for backwards compatibility.
  final MagicButtonVariant? variant;

  /// When true, displays a compact spinner and disables taps to prevent
  /// duplicate submissions.
  final bool isLoading;
  final Color? backgroundColor;
  final Color? foregroundColor;

  /// When true, stretches the button to fill available horizontal width when
  /// given bounded width constraints.
  ///
  /// Inside unbounded-width parents (such as a [Row] without [Expanded], or
  /// [IntrinsicWidth]), the button safely falls back to its intrinsic width
  /// instead of throwing an unbounded-width error.
  final bool expand;

  /// When true, uses a full pill ([StadiumBorder]) shape.
  final bool pill;

  /// Optional explicit border radius (ignored when [pill] is true).
  final BorderRadiusGeometry? borderRadius;

  @override
  State<AdaptiveButton> createState() => _AdaptiveButtonState();
}

class _AdaptiveButtonState extends State<AdaptiveButton> {
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  MagicButtonVariant get _resolvedVariant =>
      widget.variant ??
      (widget.isPrimary
          ? MagicButtonVariant.primary
          : MagicButtonVariant.outline);

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.magicTokens;
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final effectiveOnPressed = widget.isLoading ? null : widget.onPressed;
    final enabled = effectiveOnPressed != null;

    // Touch-friendly on compact mobile (minimum 48dp), density-efficient on desktop
    final minHeight = context.responsive<double>(
      compact: 48.0,
      medium: 44.0,
      expanded: 40.0,
    );

    final horizontalPadding = context.responsive<double>(
      compact: 18.0,
      medium: 20.0,
      expanded: 22.0,
    );

    final OutlinedBorder shape = widget.pill
        ? const StadiumBorder()
        : RoundedRectangleBorder(
            borderRadius: widget.borderRadius ??
                BorderRadius.circular(tokens.radiusMedium),
          );

    final BorderRadius resolvedRadius = widget.pill
        ? tokens.pillBorderRadius
        : (widget.borderRadius is BorderRadius
            ? widget.borderRadius! as BorderRadius
            : BorderRadius.circular(tokens.radiusMedium));

    final variant = _resolvedVariant;
    final spinnerColor = widget.foregroundColor ??
        switch (variant) {
          MagicButtonVariant.primary => scheme.onPrimary,
          MagicButtonVariant.destructive => scheme.onError,
          MagicButtonVariant.secondary => scheme.onSecondaryContainer,
          MagicButtonVariant.outline ||
          MagicButtonVariant.ghost =>
            scheme.primary,
        };

    final Widget? leadingIcon = widget.isLoading
        ? SizedBox.square(
            dimension: 15,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: spinnerColor,
            ),
          )
        : widget.icon;

    final bool isDisabled = widget.onPressed == null;
    final Color baseColor = widget.backgroundColor ??
        switch (variant) {
          MagicButtonVariant.primary => scheme.primary,
          MagicButtonVariant.destructive => isDark
              ? (Color.lerp(scheme.error, const Color(0xFFB91C1C), 0.55) ??
                  const Color(0xFFDC2626))
              : scheme.error,
          MagicButtonVariant.secondary => scheme.secondaryContainer,
          MagicButtonVariant.outline => scheme.surfaceContainerLowest,
          MagicButtonVariant.ghost => Colors.transparent,
        };

    final Color fgColor = widget.foregroundColor ??
        switch (variant) {
          MagicButtonVariant.primary => scheme.onPrimary,
          MagicButtonVariant.destructive =>
            isDark ? Colors.white : scheme.onError,
          MagicButtonVariant.secondary => scheme.onSecondaryContainer,
          MagicButtonVariant.outline ||
          MagicButtonVariant.ghost =>
            scheme.onSurface,
        };

    final Color effectiveBg = isDisabled
        ? (variant == MagicButtonVariant.ghost
            ? Colors.transparent
            : scheme.onSurface.withValues(alpha: 0.08))
        : (widget.isLoading
            ? baseColor.withValues(alpha: 0.82)
            : (_hovered
                ? switch (variant) {
                    MagicButtonVariant.primary ||
                    MagicButtonVariant.destructive =>
                      Color.lerp(
                              baseColor, Colors.white, isDark ? 0.10 : 0.08) ??
                          baseColor,
                    MagicButtonVariant.secondary =>
                      Color.lerp(baseColor, scheme.primary, 0.08) ?? baseColor,
                    MagicButtonVariant.outline => scheme.surfaceContainerLow,
                    MagicButtonVariant.ghost => scheme.surfaceContainerHigh,
                  }
                : baseColor));

    final bool hasSheen = enabled &&
        (variant == MagicButtonVariant.primary ||
            variant == MagicButtonVariant.destructive);

    final Gradient? gradient = hasSheen
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color.lerp(effectiveBg, Colors.white, isDark ? 0.08 : 0.06) ??
                  effectiveBg,
              Color.lerp(effectiveBg, Colors.black, isDark ? 0.06 : 0.08) ??
                  effectiveBg,
            ],
          )
        : null;

    final Border? border = switch (variant) {
      MagicButtonVariant.primary || MagicButtonVariant.destructive => enabled
          ? Border.all(
              color: Color.lerp(baseColor, Colors.black, 0.16) ?? baseColor,
              width: tokens.borderWidth,
            )
          : null,
      MagicButtonVariant.secondary => Border.all(
          color: scheme.primary.withValues(alpha: 0.18),
          width: tokens.borderWidth,
        ),
      MagicButtonVariant.outline => Border.all(
          color: _hovered && enabled ? scheme.outline : scheme.outlineVariant,
          width: tokens.borderWidth,
        ),
      MagicButtonVariant.ghost => null,
    };

    final List<BoxShadow>? shadows = _focused
        ? tokens.focusRingShadow(
            variant == MagicButtonVariant.destructive
                ? scheme.error
                : scheme.primary,
          )
        : (enabled &&
                (variant == MagicButtonVariant.primary ||
                    variant == MagicButtonVariant.destructive)
            ? <BoxShadow>[
                BoxShadow(
                  color: baseColor.withValues(alpha: isDark ? 0.30 : 0.22),
                  blurRadius: _hovered ? 12 : 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : (enabled && variant == MagicButtonVariant.outline
                ? tokens.subtleShadow(scheme.shadow)
                : null));

    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
          color:
              !isDisabled ? fgColor : scheme.onSurface.withValues(alpha: 0.38),
          fontWeight: FontWeight.w600,
          letterSpacing: 0.05,
        );

    final Widget labelChild = widget.child ?? Text(widget.text!);
    final Widget innerButton;
    switch (variant) {
      case MagicButtonVariant.primary:
      case MagicButtonVariant.destructive:
      case MagicButtonVariant.secondary:
        final style = FilledButton.styleFrom(
          minimumSize: Size(64, minHeight),
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 8,
          ),
          shape: shape,
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          foregroundColor: fgColor,
          disabledForegroundColor: widget.isLoading && !isDisabled
              ? fgColor
              : scheme.onSurface.withValues(alpha: 0.38),
          shadowColor: Colors.transparent,
          elevation: 0,
          textStyle: labelStyle,
        );
        innerButton = leadingIcon != null
            ? FilledButton.icon(
                onPressed: effectiveOnPressed,
                style: style,
                icon: leadingIcon,
                label: labelChild,
              )
            : FilledButton(
                onPressed: effectiveOnPressed,
                style: style,
                child: labelChild,
              );
      case MagicButtonVariant.outline:
        final outStyle = OutlinedButton.styleFrom(
          minimumSize: Size(64, minHeight),
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 8,
          ),
          shape: shape,
          backgroundColor: Colors.transparent,
          foregroundColor: fgColor,
          side: BorderSide.none,
          textStyle: labelStyle,
        );
        innerButton = leadingIcon != null
            ? OutlinedButton.icon(
                onPressed: effectiveOnPressed,
                style: outStyle,
                icon: leadingIcon,
                label: labelChild,
              )
            : OutlinedButton(
                onPressed: effectiveOnPressed,
                style: outStyle,
                child: labelChild,
              );
      case MagicButtonVariant.ghost:
        final ghostStyle = TextButton.styleFrom(
          minimumSize: Size(64, minHeight),
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 8,
          ),
          shape: shape,
          backgroundColor: Colors.transparent,
          foregroundColor: fgColor,
          textStyle: labelStyle,
        );
        innerButton = leadingIcon != null
            ? TextButton.icon(
                onPressed: effectiveOnPressed,
                style: ghostStyle,
                icon: leadingIcon,
                label: labelChild,
              )
            : TextButton(
                onPressed: effectiveOnPressed,
                style: ghostStyle,
                child: labelChild,
              );
    }

    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final Widget buttonSurface = FocusableActionDetector(
      enabled: enabled,
      onShowHoverHighlight: (v) {
        if (_hovered != v) setState(() => _hovered = v);
      },
      onShowFocusHighlight: (v) {
        if (_focused != v) setState(() => _focused = v);
      },
      child: AnimatedContainer(
        duration: tokens.fastDuration,
        curve: tokens.defaultCurve,
        decoration: BoxDecoration(
          color: gradient == null ? effectiveBg : null,
          gradient: gradient,
          borderRadius: resolvedRadius,
          border: border,
          boxShadow: shadows,
        ),
        child: innerButton,
      ),
    );

    final Widget result = (!enabled || disableMotion)
        ? buttonSurface
        : Listener(
            onPointerDown: (_) => _setPressed(true),
            onPointerUp: (_) => _setPressed(false),
            onPointerCancel: (_) => _setPressed(false),
            child: AnimatedScale(
              scale: _pressed ? 0.975 : 1.0,
              duration: tokens.fastDuration,
              curve: tokens.defaultCurve,
              child: buttonSurface,
            ),
          );

    if (!widget.expand) return result;
    return _ExpandIfBounded(child: result);
  }
}

class _ExpandIfBounded extends SingleChildRenderObjectWidget {
  const _ExpandIfBounded({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderExpandIfBounded();
}

class _RenderExpandIfBounded extends RenderProxyBox {
  @override
  void performLayout() {
    final childConstraints = constraints.hasBoundedWidth
        ? BoxConstraints(
            minWidth: constraints.maxWidth,
            maxWidth: constraints.maxWidth,
            minHeight: constraints.minHeight,
            maxHeight: constraints.maxHeight,
          )
        : constraints;
    child!.layout(childConstraints, parentUsesSize: true);
    size = child!.size;
  }
}
