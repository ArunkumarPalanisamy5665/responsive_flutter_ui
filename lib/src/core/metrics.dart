import 'package:flutter/widgets.dart';
import 'breakpoints.dart';

/// Encapsulates active window and viewport metrics.
@immutable
class MagicMetrics {
  const MagicMetrics({
    required this.size,
    required this.orientation,
    required this.breakpoint,
    required this.padding,
    required this.viewInsets,
    required this.textScaler,
    required this.devicePixelRatio,
    required this.platformBrightness,
  });

  /// Factory creating metrics from Flutter's [MediaQueryData] and [BreakpointConfig].
  factory MagicMetrics.fromMediaQuery(
    MediaQueryData mediaQuery,
    BreakpointConfig breakpoints,
  ) {
    return MagicMetrics(
      size: mediaQuery.size,
      orientation: mediaQuery.orientation,
      breakpoint: breakpoints.resolve(mediaQuery.size.width),
      padding: mediaQuery.padding,
      viewInsets: mediaQuery.viewInsets,
      textScaler: mediaQuery.textScaler,
      devicePixelRatio: mediaQuery.devicePixelRatio,
      platformBrightness: mediaQuery.platformBrightness,
    );
  }

  final Size size;
  final Orientation orientation;
  final BreakpointClass breakpoint;
  final EdgeInsets padding;
  final EdgeInsets viewInsets;
  final TextScaler textScaler;
  final double devicePixelRatio;
  final Brightness platformBrightness;

  double get width => size.width;
  double get height => size.height;

  bool get isCompact => breakpoint == BreakpointClass.compact;
  bool get isMedium => breakpoint == BreakpointClass.medium;
  bool get isExpanded => breakpoint == BreakpointClass.expanded;
  bool get isLarge => breakpoint == BreakpointClass.large;

  bool get isKeyboardVisible => viewInsets.bottom > 0.0;
  bool get isPortrait => orientation == Orientation.portrait;
  bool get isLandscape => orientation == Orientation.landscape;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MagicMetrics &&
        other.size == size &&
        other.orientation == orientation &&
        other.breakpoint == breakpoint &&
        other.padding == padding &&
        other.viewInsets == viewInsets &&
        other.textScaler == textScaler &&
        other.devicePixelRatio == devicePixelRatio &&
        other.platformBrightness == platformBrightness;
  }

  @override
  int get hashCode => Object.hash(
        size,
        orientation,
        breakpoint,
        padding,
        viewInsets,
        textScaler,
        devicePixelRatio,
        platformBrightness,
      );
}
