import 'package:flutter/widgets.dart';
import '../extensions/context_extensions.dart';

/// A layout container that clamps content to a maximum readable width and applies
/// responsive gutters/padding automatically.
class AdaptiveContainer extends StatelessWidget {
  /// Creates an [AdaptiveContainer].
  const AdaptiveContainer({
    super.key,
    required this.child,
    this.maxContentWidth,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.color,
    this.radius,
    this.compactPadding = const EdgeInsets.symmetric(horizontal: 16.0),
    this.mediumPadding = const EdgeInsets.symmetric(horizontal: 24.0),
    this.expandedPadding = const EdgeInsets.symmetric(horizontal: 32.0),
    this.alignment = Alignment.topCenter,
  });

  final Widget child;

  /// Maximum width the content may occupy.
  ///
  /// Defaults to the active preset's `MagicDesignTokens.contentMaxWidth`, so
  /// a brand that widens its measure does so in one place rather than at every
  /// call site. Pass a value to override it for a specific layout.
  final double? maxContentWidth;

  /// Optional explicit width (not double-scaled if already scaled).
  final double? width;

  /// Optional explicit height (not double-scaled if already scaled).
  final double? height;

  final EdgeInsetsGeometry? padding;

  /// Optional outer margin.
  final EdgeInsetsGeometry? margin;

  /// Optional background color.
  final Color? color;

  /// Optional corner radius.
  final double? radius;

  final EdgeInsetsGeometry compactPadding;
  final EdgeInsetsGeometry mediumPadding;
  final EdgeInsetsGeometry expandedPadding;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final effectivePadding = padding ??
        context.responsive<EdgeInsetsGeometry>(
          compact: compactPadding,
          medium: mediumPadding,
          expanded: expandedPadding,
        );

    Widget content = Padding(
      padding: effectivePadding,
      child: child,
    );

    if (color != null || radius != null) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: radius != null ? BorderRadius.circular(radius!) : null,
        ),
        child: content,
      );
    }

    if (width != null || height != null || margin != null) {
      content = Container(
        width: width,
        height: height,
        margin: margin,
        child: content,
      );
    }

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxContentWidth ?? context.magicTokens.contentMaxWidth,
        ),
        child: content,
      ),
    );
  }
}
