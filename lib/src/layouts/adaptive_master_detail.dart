import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/breakpoints.dart';
import '../core/inherited_magic.dart';

/// How a master-detail pair is laid out at the current width.
enum MasterDetailMode {
  /// One pane at a time; choosing an item pushes the detail.
  stacked,

  /// Both panes side by side.
  split,
}

/// Controls which item is selected, so a host can drive it from a route.
///
/// Selection lives here rather than in the widget's state because deep
/// linking means the selection arrives from outside: a route handler sets
/// [selected] and the view follows, in either layout.
class MasterDetailController<T> extends ChangeNotifier {
  MasterDetailController({T? initial}) : _selected = initial;

  T? _selected;
  T? get selected => _selected;

  bool get hasSelection => _selected != null;

  set selected(T? value) {
    if (_selected == value) return;
    _selected = value;
    notifyListeners();
  }

  void clear() => selected = null;
}

/// A list beside a detail on wide screens, and one at a time on narrow ones.
///
/// The hard part of this pattern is not the layout, it is that the two modes
/// want different navigation. Pushing a route for the detail is right on a
/// phone and wrong on a desktop, where the detail is already on screen; a
/// widget that pushes in both ends up with a route stack that disagrees with
/// what the user sees. So this pushes only in [MasterDetailMode.stacked],
/// and the selection -- not the route -- is the source of truth in both.
///
/// ```dart
/// AdaptiveMasterDetail<Conversation>(
///   controller: controller,
///   master: (context, select) => ConversationList(onTap: select),
///   detail: (context, conversation) => ChatView(conversation),
///   placeholder: (context) => const Text('Pick a conversation'),
/// )
/// ```
class AdaptiveMasterDetail<T> extends StatefulWidget {
  const AdaptiveMasterDetail({
    super.key,
    required this.master,
    required this.detail,
    this.controller,
    this.placeholder,
    this.detailTitle,
    this.splitBreakpoint,
    this.masterWidth,
    this.masterFlex = 2,
    this.detailFlex = 3,
    this.divider = true,
    this.onSelectionChanged,
  });

  /// Builds the list. Call the callback to select an item.
  final Widget Function(BuildContext context, ValueChanged<T> select) master;

  /// Builds the detail for the selected item.
  final Widget Function(BuildContext context, T item) detail;

  /// Supply one to drive selection from outside, e.g. from a route.
  final MasterDetailController<T>? controller;

  /// Shown in the detail pane when nothing is selected, in split mode only.
  final WidgetBuilder? placeholder;

  /// Title for the pushed page's app bar, in stacked mode only.
  final String Function(T item)? detailTitle;

  /// Width at or above which both panes show. Defaults to the medium
  /// breakpoint, so a tablet in portrait splits and a phone does not.
  final double? splitBreakpoint;

  /// A fixed master width in split mode. When null the panes share space
  /// using [masterFlex] and [detailFlex].
  final double? masterWidth;

  final int masterFlex;
  final int detailFlex;
  final bool divider;

  final ValueChanged<T?>? onSelectionChanged;

  @override
  State<AdaptiveMasterDetail<T>> createState() =>
      _AdaptiveMasterDetailState<T>();
}

class _AdaptiveMasterDetailState<T> extends State<AdaptiveMasterDetail<T>> {
  MasterDetailController<T>? _internal;
  MasterDetailController<T> get _controller =>
      widget.controller ?? (_internal ??= MasterDetailController<T>());

  /// True while a detail route this widget pushed is on the stack.
  bool _detailRouteOpen = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onSelection);
  }

  @override
  void didUpdateWidget(covariant AdaptiveMasterDetail<T> old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_onSelection);
      _internal?.removeListener(_onSelection);
      _controller.addListener(_onSelection);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onSelection);
    _internal?.removeListener(_onSelection);
    _internal?.dispose();
    super.dispose();
  }

  void _onSelection() {
    if (mounted) setState(() {});
    widget.onSelectionChanged?.call(_controller.selected);
  }

  /// The width at which both panes fit.
  ///
  /// Taken from the host's own breakpoint configuration when there is one,
  /// so a project that has moved its thresholds does not get a master-detail
  /// view that disagrees with the rest of its layout.
  double _breakpoint(BuildContext context) {
    if (widget.splitBreakpoint != null) return widget.splitBreakpoint!;
    final config = MagicAdaptiveScope.maybeOf(context)?.config;
    return (config?.breakpoints ?? const BreakpointConfig()).compactMax + 1;
  }

  void _select(BuildContext context, T item, MasterDetailMode mode) {
    _controller.selected = item;
    if (mode == MasterDetailMode.stacked) _pushDetail(context, item);
  }

  Future<void> _pushDetail(BuildContext context, T item) async {
    final navigator = Navigator.maybeOf(context);
    if (navigator == null) {
      // No Navigator above us: the host is placing this somewhere that
      // cannot push. Selection still changed, so a split layout and any
      // listener still work; only the push is skipped.
      return;
    }
    _detailRouteOpen = true;
    await navigator.push<void>(MaterialPageRoute<void>(
      builder: (routeContext) => _DetailPage<T>(
        item: item,
        title: widget.detailTitle?.call(item),
        builder: widget.detail,
      ),
    ));
    _detailRouteOpen = false;
    // Back was pressed. Clearing the selection keeps the list's highlight
    // honest, and means a later rotation into split mode shows the
    // placeholder rather than silently reopening what the user dismissed.
    if (mounted && _controller.selected == item) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Constraint-driven, not screen-driven: this works inside a pane of
        // a larger layout, where the window width says nothing useful.
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final mode = width >= _breakpoint(context)
            ? MasterDetailMode.split
            : MasterDetailMode.stacked;

        if (mode == MasterDetailMode.stacked) {
          // Growing narrow while a detail route is open leaves the route
          // where it is; popping it from under the user would be worse than
          // a moment of overlap, and back still works.
          return widget.master(
            context,
            (item) => _select(context, item, mode),
          );
        }

        // Entering split mode with a pushed detail would show it twice.
        if (_detailRouteOpen) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_detailRouteOpen) return;
            Navigator.maybeOf(context)?.maybePop();
          });
        }

        final selected = _controller.selected;
        final detailPane = selected == null
            ? (widget.placeholder?.call(context) ?? const SizedBox.shrink())
            : widget.detail(context, selected);

        final master = widget.master(
          context,
          (item) => _select(context, item, mode),
        );

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (widget.masterWidth != null)
              SizedBox(width: widget.masterWidth, child: master)
            else
              Expanded(flex: widget.masterFlex, child: master),
            if (widget.divider) const VerticalDivider(width: 1, thickness: 1),
            Expanded(
              flex: widget.detailFlex,
              // Keyed on the selection so the detail rebuilds its state when
              // a different item is chosen, instead of reusing the previous
              // one's scroll position and controllers.
              child: KeyedSubtree(
                key: ValueKey<Object?>(selected),
                child: Focus(
                  // Arrow-key and tab navigation should reach the detail.
                  child: detailPane,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DetailPage<T> extends StatelessWidget {
  const _DetailPage({
    required this.item,
    required this.builder,
    this.title,
  });

  final T item;
  final String? title;
  final Widget Function(BuildContext context, T item) builder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: title == null ? null : Text(title!)),
      body: Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (_) {
                Navigator.maybeOf(context)?.maybePop();
                return null;
              },
            ),
          },
          child: Builder(builder: (context) => builder(context, item)),
        ),
      ),
    );
  }
}
