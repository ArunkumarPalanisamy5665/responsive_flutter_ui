import 'package:flutter/widgets.dart';
import 'config.dart';
import 'metrics.dart';
import 'scale_engine.dart';

/// An immutable snapshot of everything the responsive helpers need.
///
/// Obtained via [MagicAdaptiveScope.resolve], which always succeeds: if no
/// [MagicAdaptiveScope] is present it derives a snapshot from the ambient
/// [MediaQuery] using default settings, so helpers degrade gracefully instead
/// of throwing.
@immutable
class MagicResolution {
  const MagicResolution({
    required this.metrics,
    required this.config,
    required this.scaleEngine,
    required this.isScoped,
  });

  final MagicMetrics metrics;
  final MagicAdaptiveConfig config;
  final MagicScaleEngine scaleEngine;

  /// Whether a real [MagicAdaptiveScope] provided these values.
  final bool isScoped;
}

/// The facet of responsive state a widget depends on.
///
/// Dragging a desktop window edge changes the viewport size on every frame,
/// but the *breakpoint class* changes only a handful of times across the whole
/// drag. A widget that merely asks "is this desktop?" has no reason to rebuild
/// 60 times a second, so [MagicAdaptiveScope] is an [InheritedModel] and
/// dependents register only the aspects they actually read.
enum MagicAspect {
  /// Exact viewport size. Changes on every frame of a resize.
  metrics,

  /// The [BreakpointClass] only. Changes a few times per resize, if at all.
  breakpoint,

  /// Portrait versus landscape.
  orientation,

  /// The effective [TextScaler].
  textScaler,

  /// Keyboard visibility and view insets.
  viewInsets,

  /// The engine configuration and scale engine.
  configuration,
}

/// Inherited scope providing access to [MagicMetrics], [MagicAdaptiveConfig],
/// and [MagicScaleEngine].
///
/// Reads are aspect-scoped; see [MagicAspect].
class MagicAdaptiveScope extends InheritedModel<MagicAspect> {
  const MagicAdaptiveScope({
    super.key,
    required this.metrics,
    required this.config,
    required this.scaleEngine,
    required super.child,
  });

  final MagicMetrics metrics;
  final MagicAdaptiveConfig config;
  final MagicScaleEngine scaleEngine;

  /// Retrieves the nearest [MagicAdaptiveScope] in the widget tree.
  ///
  /// Throws in debug builds when the app is not wrapped. Prefer [resolve] in
  /// library code so that helpers keep working in unwrapped widget trees.
  static MagicAdaptiveScope of(BuildContext context, {MagicAspect? aspect}) {
    final scope = maybeOf(context, aspect: aspect);
    assert(
      scope != null,
      'No MagicAdaptiveScope found in context. Add `builder: '
      'MagicAdaptive.builder()` to your MaterialApp, or wrap your app with '
      'MagicAdaptiveApp.',
    );
    return scope!;
  }

  /// Retrieves the nearest [MagicAdaptiveScope], or null if not present.
  ///
  /// Pass [aspect] to depend on one facet of the state only, so the caller is
  /// not rebuilt for changes it does not care about. Omitting it depends on
  /// everything, which is the conservative default.
  static MagicAdaptiveScope? maybeOf(
    BuildContext context, {
    MagicAspect? aspect,
  }) {
    return InheritedModel.inheritFrom<MagicAdaptiveScope>(
      context,
      aspect: aspect,
    );
  }

  /// Resolves responsive state for [context], falling back to [MediaQuery]
  /// when the app is not wrapped with the engine.
  ///
  /// This always registers a dependency on whichever inherited widget it read,
  /// so callers rebuild when the viewport changes.
  static MagicResolution resolve(BuildContext context, {MagicAspect? aspect}) {
    final scope = maybeOf(context, aspect: aspect);
    if (scope != null) {
      return MagicResolution(
        metrics: scope.metrics,
        config: scope.config,
        scaleEngine: scope.scaleEngine,
        isScoped: true,
      );
    }

    const config = MagicAdaptiveConfig();
    final mediaQuery = MediaQuery.maybeOf(context);

    assert(() {
      if (mediaQuery == null) {
        debugPrint(
          'magic_adaptive_ui: responsive helpers were used in a context with '
          'neither a MagicAdaptiveScope nor a MediaQuery. Values fall back to '
          'the design size (${config.designSize.width.toInt()}x'
          '${config.designSize.height.toInt()}).',
        );
      }
      return true;
    }());

    final metrics = mediaQuery != null
        ? MagicMetrics.fromMediaQuery(mediaQuery, config.breakpoints)
        : MagicMetrics(
            size: config.designSize,
            orientation: config.designSize.width > config.designSize.height
                ? Orientation.landscape
                : Orientation.portrait,
            breakpoint: config.breakpoints.resolve(config.designSize.width),
            padding: EdgeInsets.zero,
            viewInsets: EdgeInsets.zero,
            textScaler: TextScaler.noScaling,
            devicePixelRatio: 1.0,
            platformBrightness: Brightness.light,
          );

    return MagicResolution(
      metrics: metrics,
      config: config,
      scaleEngine: config.createScaleEngine(),
      isScoped: false,
    );
  }

  @override
  bool updateShouldNotify(MagicAdaptiveScope oldWidget) {
    return oldWidget.metrics != metrics ||
        oldWidget.config != config ||
        oldWidget.scaleEngine != scaleEngine;
  }

  @override
  bool updateShouldNotifyDependent(
    MagicAdaptiveScope oldWidget,
    Set<MagicAspect> dependencies,
  ) {
    for (final aspect in dependencies) {
      switch (aspect) {
        case MagicAspect.metrics:
          if (oldWidget.metrics != metrics) return true;
        case MagicAspect.breakpoint:
          if (oldWidget.metrics.breakpoint != metrics.breakpoint) return true;
        case MagicAspect.orientation:
          if (oldWidget.metrics.orientation != metrics.orientation) return true;
        case MagicAspect.textScaler:
          if (oldWidget.metrics.textScaler != metrics.textScaler) return true;
        case MagicAspect.viewInsets:
          if (oldWidget.metrics.viewInsets != metrics.viewInsets ||
              oldWidget.metrics.padding != metrics.padding) {
            return true;
          }
        case MagicAspect.configuration:
          if (oldWidget.config != config ||
              oldWidget.scaleEngine != scaleEngine) {
            return true;
          }
      }
    }
    return false;
  }
}
