import 'package:flutter/widgets.dart';
import '../extensions/context_extensions.dart';

/// A simple, declarative widget that selects between [mobile], [tablet], and [desktop] views.
///
/// Set [animated] to true to enable smooth animated transitions during window resizing
/// or screen orientation changes.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
    this.animated = false,
    this.transitionDuration = const Duration(milliseconds: 250),
    this.transitionCurve = Curves.easeInOut,
  });

  /// Widget displayed on mobile viewports (< 600dp).
  final Widget mobile;

  /// Optional widget displayed on tablet viewports (`600 <= width < 1024dp`). Defaults to [mobile].
  final Widget? tablet;

  /// Optional widget displayed on desktop viewports (>= 1024dp). Defaults to [tablet] or [mobile].
  final Widget? desktop;

  /// Whether to smoothly crossfade between layouts when breakpoints change.
  final bool animated;

  /// Duration of breakpoint crossfade transition when [animated] is true.
  final Duration transitionDuration;

  /// Animation curve when [animated] is true.
  final Curve transitionCurve;

  @override
  Widget build(BuildContext context) {
    // Routed through context.responsive so MagicLayoutPolicy is honoured:
    // under a non-adaptive policy this always resolves to the mobile layout.
    final activeChild = context.responsive<Widget>(
      mobile: mobile,
      tablet: tablet,
      desktop: desktop,
    );

    if (!animated) {
      return activeChild;
    }

    return AnimatedSwitcher(
      duration: transitionDuration,
      switchInCurve: transitionCurve,
      switchOutCurve: transitionCurve,
      transitionBuilder: (child, animation) {
        return FadeTransition(opacity: animation, child: child);
      },
      child: KeyedSubtree(
        key: ValueKey(context.breakpoint),
        child: activeChild,
      ),
    );
  }
}
