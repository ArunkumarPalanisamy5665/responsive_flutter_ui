import 'package:flutter/widgets.dart';
import '../extensions/context_extensions.dart';

/// A layout container that clamps content to a maximum readable width and applies
/// responsive gutters/padding automatically.
class AdaptiveContainer extends StatelessWidget {
  const AdaptiveContainer({
    super.key,
    required this.child,
    this.maxContentWidth,
    this.padding,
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
  final EdgeInsetsGeometry? padding;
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

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxContentWidth ?? context.magicTokens.contentMaxWidth,
        ),
        child: Padding(
          padding: effectivePadding,
          child: child,
        ),
      ),
    );
  }
}
