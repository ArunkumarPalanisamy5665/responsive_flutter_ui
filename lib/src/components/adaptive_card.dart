import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// A card component with responsive padding, elevation, and desktop hover interaction.
class AdaptiveCard extends StatefulWidget {
  const AdaptiveCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.elevation,
    this.hoverElevation,
    this.color,
    this.gradient,
    this.boxShadow,
    this.outlined,
    this.borderSide,
    this.borderRadius,
    this.accentEdgeColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? elevation;
  final double? hoverElevation;
  final Color? color;

  /// Optional gradient fill (e.g. for promo banners or hero cards).
  final Gradient? gradient;

  /// Optional custom shadows for soft, modern surface separation.
  final List<BoxShadow>? boxShadow;

  /// Overrides the active preset's [MagicDesignTokens.outlined] setting.
  ///
  /// Pass `false` to omit the card border line even in outlined presets,
  /// or `true` to force a hairline border.
  final bool? outlined;

  /// Explicit border side; when provided, overrides [outlined].
  final BorderSide? borderSide;

  /// Explicit corner radius; defaults to [MagicDesignTokens.radiusLarge].
  final BorderRadiusGeometry? borderRadius;

  /// Optional 3dp vertical status accent bar on the leading edge of the card.
  final Color? accentEdgeColor;

  final VoidCallback? onTap;

  @override
  State<AdaptiveCard> createState() => _AdaptiveCardState();
}

class _AdaptiveCardState extends State<AdaptiveCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final effectivePadding = widget.padding ??
        context.responsive<EdgeInsetsGeometry>(
          compact: const EdgeInsets.all(14.0),
          medium: const EdgeInsets.all(16.0),
          expanded: const EdgeInsets.all(18.0),
        );

    // Radius and resting elevation come from the active preset's tokens, so
    // picking MagicPreset.minimal really does produce a flat, tight-cornered
    // card instead of the same card every other preset renders.
    final tokens = context.magicTokens;
    final radius =
        widget.borderRadius ?? BorderRadius.circular(tokens.radiusLarge);
    final inkRadius = radius is BorderRadius
        ? radius
        : BorderRadius.circular(tokens.radiusLarge);

    // An outlined preset separates surfaces with a hairline, not a shadow, so
    // its resting elevation is zero and hover must not quietly reintroduce a
    // drop shadow — that is precisely the combination that reads as dated.
    final outlined = widget.outlined ?? tokens.outlined;
    final baseElevation =
        widget.elevation ?? (outlined ? 0.0 : tokens.cardElevation);
    final effectiveElevation = _isHovered
        ? (widget.hoverElevation ??
            (outlined ? baseElevation : baseElevation + 2.0))
        : baseElevation;

    // Outlined cards express hover by strengthening the border instead.
    final scheme = Theme.of(context).colorScheme;
    final BorderSide side = widget.borderSide ??
        (outlined
            ? BorderSide(
                color: _isHovered ? scheme.outline : scheme.outlineVariant,
                width: tokens.borderWidth,
              )
            : BorderSide.none);

    Widget cardContent = Padding(
      padding: effectivePadding,
      child: widget.child,
    );

    if (widget.accentEdgeColor != null) {
      cardContent = Stack(
        children: <Widget>[
          cardContent,
          PositionedDirectional(
            start: 0,
            top: 10,
            bottom: 10,
            width: 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: widget.accentEdgeColor,
                borderRadius: const BorderRadiusDirectional.horizontal(
                  end: Radius.circular(3),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (widget.onTap != null) {
      cardContent = InkWell(
        onTap: widget.onTap,
        borderRadius: inkRadius,
        child: cardContent,
      );
    }

    final Widget card = (widget.gradient != null || widget.boxShadow != null)
        ? Container(
            margin: widget.margin,
            decoration: BoxDecoration(
              color: widget.gradient == null
                  ? (widget.color ?? scheme.surfaceContainerLowest)
                  : null,
              gradient: widget.gradient,
              borderRadius: radius,
              border:
                  side == BorderSide.none ? null : Border.fromBorderSide(side),
              boxShadow: widget.boxShadow,
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: inkRadius,
              clipBehavior: Clip.antiAlias,
              child: cardContent,
            ),
          )
        : Card(
            margin: widget.margin,
            elevation: effectiveElevation,
            color: widget.color,
            shape: RoundedRectangleBorder(borderRadius: radius, side: side),
            child: cardContent,
          );

    final disableMotion = MediaQuery.disableAnimationsOf(context);
    Widget result = card;

    if (widget.onTap != null && !disableMotion) {
      result = Listener(
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: AnimatedScale(
          scale: _isPressed ? 0.985 : 1.0,
          duration: tokens.fastDuration,
          curve: tokens.defaultCurve,
          child: result,
        ),
      );
    }

    final enableHover = widget.onTap != null || context.isDesktop;
    return MouseRegion(
      cursor:
          widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: enableHover ? (_) => setState(() => _isHovered = true) : null,
      onExit: enableHover ? (_) => setState(() => _isHovered = false) : null,
      child: result,
    );
  }
}
