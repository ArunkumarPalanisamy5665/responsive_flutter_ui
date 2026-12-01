import 'package:flutter/widgets.dart';
import '../layouts/adaptive_container.dart';
import 'context_extensions.dart';

/// Ergonomic widget chaining extensions for rapid UI layout construction.
extension MagicWidgetExtensions on Widget {
  /// Wraps this widget in [Padding] with equal inset on all sides.
  Widget padAll(double padding) => Padding(
        padding: EdgeInsets.all(padding),
        child: this,
      );

  /// Wraps this widget in horizontal-only [Padding].
  Widget padHorizontal(double padding) => Padding(
        padding: EdgeInsets.symmetric(horizontal: padding),
        child: this,
      );

  /// Wraps this widget in vertical-only [Padding].
  Widget padVertical(double padding) => Padding(
        padding: EdgeInsets.symmetric(vertical: padding),
        child: this,
      );

  /// Wraps this widget in custom symmetric [Padding].
  Widget padSymmetric({double horizontal = 0.0, double vertical = 0.0}) =>
      Padding(
        padding:
            EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical),
        child: this,
      );

  /// Wraps this widget in directional [Padding] on specific sides.
  Widget padOnly({
    double left = 0.0,
    double top = 0.0,
    double right = 0.0,
    double bottom = 0.0,
  }) =>
      Padding(
        padding: EdgeInsets.only(
          left: left,
          top: top,
          right: right,
          bottom: bottom,
        ),
        child: this,
      );

  /// Constrains this widget to [width] and/or [height] via [SizedBox].
  Widget sized({double? width, double? height}) => SizedBox(
        width: width,
        height: height,
        child: this,
      );

  /// Centers this widget using [Center].
  Widget center() => Center(child: this);

  /// Expands this widget inside a [Row], [Column], or [Flex].
  Widget expanded([int flex = 1]) => Expanded(
        flex: flex,
        child: this,
      );

  /// Wraps this widget in [Flexible] inside a [Row], [Column], or [Flex].
  Widget flexible([int flex = 1, FlexFit fit = FlexFit.loose]) => Flexible(
        flex: flex,
        fit: fit,
        child: this,
      );

  /// Fits this widget inside its parent using [FittedBox].
  ///
  /// Note that `BoxFit.scaleDown` shrinks by however much is needed. On a
  /// subtree containing text that cancels the reader's accessibility font
  /// setting, because the larger they ask for the harder it scales back. Use
  /// [SmartOverflowGuard], which enforces a scale floor, or [AdaptiveText] for
  /// text specifically.
  Widget fitted(
          {BoxFit fit = BoxFit.scaleDown,
          Alignment alignment = Alignment.center}) =>
      FittedBox(
        fit: fit,
        alignment: alignment,
        child: this,
      );

  /// Wraps this widget in a [SingleChildScrollView].
  Widget scrollable({
    Axis scrollDirection = Axis.vertical,
    EdgeInsetsGeometry? padding,
  }) =>
      SingleChildScrollView(
        scrollDirection: scrollDirection,
        padding: padding,
        child: this,
      );

  /// Wraps this widget in an [AdaptiveContainer] clamping max readable width on wide screens.
  Widget adaptiveContainer({double maxContentWidth = 600.0}) =>
      AdaptiveContainer(
        maxContentWidth: maxContentWidth,
        child: this,
      );

  /// Conditionally displays this widget or renders [SizedBox.shrink] when [isVisible] is false.
  Widget visible(bool isVisible) => isVisible ? this : const SizedBox.shrink();

  /// Hides this widget when running on a compact mobile screen (< 600dp).
  Widget hideOnMobile(BuildContext context) =>
      context.isMobile ? const SizedBox.shrink() : this;

  /// Hides this widget when running on a medium tablet screen (`600 <= width < 1024dp`).
  Widget hideOnTablet(BuildContext context) =>
      context.isTablet ? const SizedBox.shrink() : this;

  /// Hides this widget when running on desktop (>= 1024dp).
  Widget hideOnDesktop(BuildContext context) =>
      context.isDesktop ? const SizedBox.shrink() : this;

  /// Shows this widget only on mobile screens.
  Widget onlyOnMobile(BuildContext context) =>
      context.isMobile ? this : const SizedBox.shrink();

  /// Shows this widget only on medium tablet screens.
  Widget onlyOnTablet(BuildContext context) =>
      context.isTablet ? this : const SizedBox.shrink();

  /// Shows this widget only on desktop screens.
  Widget onlyOnDesktop(BuildContext context) =>
      context.isDesktop ? this : const SizedBox.shrink();
}

/// Extensions specifically for [Text] widgets.
extension MagicTextExtensions on Text {
  /// Shrinks this text to fit the space available, down to [minShrinkFactor]
  /// of its natural size, then ellipsises or wraps instead of shrinking
  /// further.
  ///
  /// The floor matters: unbounded `FittedBox(scaleDown)` scales text back down
  /// in proportion to however large the reader asked for it, which cancels
  /// their accessibility setting outright. See [AdaptiveText] for the full
  /// rationale.
  Widget autoSize({
    Alignment alignment = Alignment.centerLeft,
    double minShrinkFactor = 0.85,
  }) {
    assert(
      minShrinkFactor > 0.0 && minShrinkFactor <= 1.0,
      'minShrinkFactor must be in (0, 1].',
    );
    if (minShrinkFactor >= 1.0) return this;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth) return this;
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: constraints.maxWidth / minShrinkFactor,
            ),
            child: this,
          ),
        );
      },
    );
  }
}
