import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../components/magic_state_view.dart';
import '../extensions/context_extensions.dart';

/// A lazy responsive grid view that computes column counts from available
/// constraints and [minItemWidth] / [maxItemWidth], with built-in loading,
/// empty, and error state handling.
class MagicGridView extends StatelessWidget {
  /// Creates a lazy [MagicGridView].
  const MagicGridView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.minItemWidth = 180.0,
    this.maxItemWidth = 320.0,
    this.gap,
    this.childAspectRatio = 1.0,
    this.mainAxisExtent,
    this.controller,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.isLoading = false,
    this.errorText,
    this.onRetry,
    this.emptyTitle = 'No items',
    this.emptyMessage,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
  }) : assert(minItemWidth > 0 && maxItemWidth >= minItemWidth);

  /// Convenience alias matching `GridView.builder` / `MGGridView.builder`.
  const factory MagicGridView.builder({
    Key? key,
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
    double minItemWidth,
    double maxItemWidth,
    double? gap,
    double childAspectRatio,
    double? mainAxisExtent,
    ScrollController? controller,
    EdgeInsetsGeometry? padding,
    ScrollPhysics? physics,
    bool shrinkWrap,
    bool isLoading,
    String? errorText,
    VoidCallback? onRetry,
    String emptyTitle,
    String? emptyMessage,
    WidgetBuilder? loadingBuilder,
    WidgetBuilder? emptyBuilder,
    Widget Function(BuildContext context, String error)? errorBuilder,
  }) = MagicGridView;

  /// Number of items in the grid.
  final int itemCount;

  /// Lazy item builder.
  final IndexedWidgetBuilder itemBuilder;

  /// Minimum width per grid tile when computing column count.
  final double minItemWidth;

  /// Maximum width per grid tile when computing column count.
  final double maxItemWidth;

  /// Spacing between grid items on both axes; defaults to `tokens.itemGap`.
  final double? gap;

  /// Aspect ratio of each grid tile when [mainAxisExtent] is null.
  final double childAspectRatio;

  /// Optional fixed main-axis extent (height) for each grid tile.
  final double? mainAxisExtent;

  /// Optional scroll controller.
  final ScrollController? controller;

  /// Outer grid padding; defaults to responsive padding.
  final EdgeInsetsGeometry? padding;

  /// Optional scroll physics.
  final ScrollPhysics? physics;

  /// Whether the grid should shrink-wrap its contents.
  final bool shrinkWrap;

  /// Displays a loading indicator when true.
  final bool isLoading;

  /// Displays an error state when non-null.
  final String? errorText;

  /// Optional retry callback shown in the error state.
  final VoidCallback? onRetry;

  /// Title shown when [itemCount] is `0`.
  final String emptyTitle;

  /// Optional subtitle shown when [itemCount] is `0`.
  final String? emptyMessage;

  /// Custom loading state builder.
  final WidgetBuilder? loadingBuilder;

  /// Custom empty state builder.
  final WidgetBuilder? emptyBuilder;

  /// Custom error state builder.
  final Widget Function(BuildContext context, String error)? errorBuilder;

  int _columnsFor(double availableWidth, double spacing) {
    if (!availableWidth.isFinite || availableWidth <= 0) return 1;
    final raw = ((availableWidth + spacing) / (minItemWidth + spacing)).floor();
    final minCols =
        ((availableWidth + spacing) / (maxItemWidth + spacing)).ceil();
    return math.max(1, math.max(raw, minCols));
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator());
    }

    if (errorText != null) {
      return errorBuilder?.call(context, errorText!) ??
          Center(
            child: MagicStateView(
              kind: MagicStateKind.error,
              title: errorText!,
              message: '',
              onAction: onRetry,
              actionLabel: onRetry != null ? 'Retry' : null,
            ),
          );
    }

    if (itemCount == 0) {
      return emptyBuilder?.call(context) ??
          Center(
            child: MagicStateView(
              kind: MagicStateKind.empty,
              title: emptyTitle,
              message: emptyMessage ?? '',
            ),
          );
    }

    final effectiveGap = gap ??
        context.responsive<double>(compact: 12, medium: 16, expanded: 16);
    final effectivePadding = padding ??
        context.responsive<EdgeInsetsGeometry>(
          compact: const EdgeInsets.all(16),
          medium: const EdgeInsets.all(20),
          expanded: const EdgeInsets.all(24),
        );
    final resolvedPadding =
        effectivePadding.resolve(Directionality.of(context));

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final innerWidth =
            math.max(0.0, constraints.maxWidth - resolvedPadding.horizontal);
        final columns = _columnsFor(innerWidth, effectiveGap);

        return GridView.builder(
          controller: controller,
          padding: effectivePadding,
          physics: physics,
          shrinkWrap: shrinkWrap,
          itemCount: itemCount,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: effectiveGap,
            crossAxisSpacing: effectiveGap,
            childAspectRatio: childAspectRatio,
            mainAxisExtent: mainAxisExtent,
          ),
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}
