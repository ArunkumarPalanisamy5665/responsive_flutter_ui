import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';
import '../debug/debug_overlay.dart';
import '../typography/fluid_text_theme.dart';
import 'config.dart';
import 'inherited_magic.dart';
import 'magic_adaptive_registry.dart';
import 'metrics.dart';
import 'scale_engine.dart';

/// Top-level widget initializing the Magic Adaptive UI system.
///
/// ## Where to put it
///
/// The recommended setup is `MagicAdaptive.builder()` in your app's `builder`:
///
/// ```dart
/// MaterialApp(
///   theme: MagicThemeFactory.createTheme(
///     preset: MagicPreset.modern,
///     brightness: Brightness.light,
///   ),
///   builder: MagicAdaptive.builder(),
///   home: const HomeScreen(),
/// )
/// ```
///
/// That places the engine *below* `MaterialApp`, where both a `MediaQuery` and
/// a `Theme` are in scope. Both are required for the engine to do its job:
/// `MediaQuery` is what makes metrics update on resize, and `Theme` is what
/// fluid typography adjusts.
///
/// You may also wrap your app directly:
///
/// ```dart
/// MagicAdaptiveApp(child: MaterialApp(home: HomeScreen()))
/// ```
///
/// This still provides metrics, breakpoints and sizing, but because it sits
/// *above* `MaterialApp` there is no ambient `Theme` to adapt, so
/// [MagicTypographyPolicy.fluid] has nothing to act on and is skipped. In
/// debug builds the engine logs a one-time warning when this happens.
class MagicAdaptiveApp extends StatefulWidget {
  const MagicAdaptiveApp({
    super.key,
    required this.child,
    this.config = const MagicAdaptiveConfig(),
  });

  final Widget child;
  final MagicAdaptiveConfig config;

  @override
  State<MagicAdaptiveApp> createState() => _MagicAdaptiveAppState();
}

class _MagicAdaptiveAppState extends State<MagicAdaptiveApp>
    with WidgetsBindingObserver {
  late MagicScaleEngine _scaleEngine;
  int? _registeredViewId;
  static bool _warnedAboutMissingTheme = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scaleEngine = widget.config.createScaleEngine();
  }

  @override
  void didUpdateWidget(MagicAdaptiveApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config != widget.config) {
      _scaleEngine = widget.config.createScaleEngine();
    }
  }

  @override
  void dispose() {
    if (_registeredViewId != null) {
      MagicAdaptiveRegistry.unregister(_registeredViewId!, owner: this);
      _registeredViewId = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Window or viewport was resized, or the device was rotated.
  @override
  void didChangeMetrics() {
    _invalidate();
    if (mounted && MagicAdaptiveRegistry.hasContextFreeReaders) {
      _markContextFreeDescendants(context as Element);
    }
  }

  void _markContextFreeDescendants(Element root) {
    void visit(Element element) {
      if (element is ComponentElement) {
        element.markNeedsBuild();
      }
      element.visitChildren(visit);
    }

    root.visitChildren(visit);
  }

  /// The user changed their system font size.
  ///
  /// Without this, apps that wrap `MaterialApp` from the outside would keep
  /// stale text metrics until something else happened to rebuild them.
  @override
  void didChangeTextScaleFactor() => _invalidate();

  /// The user switched between light and dark mode at the OS level.
  @override
  void didChangePlatformBrightness() => _invalidate();

  /// Bold text, reduced motion and other accessibility features changed.
  @override
  void didChangeAccessibilityFeatures() => _invalidate();

  void _invalidate() {
    if (!mounted) return;
    setState(() {
      // Metrics are derived in build(); this just schedules the rebuild.
    });
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;

    // Resolve MediaQuery from context when available (the recommended
    // `builder:` placement), falling back to the active View for apps that
    // wrap MaterialApp from the outside.
    final existingMq = MediaQuery.maybeOf(context);
    final mediaQuery = existingMq ??
        MediaQueryData.fromView(
          View.maybeOf(context) ??
              WidgetsBinding.instance.platformDispatcher.views.first,
        );

    // Resolve the effective text scaler once, so metrics, the debug HUD and
    // every descendant agree on the same value.
    final effectiveTextScaler = config.resolveTextScaler(mediaQuery.textScaler);
    final effectiveMq = effectiveTextScaler == mediaQuery.textScaler
        ? mediaQuery
        : mediaQuery.copyWith(textScaler: effectiveTextScaler);

    final metrics =
        MagicMetrics.fromMediaQuery(effectiveMq, config.breakpoints);

    final viewId = View.maybeOf(context)?.viewId ?? 0;
    if (_registeredViewId != null && _registeredViewId != viewId) {
      MagicAdaptiveRegistry.unregister(_registeredViewId!, owner: this);
    }
    _registeredViewId = viewId;
    MagicAdaptiveRegistry.register(
      metrics: metrics,
      scaleEngine: _scaleEngine,
      viewId: viewId,
      owner: this,
    );

    Widget content = widget.child;

    final showDebug = config.debugMode == MagicDebugMode.enabled ||
        (config.debugMode == MagicDebugMode.auto && kDebugMode);
    if (showDebug) {
      content = MagicDebugOverlay(enabled: true, child: content);
    }

    content = _applyFluidTypography(context, config, metrics, content);

    // Re-provide MediaQuery only when the scaler was actually clamped, so we
    // do not insert a redundant widget in the common case.
    if (!identical(effectiveMq, mediaQuery)) {
      content = MediaQuery(data: effectiveMq, child: content);
    }

    return MagicAdaptiveScope(
      metrics: metrics,
      config: config,
      scaleEngine: _scaleEngine,
      child: content,
    );
  }

  /// Rebuilds the ambient [TextTheme] for the active viewport.
  ///
  /// Only applies when an ancestor `Theme` exists — overriding a non-existent
  /// theme would replace the app's real theme with Flutter's fallback.
  Widget _applyFluidTypography(
    BuildContext context,
    MagicAdaptiveConfig config,
    MagicMetrics metrics,
    Widget child,
  ) {
    if (config.typographyPolicy != MagicTypographyPolicy.fluid) return child;
    if (config.fluidTypographyRange <= 0.0) return child;

    final hasAncestorTheme =
        context.findAncestorWidgetOfExactType<Theme>() != null;
    if (!hasAncestorTheme) {
      assert(() {
        if (!_warnedAboutMissingTheme) {
          _warnedAboutMissingTheme = true;
          debugPrint(
            'magic_adaptive_ui: MagicTypographyPolicy.fluid was requested but '
            'no ancestor Theme was found, so fluid typography is inactive.\n'
            'MagicAdaptiveApp appears to be above MaterialApp/CupertinoApp. '
            'Use `builder: MagicAdaptive.builder()` on your app widget '
            'instead, which places the engine below the Theme.',
          );
        }
        return true;
      }());
      return child;
    }

    final baseTheme = Theme.of(context);
    final fluid = FluidTextTheme.resolve(
      base: baseTheme.textTheme,
      viewportWidth: metrics.width,
      minWidth: config.fluidTypographyMinWidth,
      maxWidth: config.fluidTypographyMaxWidth,
      range: config.fluidTypographyRange,
    );

    if (fluid == baseTheme.textTheme) return child;

    return Theme(
      data: baseTheme.copyWith(textTheme: fluid),
      child: child,
    );
  }
}
