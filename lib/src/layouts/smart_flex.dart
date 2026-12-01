import 'package:flutter/widgets.dart';
import '../extensions/context_extensions.dart';

/// Marks a [SmartFlex] child as flexible.
///
/// [SmartFlex] recognises this wrapper and converts it into an [Expanded] when
/// laying out horizontally, dropping the flex when it collapses to a column so
/// the children keep their intrinsic heights (an [Expanded] inside a scrolling
/// column throws an unbounded-height error).
///
/// It must be a **direct** child of [SmartFlex]. Wrapping it in anything else
/// — a `Padding`, a `Builder` — hides it from the parent, and the flex is
/// silently lost. In debug builds that mistake now throws with an explanation
/// rather than quietly mislaying out.
class SmartFlexItem extends StatelessWidget {
  const SmartFlexItem({
    super.key,
    required this.child,
    this.flex = 1,
    this.applyFlexWhenVertical = false,
  }) : assert(flex > 0, 'flex must be greater than zero.');

  final Widget child;

  /// Flex factor applied when the parent lays out horizontally.
  final int flex;

  /// Whether to keep the flex when the parent collapses to a column.
  ///
  /// Leave false inside scroll views, where a flexed child has no bounded
  /// height to divide.
  final bool applyFlexWhenVertical;

  @override
  Widget build(BuildContext context) {
    // SmartFlex unwraps its SmartFlexItem children, so this build method only
    // runs when the item is *not* a direct child of a SmartFlex.
    assert(
      false,
      'SmartFlexItem must be a direct child of SmartFlex.\n'
      'It was built on its own, which means SmartFlex never saw it — most '
      'often because it is nested inside another widget such as Padding, or '
      'used outside a SmartFlex entirely. Its flex ($flex) has been ignored.\n'
      'Move the wrapper so SmartFlex sees it directly, and apply padding to '
      'the inner child instead.',
    );
    return child;
  }
}

/// How [SmartFlex] reflows when space runs short.
enum SmartFlexMode {
  /// Switches between a [Row] and a [Column] based on available width.
  switchDirection,

  /// Wraps children onto the next line when they no longer fit.
  wrap,
}

/// A responsive flex that switches direction or wraps based on the width it is
/// actually given.
///
/// It measures its own constraints rather than the window, so it behaves
/// correctly inside a sidebar, a dialog or a grid cell — not just at the top
/// level of a screen.
class SmartFlex extends StatelessWidget {
  const SmartFlex({
    super.key,
    required this.children,
    this.collapseBreakpoint,
    this.mode = SmartFlexMode.switchDirection,
    double? gap,
    double? spacing,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.mainAxisSize = MainAxisSize.max,
  }) : gap = spacing ?? gap ?? 12.0;

  final List<Widget> children;

  /// Width below which the children stack vertically.
  ///
  /// Defaults to the configured `BreakpointConfig.compactMax`, so a
  /// `SmartFlex` collapses at the same width as the rest of the system. Pass a
  /// value to override it for a specific layout.
  final double? collapseBreakpoint;

  final SmartFlexMode mode;

  /// Space between children.
  final double gap;

  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    final config = context.magicConfig;
    final threshold = collapseBreakpoint ?? config.breakpoints.compactMax;
    final allowsAdaptation = config.allowsStructuralAdaptation;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (mode == SmartFlexMode.wrap) {
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            alignment: _wrapAlignment(mainAxisAlignment),
            crossAxisAlignment: _wrapCrossAlignment(crossAxisAlignment),
            // Unwrap SmartFlexItem: Wrap cannot host an Expanded, and leaving
            // the wrapper in place would trip its own direct-child assert.
            children: <Widget>[
              for (final child in children)
                if (child is SmartFlexItem) child.child else child,
            ],
          );
        }

        final availableWidth = constraints.maxWidth;
        final isVertical = !allowsAdaptation ||
            (availableWidth.isFinite && availableWidth < threshold);

        // A flexed child inside a column with no bounded height is a hard
        // error in Flutter. That combination is easy to reach by accident:
        // put a SmartFlex in a scroll view and let it collapse on a phone.
        // When the height is unbounded, flex has to be dropped rather than
        // forwarded, or the whole subtree throws.
        final canFlexVertically = constraints.hasBoundedHeight;

        final spacedChildren = <Widget>[];
        for (var i = 0; i < children.length; i++) {
          final child = children[i];
          Widget effectiveChild = child;

          if (child is SmartFlexItem) {
            if (isVertical) {
              effectiveChild =
                  (child.applyFlexWhenVertical && canFlexVertically)
                      ? Expanded(flex: child.flex, child: child.child)
                      : child.child;
            } else {
              effectiveChild = Expanded(flex: child.flex, child: child.child);
            }
          } else if (isVertical && !canFlexVertically && child is Flexible) {
            // Covers a raw Expanded or Flexible handed to us directly
            // (Expanded extends Flexible). Keeping it would throw
            // "non-zero flex but incoming height constraints are unbounded",
            // so unwrap it to its child and say why in debug builds.
            assert(() {
              debugPrint(
                'magic_adaptive_ui: SmartFlex collapsed to a column with an '
                'unbounded height and found a raw '
                '${child.runtimeType} child, whose flex cannot be honoured '
                'there. It has been unwrapped to avoid a layout crash.\n'
                'Wrap the child in SmartFlexItem instead: SmartFlex drops the '
                'flex automatically when it collapses, and restores it when '
                'laying out horizontally.',
              );
              return true;
            }());
            effectiveChild = child.child;
          }

          spacedChildren.add(effectiveChild);
          if (i < children.length - 1 && gap > 0) {
            spacedChildren.add(
              isVertical ? SizedBox(height: gap) : SizedBox(width: gap),
            );
          }
        }

        if (isVertical) {
          return Column(
            mainAxisSize: mainAxisSize,
            mainAxisAlignment: mainAxisAlignment,
            crossAxisAlignment: crossAxisAlignment,
            children: spacedChildren,
          );
        }
        return Row(
          mainAxisSize: mainAxisSize,
          mainAxisAlignment: mainAxisAlignment,
          crossAxisAlignment: crossAxisAlignment,
          children: spacedChildren,
        );
      },
    );
  }

  WrapAlignment _wrapAlignment(MainAxisAlignment alignment) {
    switch (alignment) {
      case MainAxisAlignment.start:
        return WrapAlignment.start;
      case MainAxisAlignment.end:
        return WrapAlignment.end;
      case MainAxisAlignment.center:
        return WrapAlignment.center;
      case MainAxisAlignment.spaceBetween:
        return WrapAlignment.spaceBetween;
      case MainAxisAlignment.spaceAround:
        return WrapAlignment.spaceAround;
      case MainAxisAlignment.spaceEvenly:
        return WrapAlignment.spaceEvenly;
    }
  }

  WrapCrossAlignment _wrapCrossAlignment(CrossAxisAlignment alignment) {
    switch (alignment) {
      case CrossAxisAlignment.end:
        return WrapCrossAlignment.end;
      case CrossAxisAlignment.center:
        return WrapCrossAlignment.center;
      case CrossAxisAlignment.start:
      case CrossAxisAlignment.stretch:
      case CrossAxisAlignment.baseline:
        return WrapCrossAlignment.start;
    }
  }
}
