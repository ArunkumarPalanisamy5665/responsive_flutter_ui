import 'package:flutter/material.dart';

/// Text that absorbs a little overflow by shrinking, without ever shrinking
/// far enough to undo the reader's accessibility setting.
///
/// ## Why there is a shrink floor
///
/// The obvious way to stop text overflowing is `FittedBox(fit: scaleDown)`,
/// and it is a trap. `FittedBox` shrinks by whatever factor is needed, so the
/// harder a reader pushes their system font size up, the harder it scales back
/// down. Measured inside a 120dp box, an unbounded implementation rendered the
/// same physical glyph size at a 3x accessibility setting as at 1x: the setting
/// was silently cancelled, which is precisely the reader it was meant to serve.
///
/// So shrinking is clamped to [minShrinkFactor]. Within that budget the text
/// scales to fit; beyond it the text wraps or ellipsises instead. A layout that
/// ellipsises is a layout problem. A layout that erases an assistive setting is
/// an accessibility failure, and the second is worse.
class AdaptiveText extends StatelessWidget {
  const AdaptiveText(
    this.text, {
    super.key,
    this.style,
    this.fontSize,
    this.fontWeight,
    this.color,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.textAlign,
    this.alignment = AlignmentDirectional.centerStart,
    this.minShrinkFactor = 0.85,
    this.semanticsLabel,
  }) : assert(
          minShrinkFactor > 0.0 && minShrinkFactor <= 1.0,
          'minShrinkFactor must be in (0, 1]. Use 1.0 to disable shrinking.',
        );

  /// The text to display.
  final String text;

  /// Optional text style, merged over the ambient [DefaultTextStyle].
  final TextStyle? style;

  /// Optional explicit font size merged into [style].
  final double? fontSize;

  /// Optional explicit font weight merged into [style].
  final FontWeight? fontWeight;

  /// Optional explicit text color merged into [style].
  final Color? color;

  /// Maximum lines before the text ellipsises.
  final int maxLines;

  /// Overflow handling once the shrink budget is exhausted.
  final TextOverflow overflow;

  /// Horizontal text alignment.
  final TextAlign? textAlign;

  /// Alignment of the text within the available box.
  final AlignmentGeometry alignment;

  /// The smallest fraction of its natural size the text may be shrunk to.
  ///
  /// `0.85` allows a 15% reduction — enough to rescue a label that is slightly
  /// too long, not enough to defeat a reader's font-size preference. Set `1.0`
  /// to disable shrinking entirely and rely only on [overflow].
  final double minShrinkFactor;

  /// Alternative text for screen readers.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final effectiveStyle =
        (fontSize != null || fontWeight != null || color != null)
            ? (style ?? const TextStyle()).copyWith(
                fontSize: fontSize,
                fontWeight: fontWeight,
                color: color,
              )
            : style;

    final content = Text(
      text,
      style: effectiveStyle,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
      semanticsLabel: semanticsLabel,
    );

    if (minShrinkFactor >= 1.0) return content;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth) return content;

        // Give the text more room than is really available — at most
        // `1 / minShrinkFactor` times as much. It lays out (wrapping or
        // ellipsising) inside that wider box, then FittedBox scales the result
        // down to fit. Because the child can never be wider than
        // available / minShrinkFactor, the scale can never fall below
        // minShrinkFactor. The floor is enforced by construction rather than
        // by measuring glyphs.
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: constraints.maxWidth / minShrinkFactor,
            ),
            child: content,
          ),
        );
      },
    );
  }
}
