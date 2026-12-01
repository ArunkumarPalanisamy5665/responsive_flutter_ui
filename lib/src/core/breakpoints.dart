import 'package:flutter/foundation.dart';

/// Standard breakpoint categories for responsive layouts.
enum BreakpointClass {
  compact,
  medium,
  expanded,
  large,
}

/// Convenience extensions on [BreakpointClass].
extension BreakpointClassX on BreakpointClass {
  bool get isCompact => this == BreakpointClass.compact;
  bool get isMedium => this == BreakpointClass.medium;
  bool get isExpanded => this == BreakpointClass.expanded;
  bool get isLarge => this == BreakpointClass.large;
  bool get isMobile => isCompact;
  bool get isTablet => isMedium;
  bool get isDesktop => isExpanded || isLarge;
}

/// Configuration defining the exclusive upper width bounds for breakpoint
/// classifications.
///
/// By default:
/// - `compact`: `width < 600.0`
/// - `medium`: `600.0 <= width < 1024.0`
/// - `expanded`: `1024.0 <= width < 1440.0`
/// - `large`: `width >= 1440.0`
@immutable
class BreakpointConfig {
  /// Creates a [BreakpointConfig] with exclusive upper bounds.
  const BreakpointConfig({
    this.compactMax = 600.0,
    this.mediumMax = 1024.0,
    this.expandedMax = 1440.0,
  }) : assert(
          compactMax < mediumMax && mediumMax < expandedMax,
          'Breakpoint thresholds must be strictly ascending.',
        );

  /// Exclusive upper width bound for [BreakpointClass.compact]
  /// (`width < compactMax`).
  final double compactMax;

  /// Exclusive upper width bound for [BreakpointClass.medium]
  /// (`compactMax <= width < mediumMax`).
  final double mediumMax;

  /// Exclusive upper width bound for [BreakpointClass.expanded]
  /// (`mediumMax <= width < expandedMax`). Widths `>= expandedMax` resolve to
  /// [BreakpointClass.large].
  final double expandedMax;

  /// Resolves the active [BreakpointClass] based on logical pixel width.
  BreakpointClass resolve(double width) {
    if (width < compactMax) {
      return BreakpointClass.compact;
    } else if (width < mediumMax) {
      return BreakpointClass.medium;
    } else if (width < expandedMax) {
      return BreakpointClass.expanded;
    } else {
      return BreakpointClass.large;
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BreakpointConfig &&
        other.compactMax == compactMax &&
        other.mediumMax == mediumMax &&
        other.expandedMax == expandedMax;
  }

  @override
  int get hashCode => Object.hash(compactMax, mediumMax, expandedMax);
}
