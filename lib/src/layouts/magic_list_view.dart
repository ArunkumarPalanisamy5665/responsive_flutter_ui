import 'package:flutter/material.dart';
import '../components/magic_state_view.dart';
import '../extensions/context_extensions.dart';

/// A lazy responsive list view with built-in padding, scroll controller, and
/// loading, empty, and error state handling.
class MagicListView extends StatelessWidget {
  /// Creates a lazy [MagicListView].
  const MagicListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.padding,
    this.gap,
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
  });

  /// Convenience alias matching `ListView.builder` / `MGListView.builder`.
  const factory MagicListView.builder({
    Key? key,
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
    ScrollController? controller,
    EdgeInsetsGeometry? padding,
    double? gap,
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
  }) = MagicListView;

  /// Number of items in the list.
  final int itemCount;

  /// Lazy item builder.
  final IndexedWidgetBuilder itemBuilder;

  /// Optional scroll controller.
  final ScrollController? controller;

  /// Outer list padding; defaults to responsive horizontal/vertical padding.
  final EdgeInsetsGeometry? padding;

  /// Vertical gap between items; defaults to `tokens.itemGap`.
  final double? gap;

  /// Optional scroll physics.
  final ScrollPhysics? physics;

  /// Whether the list should shrink-wrap its contents.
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
        context.responsive<double>(compact: 12, medium: 14, expanded: 16);
    final effectivePadding = padding ??
        context.responsive<EdgeInsetsGeometry>(
          compact: const EdgeInsets.all(16),
          medium: const EdgeInsets.all(20),
          expanded: const EdgeInsets.all(24),
        );

    return ListView.separated(
      controller: controller,
      padding: effectivePadding,
      physics: physics,
      shrinkWrap: shrinkWrap,
      itemCount: itemCount,
      separatorBuilder: (_, __) => SizedBox(height: effectiveGap),
      itemBuilder: itemBuilder,
    );
  }
}
