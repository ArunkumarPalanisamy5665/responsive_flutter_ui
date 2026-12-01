import 'package:flutter/widgets.dart';

/// Strategy for handling overflow in [SmartOverflowGuard].
enum OverflowStrategy {
  /// Downscales the child proportionally to fit inside available constraints.
  scaleDown,

  /// Wraps the child in a horizontal scroll view if it overflows.
  scroll,

  /// Clips overflowing content safely.
  clip,
}

/// An intelligent guard that intercepts rigid, fixed-dimension child widgets
/// (such as third-party packages or fixed tables) and prevents RenderFlex overflow.
class SmartOverflowGuard extends StatelessWidget {
  const SmartOverflowGuard({
    super.key,
    required this.child,
    this.strategy = OverflowStrategy.scaleDown,
    this.alignment = Alignment.center,
    this.minScale = 0.85,
  }) : assert(
          minScale > 0.0 && minScale <= 1.0,
          'minScale must be in (0, 1].',
        );

  final Widget child;
  final OverflowStrategy strategy;
  final Alignment alignment;

  /// The smallest fraction of its natural size the child may be scaled to
  /// under [OverflowStrategy.scaleDown].
  ///
  /// Unbounded downscaling silently cancels the reader's accessibility text
  /// setting: the larger they ask for, the harder it shrinks back. The floor
  /// keeps that from happening. If the content still does not fit at this
  /// scale it is allowed to overflow or clip, which is visible and fixable,
  /// rather than quietly unreadable.
  ///
  /// For subtrees containing text, [OverflowStrategy.scroll] is usually the
  /// better choice than scaling at all.
  final double minScale;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth && !constraints.hasBoundedHeight) {
          return child;
        }

        switch (strategy) {
          case OverflowStrategy.scaleDown:
            // Capping the child's width at available / minScale means
            // FittedBox can never scale below minScale: the floor holds by
            // construction, with no measuring.
            return FittedBox(
              fit: BoxFit.scaleDown,
              alignment: alignment,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth.isFinite
                      ? constraints.maxWidth / minScale
                      : double.infinity,
                ),
                child: child,
              ),
            );

          case OverflowStrategy.scroll:
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: child,
            );

          case OverflowStrategy.clip:
            return ClipRect(
              child: child,
            );
        }
      },
    );
  }
}
