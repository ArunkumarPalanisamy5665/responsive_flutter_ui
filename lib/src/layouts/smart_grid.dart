import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// How a [SmartGrid] determines the height of its items.
enum SmartGridSizing {
  /// Items are sized by `childAspectRatio`. Fast and uniform, but a fixed
  /// ratio cannot know how tall the content actually is, so text-heavy items
  /// will overflow once they wrap — especially at large accessibility text
  /// scales.
  aspectRatio,

  /// Items get an explicit `mainAxisExtent` in logical pixels. Use when all
  /// items genuinely are the same known height.
  fixedExtent,

  /// Items are laid out by their own intrinsic height, so each row is as tall
  /// as its tallest item and content can never overflow vertically.
  ///
  /// This is the overflow-safe choice for cards containing text. It is backed
  /// by [Wrap] rather than [GridView], so it builds all children eagerly and
  /// does not scroll by itself — put it inside a scroll view. For long or
  /// infinite lists prefer [aspectRatio] or [fixedExtent] with
  /// `SmartGrid.builder`, which build lazily.
  intrinsic,
}

/// A constraint-aware grid that derives its column count from the available
/// width and a minimum item width.
///
/// ```dart
/// SmartGrid(
///   minItemWidth: 260,
///   maxItemWidth: 400,
///   sizing: SmartGridSizing.intrinsic,
///   children: cards,
/// )
/// ```
class SmartGrid extends StatelessWidget {
  const SmartGrid({
    super.key,
    required this.children,
    this.minItemWidth = 260.0,
    this.maxItemWidth,
    this.spacing = 16.0,
    this.runSpacing = 16.0,
    this.maxColumns,
    this.balanceRows = false,
    this.childAspectRatio = 1.0,
    this.mainAxisExtent,
    this.sizing = SmartGridSizing.aspectRatio,
    this.shrinkWrap = false,
    this.physics,
    this.padding,
    this.alignment = WrapAlignment.start,
  })  : assert(minItemWidth > 0, 'minItemWidth must be greater than zero.'),
        assert(
          maxItemWidth == null || maxItemWidth >= minItemWidth,
          'maxItemWidth must be greater than or equal to minItemWidth.',
        ),
        assert(
          sizing != SmartGridSizing.fixedExtent || mainAxisExtent != null,
          'SmartGridSizing.fixedExtent requires mainAxisExtent.',
        );

  /// Builds items on demand instead of eagerly.
  ///
  /// Not supported with [SmartGridSizing.intrinsic], which must measure every
  /// child.
  const factory SmartGrid.builder({
    Key? key,
    required int itemCount,
    required NullableIndexedWidgetBuilder itemBuilder,
    double minItemWidth,
    double? maxItemWidth,
    double spacing,
    double runSpacing,
    int? maxColumns,
    double childAspectRatio,
    double? mainAxisExtent,
    SmartGridSizing sizing,
    bool shrinkWrap,
    ScrollPhysics? physics,
    EdgeInsetsGeometry? padding,
  }) = _SmartGridBuilder;

  final List<Widget> children;

  /// The narrowest an item may be. Drives how many columns fit.
  final double minItemWidth;

  /// The widest an item may be.
  ///
  /// Once the computed column width exceeds this, the grid adds columns rather
  /// than letting items stretch — and if it has already hit [maxColumns], the
  /// whole grid is centred at its natural width instead of ballooning.
  final double? maxItemWidth;

  final double spacing;
  final double runSpacing;

  /// Hard cap on the column count, regardless of available width.
  final int? maxColumns;

  /// Whether to prefer a column count that fills every row evenly.
  ///
  /// Four cards in a space that fits three columns lay out as 3 + 1, which
  /// reads as a mistake rather than a grid. With this enabled the grid drops
  /// to two columns and shows 2 x 2 instead. It gives up at most one column,
  /// so a count with no useful divisor -- seven items in three columns -- is
  /// left alone rather than collapsed into a single file.
  final bool balanceRows;

  /// Item width-to-height ratio, used when [sizing] is
  /// [SmartGridSizing.aspectRatio].
  final double childAspectRatio;

  /// Explicit item height, used when [sizing] is
  /// [SmartGridSizing.fixedExtent].
  final double? mainAxisExtent;

  /// How item heights are determined.
  final SmartGridSizing sizing;

  /// Whether the underlying scroll view should size itself to its contents.
  ///
  /// Leave this false when the grid is the primary scrollable. Set it true
  /// (together with `physics: NeverScrollableScrollPhysics()`) when nesting
  /// the grid inside another scroll view — or use
  /// [SmartGridSizing.intrinsic], which does not scroll at all.
  final bool shrinkWrap;

  final ScrollPhysics? physics;
  final EdgeInsetsGeometry? padding;

  /// Horizontal alignment of rows when [sizing] is
  /// [SmartGridSizing.intrinsic].
  final WrapAlignment alignment;

  /// Computes the optimal column count for [availableWidth].
  ///
  /// Solves `(columns * minItemWidth) + ((columns - 1) * spacing) <=
  /// availableWidth`, then applies [maxColumns] and, when [maxItemWidth] is
  /// given, adds columns so items never exceed that width.
  static int calculateColumnCount({
    required double availableWidth,
    required double minItemWidth,
    double spacing = 16.0,
    int? maxColumns,
    double? maxItemWidth,
    int? balanceItemCount,
  }) {
    if (!availableWidth.isFinite || availableWidth <= 0) return 1;
    if (minItemWidth <= 0) return 1;

    final fitting =
        ((availableWidth + spacing) / (minItemWidth + spacing)).floor();
    var columns = math.max(1, fitting);

    // If each column would be wider than allowed, add columns until they fit.
    if (maxItemWidth != null && maxItemWidth > 0) {
      while (itemWidthFor(
                availableWidth: availableWidth,
                columns: columns,
                spacing: spacing,
              ) >
              maxItemWidth &&
          (maxColumns == null || columns < maxColumns)) {
        columns++;
      }
    }

    if (maxColumns != null && maxColumns > 0) {
      columns = math.min(columns, maxColumns);
    }
    columns = math.max(1, columns);

    if (balanceItemCount != null && balanceItemCount > 0) {
      columns = balancedColumnCount(
        columns: columns,
        itemCount: balanceItemCount,
      );
    }
    return math.max(1, columns);
  }

  /// Adjusts [columns] so [itemCount] items fill every row, when that costs
  /// at most one column.
  ///
  /// Returns [columns] unchanged when the items already divide evenly, when
  /// they all fit on one row, or when the only even split would be a steep
  /// drop -- seven items are better shown as 3 + 3 + 1 than as a single
  /// column of seven.
  static int balancedColumnCount({
    required int columns,
    required int itemCount,
  }) {
    if (columns <= 1 || itemCount <= 0) return columns;
    if (itemCount <= columns) return math.min(columns, itemCount);
    if (itemCount % columns == 0) return columns;

    for (var c = columns - 1; c >= columns - 1 && c >= 2; c--) {
      if (itemCount % c == 0) return c;
    }
    return columns;
  }

  /// The width each item receives for a given column count.
  static double itemWidthFor({
    required double availableWidth,
    required int columns,
    required double spacing,
  }) {
    if (columns <= 0) return availableWidth;
    final totalSpacing = spacing * (columns - 1);
    return math.max(0.0, (availableWidth - totalSpacing) / columns);
  }

  /// Resolves the width the grid should actually occupy, so that items are
  /// never stretched past [maxItemWidth] even when the column count is capped.
  static double _constrainedWidth({
    required double availableWidth,
    required int columns,
    required double spacing,
    required double? maxItemWidth,
  }) {
    if (maxItemWidth == null || maxItemWidth <= 0) return availableWidth;
    final natural = (maxItemWidth * columns) + (spacing * (columns - 1));
    return math.min(availableWidth, natural);
  }

  SliverGridDelegate _delegate(int columns) {
    if (sizing == SmartGridSizing.fixedExtent) {
      return SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: spacing,
        mainAxisSpacing: runSpacing,
        mainAxisExtent: mainAxisExtent,
      );
    }
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      crossAxisSpacing: spacing,
      mainAxisSpacing: runSpacing,
      childAspectRatio: childAspectRatio,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width;

        final columns = calculateColumnCount(
          availableWidth: availableWidth,
          minItemWidth: minItemWidth,
          spacing: spacing,
          maxColumns: maxColumns,
          maxItemWidth: maxItemWidth,
          balanceItemCount: balanceRows ? children.length : null,
        );

        final effectiveWidth = _constrainedWidth(
          availableWidth: availableWidth,
          columns: columns,
          spacing: spacing,
          maxItemWidth: maxItemWidth,
        );

        Widget grid;
        if (sizing == SmartGridSizing.intrinsic) {
          final itemWidth = itemWidthFor(
            availableWidth: effectiveWidth,
            columns: columns,
            spacing: spacing,
          );
          grid = Wrap(
            spacing: spacing,
            runSpacing: runSpacing,
            alignment: alignment,
            children: <Widget>[
              for (final child in children)
                SizedBox(width: itemWidth, child: child),
            ],
          );
          if (padding != null) {
            grid = Padding(padding: padding!, child: grid);
          }
        } else {
          grid = GridView.custom(
            gridDelegate: _delegate(columns),
            shrinkWrap: shrinkWrap,
            physics: physics,
            padding: padding,
            childrenDelegate: SliverChildListDelegate(children),
          );
        }

        if (effectiveWidth < availableWidth) {
          return Center(
            child: SizedBox(width: effectiveWidth, child: grid),
          );
        }
        return grid;
      },
    );
  }
}

class _SmartGridBuilder extends SmartGrid {
  const _SmartGridBuilder({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    super.minItemWidth = 260.0,
    super.maxItemWidth,
    super.spacing = 16.0,
    super.runSpacing = 16.0,
    super.maxColumns,
    super.childAspectRatio = 1.0,
    super.mainAxisExtent,
    super.sizing = SmartGridSizing.aspectRatio,
    super.shrinkWrap = false,
    super.physics,
    super.padding,
  })  : assert(
          sizing != SmartGridSizing.intrinsic,
          'SmartGrid.builder cannot use SmartGridSizing.intrinsic, because '
          'intrinsic sizing must measure every child and therefore cannot '
          'build lazily. Use the default SmartGrid constructor instead.',
        ),
        super(children: const <Widget>[]);

  final int itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width;

        final columns = SmartGrid.calculateColumnCount(
          availableWidth: availableWidth,
          minItemWidth: minItemWidth,
          spacing: spacing,
          maxColumns: maxColumns,
          maxItemWidth: maxItemWidth,
          balanceItemCount: balanceRows ? itemCount : null,
        );

        final effectiveWidth = SmartGrid._constrainedWidth(
          availableWidth: availableWidth,
          columns: columns,
          spacing: spacing,
          maxItemWidth: maxItemWidth,
        );

        final Widget grid = GridView.builder(
          gridDelegate: _delegate(columns),
          itemCount: itemCount,
          itemBuilder: itemBuilder,
          shrinkWrap: shrinkWrap,
          physics: physics,
          padding: padding,
        );

        if (effectiveWidth < availableWidth) {
          return Center(
            child: SizedBox(width: effectiveWidth, child: grid),
          );
        }
        return grid;
      },
    );
  }
}

/// A sliver version of [SmartGrid] for use inside a [CustomScrollView].
class SliverSmartGrid extends StatelessWidget {
  const SliverSmartGrid({
    super.key,
    required this.delegate,
    this.minItemWidth = 260.0,
    this.maxItemWidth,
    this.spacing = 16.0,
    this.runSpacing = 16.0,
    this.maxColumns,
    this.childAspectRatio = 1.0,
    this.mainAxisExtent,
  });

  /// Builds sliver items on demand.
  factory SliverSmartGrid.builder({
    Key? key,
    required int itemCount,
    required NullableIndexedWidgetBuilder itemBuilder,
    double minItemWidth = 260.0,
    double? maxItemWidth,
    double spacing = 16.0,
    double runSpacing = 16.0,
    int? maxColumns,
    double childAspectRatio = 1.0,
    double? mainAxisExtent,
  }) {
    return SliverSmartGrid(
      key: key,
      minItemWidth: minItemWidth,
      maxItemWidth: maxItemWidth,
      spacing: spacing,
      runSpacing: runSpacing,
      maxColumns: maxColumns,
      childAspectRatio: childAspectRatio,
      mainAxisExtent: mainAxisExtent,
      delegate: SliverChildBuilderDelegate(
        itemBuilder,
        childCount: itemCount,
      ),
    );
  }

  final SliverChildDelegate delegate;
  final double minItemWidth;
  final double? maxItemWidth;
  final double spacing;
  final double runSpacing;
  final int? maxColumns;
  final double childAspectRatio;

  /// Explicit item height. When set, it takes precedence over
  /// [childAspectRatio] — the usual fix for grid overflow.
  final double? mainAxisExtent;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = SmartGrid.calculateColumnCount(
          availableWidth: constraints.crossAxisExtent,
          minItemWidth: minItemWidth,
          spacing: spacing,
          maxColumns: maxColumns,
          maxItemWidth: maxItemWidth,
        );

        return SliverGrid(
          delegate: delegate,
          gridDelegate: mainAxisExtent != null
              ? SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: runSpacing,
                  mainAxisExtent: mainAxisExtent,
                )
              : SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: runSpacing,
                  childAspectRatio: childAspectRatio,
                ),
        );
      },
    );
  }
}
