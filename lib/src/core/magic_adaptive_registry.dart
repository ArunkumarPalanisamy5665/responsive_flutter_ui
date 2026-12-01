import 'metrics.dart';
import 'scale_engine.dart';

class _ViewEntry {
  const _ViewEntry(this.metrics, this.scaleEngine);
  final MagicMetrics metrics;
  final MagicScaleEngine scaleEngine;
}

/// A non-reactive snapshot of the most recently built metrics, per Flutter view.
///
/// ## When to use this
///
/// Only from code that has no [BuildContext] — a controller, a service, a
/// route guard deciding a layout, an analytics event recording the active
/// breakpoint.
///
/// ## When not to use this
///
/// Never inside `build()`. Reading a global creates no dependency on the
/// widget tree, so the widget will not rebuild when the viewport changes and
/// the value silently goes stale. Inside a widget, use the context helpers
/// (`context.w(16)`, `16.w(context)`, `context.breakpoint`) which are reactive.
///
/// In a multi-window desktop app, [currentMetrics] reports whichever view
/// built most recently, which is not necessarily the one you care about. Use
/// [metricsForView] with an explicit `viewId` there.
class MagicAdaptiveRegistry {
  MagicAdaptiveRegistry._();

  static final Object _defaultOwner = Object();
  static final Map<int, Map<Object, _ViewEntry>> _entriesPerView =
      <int, Map<Object, _ViewEntry>>{};
  static int _primaryViewId = 0;
  static bool _hasContextFreeReaders = false;

  /// Whether any context-free `mg.dart` sizing getter has been read.
  static bool get hasContextFreeReaders => _hasContextFreeReaders;

  /// Marks that a context-free `mg.dart` sizing getter was read during build.
  static void markContextFreeRead() {
    _hasContextFreeReaders = true;
  }

  static _ViewEntry? _latestFor(int viewId) {
    final owners = _entriesPerView[viewId];
    if (owners == null || owners.isEmpty) return null;
    return owners.values.last;
  }

  /// Metrics for the view that built most recently, or null before first build.
  static MagicMetrics? get currentMetrics {
    final primary = _latestFor(_primaryViewId)?.metrics;
    if (primary != null) return primary;
    for (final viewId in _entriesPerView.keys) {
      final entry = _latestFor(viewId);
      if (entry != null) return entry.metrics;
    }
    return null;
  }

  /// The scale engine for the view that built most recently.
  static MagicScaleEngine get scaleEngine =>
      _latestFor(_primaryViewId)?.scaleEngine ?? const MagicScaleEngine();

  /// Retrieves metrics for a specific window/view id, or `null` if that view
  /// is not currently registered.
  static MagicMetrics? metricsForView(int viewId) =>
      _latestFor(viewId)?.metrics;

  /// Retrieves the scale engine for a specific window/view id.
  static MagicScaleEngine engineForView(int viewId) =>
      _latestFor(viewId)?.scaleEngine ?? scaleEngine;

  /// The view ids currently registered.
  static Iterable<int> get registeredViewIds => _entriesPerView.keys;

  /// Registers active metrics from `MagicAdaptiveApp` for a given view.
  static void register({
    required MagicMetrics metrics,
    required MagicScaleEngine scaleEngine,
    int viewId = 0,
    Object? owner,
  }) {
    final key = owner ?? _defaultOwner;
    final owners = _entriesPerView.putIfAbsent(
      viewId,
      () => <Object, _ViewEntry>{},
    );
    owners.remove(key);
    owners[key] = _ViewEntry(metrics, scaleEngine);
    _primaryViewId = viewId;
  }

  /// Unregisters a disposed window/view entry for [owner] (or all entries for
  /// [viewId] when [owner] is omitted).
  static void unregister(int viewId, {Object? owner}) {
    if (owner == null) {
      _entriesPerView.remove(viewId);
    } else {
      final owners = _entriesPerView[viewId];
      owners?.remove(owner);
      if (owners == null || owners.isEmpty) {
        _entriesPerView.remove(viewId);
      }
    }
    if (_primaryViewId == viewId && !_entriesPerView.containsKey(viewId)) {
      _primaryViewId =
          _entriesPerView.isNotEmpty ? _entriesPerView.keys.first : 0;
    }
  }

  /// Clears active metrics. Call this between tests to avoid leaking state.
  static void reset() {
    _entriesPerView.clear();
    _primaryViewId = 0;
    _hasContextFreeReaders = false;
  }
}
