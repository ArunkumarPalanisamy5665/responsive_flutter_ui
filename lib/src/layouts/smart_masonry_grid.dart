import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// A responsive staggered/masonry grid that distributes [children] across
/// columns calculated from [minItemWidth] and [maxColumns].
class SmartMasonryGrid extends StatelessWidget {
  const SmartMasonryGrid({
    super.key,
    required this.children,
    this.minItemWidth = 180,
    this.maxColumns = 4,
    this.spacing = 12,
    this.runSpacing = 12,
  });

  final List<Widget> children;
  final double minItemWidth;
  final int maxColumns;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final rawCols = ((width + spacing) / (minItemWidth + spacing)).floor();
        final cols = math.max(1, math.min(maxColumns, rawCols));
        final buckets = List<List<Widget>>.generate(cols, (_) => <Widget>[]);
        for (var i = 0; i < children.length; i++) {
          buckets[i % cols].add(children[i]);
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var c = 0; c < cols; c++) ...<Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (var r = 0; r < buckets[c].length; r++) ...<Widget>[
                      buckets[c][r],
                      if (r < buckets[c].length - 1)
                        SizedBox(height: runSpacing),
                    ],
                  ],
                ),
              ),
              if (c < cols - 1) SizedBox(width: spacing),
            ],
          ],
        );
      },
    );
  }
}
