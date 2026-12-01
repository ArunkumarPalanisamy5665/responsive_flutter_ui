import 'package:flutter/widgets.dart';
import '../extensions/context_extensions.dart';

/// Declaratively shows or hides a [child] widget based on device category.
class ResponsiveVisibility extends StatelessWidget {
  const ResponsiveVisibility({
    super.key,
    required this.child,
    this.visibleOnMobile = true,
    this.visibleOnTablet = true,
    this.visibleOnDesktop = true,
    this.replacement = const SizedBox.shrink(),
  });

  /// The widget to conditionally render.
  final Widget child;

  /// Whether [child] is visible on mobile viewports (< 600dp).
  final bool visibleOnMobile;

  /// Whether [child] is visible on tablet viewports (`600 <= width < 1024dp`).
  final bool visibleOnTablet;

  /// Whether [child] is visible on desktop viewports (>= 1024dp).
  final bool visibleOnDesktop;

  /// The replacement widget rendered when visibility is false. Defaults to [SizedBox.shrink].
  final Widget replacement;

  @override
  Widget build(BuildContext context) {
    if (context.isMobile && !visibleOnMobile) return replacement;
    if (context.isTablet && !visibleOnTablet) return replacement;
    if (context.isDesktop && !visibleOnDesktop) return replacement;
    return child;
  }
}
