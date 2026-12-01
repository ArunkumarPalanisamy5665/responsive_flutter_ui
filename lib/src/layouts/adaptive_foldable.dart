import 'dart:ui' show DisplayFeature, DisplayFeatureType;
import 'package:flutter/widgets.dart';
import '../extensions/context_extensions.dart';

/// Layout mode when rendering panes across foldable hinges or large screens.
enum AdaptivePaneLayout {
  auto,
  horizontal,
  vertical,
}

/// A foldable-aware two-pane layout that detects physical hinges and folds
/// via Flutter's [DisplayFeature] APIs with zero third-party dependencies.
class AdaptiveTwoPane extends StatelessWidget {
  const AdaptiveTwoPane({
    super.key,
    required this.startPane,
    required this.endPane,
    this.startFlex = 1,
    this.endFlex = 1,
    this.spacing = 16.0,
    this.showSecondaryOnCompact = false,
    this.layout = AdaptivePaneLayout.auto,
  });

  final Widget startPane;
  final Widget endPane;
  final int startFlex;
  final int endFlex;
  final double spacing;
  final bool showSecondaryOnCompact;
  final AdaptivePaneLayout layout;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final displayFeatures = mediaQuery.displayFeatures;

    // Detect if a physical vertical hinge or fold exists
    DisplayFeature? verticalHinge;
    for (final feature in displayFeatures) {
      if ((feature.type == DisplayFeatureType.hinge ||
              feature.type == DisplayFeatureType.fold) &&
          feature.bounds.top == 0 &&
          feature.bounds.bottom >= mediaQuery.size.height) {
        verticalHinge = feature;
        break;
      }
    }

    // Two-pane split is active if a hinge is detected, or the viewport is wide
    // enough. Suppressed entirely when structural adaptation is disabled.
    final isDualScreen = context.magicConfig.allowsStructuralAdaptation &&
        (verticalHinge != null || context.isExpanded || context.isLarge);

    if (!isDualScreen) {
      return showSecondaryOnCompact ? endPane : startPane;
    }

    final hingeGap = verticalHinge != null
        ? verticalHinge.bounds.width.clamp(spacing, 64.0)
        : spacing;

    if (layout == AdaptivePaneLayout.vertical) {
      return Column(
        children: [
          Expanded(flex: startFlex, child: startPane),
          SizedBox(height: hingeGap),
          Expanded(flex: endFlex, child: endPane),
        ],
      );
    }

    return Row(
      children: [
        Expanded(flex: startFlex, child: startPane),
        SizedBox(width: hingeGap),
        Expanded(flex: endFlex, child: endPane),
      ],
    );
  }
}
