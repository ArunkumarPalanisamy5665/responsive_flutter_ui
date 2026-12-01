import 'package:flutter/widgets.dart';
import 'context_extensions.dart';

/// Shorthand responsive scaling on [num].
///
/// ## Why these take a [BuildContext]
///
/// A responsive value has to be recomputed whenever the viewport changes. In
/// Flutter, a widget only rebuilds when it depends on something that changed,
/// and the only way to declare that dependency is through a [BuildContext].
///
/// A bare getter such as `16.w` has no context, so it can only read a global.
/// It would return a value, but the widget holding it would never be told to
/// rebuild — the number would silently freeze at whatever the viewport was on
/// the first frame, and stay wrong through every window resize, rotation,
/// split-screen change and foldable unfold. That failure is invisible in
/// development and ships to production.
///
/// Passing the context costs one argument and makes the value correct:
///
/// ```dart
/// Container(
///   width: 120.w(context),
///   padding: EdgeInsets.all(16.dp(context)),
///   child: Text('Hello', style: TextStyle(fontSize: 16.sp(context))),
/// )
/// ```
///
/// For spacing, prefer the [MagicGap] widget, which reads its own context and
/// needs no argument at all: `const MagicGap(16)`.
extension MagicNumExtensions on num {
  /// Scales this value as a horizontal dimension.
  double w(BuildContext context, {double? min, double? max}) =>
      context.w(toDouble(), min: min, max: max);

  /// Scales this value as a vertical dimension.
  double h(BuildContext context, {double? min, double? max}) =>
      context.h(toDouble(), min: min, max: max);

  /// Scales this value as a density-independent dimension (width bias).
  double dp(BuildContext context, {double? min, double? max}) =>
      context.dp(toDouble(), min: min, max: max);

  /// Scales this value as a corner radius.
  double r(BuildContext context, {double? min, double? max}) =>
      context.r(toDouble(), min: min, max: max);

  /// Scales this value as an icon size.
  double i(BuildContext context, {double? min, double? max}) =>
      dp(context, min: min, max: max);

  /// Scales this value as a font size.
  ///
  /// Excludes the user's accessibility text scale, which Flutter applies when
  /// the text is laid out. Assign it to `fontSize` directly.
  double f(BuildContext context, {double? min, double? max}) =>
      context.sp(toDouble(), min: min, max: max);

  /// Alias for [f].
  double sp(BuildContext context, {double? min, double? max}) =>
      f(context, min: min, max: max);

  /// Treats this value as a fraction of the viewport width (`0.5` = half).
  double vw(BuildContext context) => context.vw(toDouble());

  /// Treats this value as a fraction of the viewport height.
  double vh(BuildContext context) => context.vh(toDouble());

  /// Treats this value as a percentage (`0`–`100`) of the viewport width.
  double wp(BuildContext context) => context.wp(toDouble());

  /// Treats this value as a percentage (`0`–`100`) of the viewport height.
  double hp(BuildContext context) => context.hp(toDouble());

  /// Uniform scaled padding/margin on all sides (`24.p(context)`).
  EdgeInsets p(BuildContext context) => EdgeInsets.all(dp(context));

  /// Scaled top padding/margin (`24.pt(context)`).
  EdgeInsets pt(BuildContext context) => EdgeInsets.only(top: h(context));

  /// Scaled bottom padding/margin (`24.pb(context)`).
  EdgeInsets pb(BuildContext context) => EdgeInsets.only(bottom: h(context));

  /// Scaled left padding/margin (`16.pl(context)`).
  EdgeInsets pl(BuildContext context) => EdgeInsets.only(left: w(context));

  /// Scaled right padding/margin (`16.pr(context)`).
  EdgeInsets pr(BuildContext context) => EdgeInsets.only(right: w(context));

  /// Scaled horizontal padding/margin (`16.px(context)`).
  EdgeInsets px(BuildContext context) =>
      EdgeInsets.symmetric(horizontal: w(context));

  /// Scaled vertical padding/margin (`16.py(context)`).
  EdgeInsets py(BuildContext context) =>
      EdgeInsets.symmetric(vertical: h(context));

  /// Scaled directional start padding/margin (`16.ps(context)`).
  EdgeInsetsGeometry ps(BuildContext context) =>
      EdgeInsetsDirectional.only(start: w(context));

  /// Scaled directional end padding/margin (`16.pe(context)`).
  EdgeInsetsGeometry pe(BuildContext context) =>
      EdgeInsetsDirectional.only(end: w(context));

  /// Uniform scaled padding on all sides.
  EdgeInsets padAll(BuildContext context) => p(context);

  /// Horizontal-only scaled padding.
  EdgeInsets padHorizontal(BuildContext context) =>
      EdgeInsets.symmetric(horizontal: context.w(toDouble()));

  /// Vertical-only scaled padding.
  EdgeInsets padVertical(BuildContext context) =>
      EdgeInsets.symmetric(vertical: context.h(toDouble()));

  /// A scaled square spacer, usable in both [Row] and [Column] (`12.g(context)`).
  Widget g(BuildContext context) => MagicGap(toDouble());

  /// A scaled square spacer, usable in both [Row] and [Column].
  ///
  /// Equivalent to `MagicGap(this)`, which is preferred because it does not
  /// need a context argument.
  Widget gap(BuildContext context) => MagicGap(toDouble());

  /// A scaled horizontal spacer.
  Widget hGap(BuildContext context) => MagicGap.horizontal(toDouble());

  /// A scaled vertical spacer.
  Widget vGap(BuildContext context) => MagicGap.vertical(toDouble());
}

/// Axis a [MagicGap] occupies.
enum MagicGapAxis {
  /// Scales both dimensions, so one gap works in a [Row] or a [Column].
  both,

  /// Width only.
  horizontal,

  /// Height only.
  vertical,
}

/// A responsive spacer that scales itself from its own [BuildContext].
///
/// Because it resolves the viewport during its own build, it rebuilds on
/// resize without the caller having to thread a context through:
///
/// ```dart
/// Column(
///   children: [
///     Text('Title'),
///     const MagicGap(24),
///     Text('Body'),
///   ],
/// )
/// ```
class MagicGap extends StatelessWidget {
  /// A gap that scales on both axes.
  const MagicGap(this.size, {super.key}) : axis = MagicGapAxis.both;

  /// A gap that only occupies horizontal space.
  const MagicGap.horizontal(this.size, {super.key})
      : axis = MagicGapAxis.horizontal;

  /// A gap that only occupies vertical space.
  const MagicGap.vertical(this.size, {super.key})
      : axis = MagicGapAxis.vertical;

  /// The unscaled spacing, in design-size logical pixels.
  final double size;

  /// Which dimensions this gap occupies.
  final MagicGapAxis axis;

  @override
  Widget build(BuildContext context) {
    switch (axis) {
      case MagicGapAxis.both:
        final scaled = context.w(size);
        return SizedBox(width: scaled, height: scaled);
      case MagicGapAxis.horizontal:
        return SizedBox(width: context.w(size));
      case MagicGapAxis.vertical:
        return SizedBox(height: context.h(size));
    }
  }
}
