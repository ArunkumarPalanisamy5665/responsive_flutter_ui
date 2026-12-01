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

/// Configuration defining the width thresholds for breakpoint classifications.
@immutable
class BreakpointConfig {
  const BreakpointConfig({
    this.compactMax = 599.0,
    this.mediumMax = 1023.0,
    this.expandedMax = 1439.0,
  }) : assert(
          compactMax < mediumMax && mediumMax < expandedMax,
          'Breakpoint thresholds must be strictly ascending.',
        );

  final double compactMax;
  final double mediumMax;
  final double expandedMax;

  /// Resolves the active [BreakpointClass] based on logical pixel width.
  BreakpointClass resolve(double width) {
    if (width <= compactMax) {
      return BreakpointClass.compact;
    } else if (width <= mediumMax) {
      return BreakpointClass.medium;
    } else if (width <= expandedMax) {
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
