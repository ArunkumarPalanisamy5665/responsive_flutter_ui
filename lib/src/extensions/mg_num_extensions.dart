import 'package:flutter/widgets.dart';

import '../core/magic_adaptive_registry.dart';
import 'num_extensions.dart';

/// Context-free shorthand responsive getters on [num] for `package:magic_adaptive_ui/mg.dart`.
///
/// Uses the latest viewport metrics recorded by [MagicAdaptiveRegistry].
///
/// ## Rules for correct reactive updates
/// - **Read inside `build()`:** never cache values like `12.w` or `24.pt` in
///   `initState()` or `static final` fields. Inside `ListView.builder`, read
///   getters inside the item widget's `build()` (or a `Builder`), not directly
///   in `itemBuilder` returning a `Container` or `SizedBox`.
/// - **Do not mark parent widgets `const`:** `const` widgets skip parent-driven
///   rebuilds when the viewport changes.
/// - **Use `24.pt`, not `Padding.top.24.p`:** padding and margin getters are
///   direct numeric extensions (`.p`, `.pt`, `.pb`, `.pl`, `.pr`, `.px`, `.py`,
///   `.ps`, `.pe`) and combine with `+` (for example `24.pt + 16.px`).
/// - **Multi-window limit:** context-free getters read the global
///   [MagicAdaptiveRegistry.currentMetrics] snapshot for the active view. In
///   multi-window desktop apps with independent window sizes, prefer
///   `context.w(12)` / `12.w(context)`.
///
/// ## Sizing semantics
/// - [w] and [h] always scale logical pixels (`1.w` is 1 scaled pixel, never
///   full width).
/// - [vw] / [vh] are viewport fractions (`0.5.vw` = 50% of viewport width).
/// - [wp] / [hp] are viewport percentages (`50.wp` = 50% of viewport width).
/// - [f] (and [sp]) scales font size; [r] scales corner radius; [dp] scales
///   density-independent spacing.
extension MGNumExtensions on num {
  double get _vw {
    MagicAdaptiveRegistry.markContextFreeRead();
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return MagicAdaptiveRegistry.currentMetrics?.width ??
        engine.designSize.width;
  }

  double get _vh {
    MagicAdaptiveRegistry.markContextFreeRead();
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return MagicAdaptiveRegistry.currentMetrics?.height ??
        engine.designSize.height;
  }

  /// Scaled horizontal logical pixels (`1.w` is 1 scaled pixel).
  double get w {
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return engine.scale(base: toDouble(), factor: engine.widthFactor(_vw));
  }

  /// Scaled vertical logical pixels (`1.h` is 1 scaled pixel).
  double get h {
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return engine.scale(base: toDouble(), factor: engine.heightFactor(_vh));
  }

  /// Scaled density-independent dimension (width-biased).
  double get dp {
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return engine.scale(base: toDouble(), factor: engine.widthFactor(_vw));
  }

  /// Scaled corner radius.
  double get r => dp;

  /// Responsive icon size (`24.i`).
  double get i => dp;

  /// Scaled font size (accessibility `TextScaler` is applied by Flutter).
  double get f {
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return engine.scaleFont(baseSize: toDouble(), viewportWidth: _vw);
  }

  /// Alias for [f].
  double get sp => f;

  /// Fraction (`0.0`–`1.0`) of the viewport width.
  double get vw => _vw * toDouble();

  /// Fraction (`0.0`–`1.0`) of the viewport height.
  double get vh => _vh * toDouble();

  /// Percentage (`0`–`100`) of the viewport width.
  double get wp => _vw * (toDouble() / 100.0);

  /// Percentage (`0`–`100`) of the viewport height.
  double get hp => _vh * (toDouble() / 100.0);

  /// Uniform scaled padding/margin on all sides (`24.p`).
  EdgeInsets get p => EdgeInsets.all(dp);

  /// Scaled top padding/margin (`24.pt`).
  EdgeInsets get pt => EdgeInsets.only(top: h);

  /// Scaled bottom padding/margin (`24.pb`).
  EdgeInsets get pb => EdgeInsets.only(bottom: h);

  /// Scaled left padding/margin (`16.pl`).
  EdgeInsets get pl => EdgeInsets.only(left: w);

  /// Scaled right padding/margin (`16.pr`).
  EdgeInsets get pr => EdgeInsets.only(right: w);

  /// Scaled horizontal padding/margin (`16.px`).
  EdgeInsets get px => EdgeInsets.symmetric(horizontal: w);

  /// Scaled vertical padding/margin (`16.py`).
  EdgeInsets get py => EdgeInsets.symmetric(vertical: h);

  /// Scaled directional start padding/margin (`16.ps`).
  EdgeInsetsGeometry get ps => EdgeInsetsDirectional.only(start: w);

  /// Scaled directional end padding/margin (`16.pe`).
  EdgeInsetsGeometry get pe => EdgeInsetsDirectional.only(end: w);

  /// Uniform scaled padding on all sides.
  EdgeInsets get padAll => p;

  /// Horizontal-only scaled padding.
  EdgeInsets get padH => px;

  /// Vertical-only scaled padding.
  EdgeInsets get padV => py;

  /// Alias for [padH] matching `MagicNumExtensions.padHorizontal`.
  EdgeInsets get padHorizontal => px;

  /// Alias for [padV] matching `MagicNumExtensions.padVertical`.
  EdgeInsets get padVertical => py;

  /// A scaled square spacer widget (`12.g`, alias for `12.gap`).
  Widget get g => MagicGap(toDouble());

  /// A scaled square spacer widget (`16.gap`).
  Widget get gap => g;

  /// A scaled horizontal spacer widget (`12.hGap`).
  Widget get hGap => MagicGap.horizontal(toDouble());

  /// A scaled vertical spacer widget (`24.vGap`).
  Widget get vGap => MagicGap.vertical(toDouble());
}

/// Allows combining directional and non-directional `EdgeInsetsGeometry`
/// values with `+` (for example `24.pt + 16.ps`).
extension MGEdgeInsetsGeometryAdd on EdgeInsetsGeometry {
  /// Combines two [EdgeInsetsGeometry] values.
  EdgeInsetsGeometry operator +(EdgeInsetsGeometry other) => add(other);
}
