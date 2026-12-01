import 'package:flutter/widgets.dart';

import '../core/magic_adaptive_registry.dart';
import 'num_extensions.dart';

/// Context-free shorthand responsive getters on [num] for `package:magic_adaptive_ui/mg.dart`.
///
/// Uses the latest viewport metrics recorded by [MagicAdaptiveRegistry].
///
/// > **Reactivity note:** Because these getters do not take a [BuildContext],
/// > widgets that read them do not automatically register an inherited
/// > dependency. Prefer `16.w(context)` / `context.w(16)` (or [MagicGap])
/// > inside `build()` when your layout must react live to window resizes,
/// > rotation, or foldable posture changes.
///
/// - Values in `(0, 1]` on [w] and [h] act as viewport fractions
///   (`0.30.w` = 30% of viewport width, `0.20.h` = 20% of viewport height).
///   Note that `MagicNumExtensions.w(context)` always scales pixels; use [vw] /
///   [vh] or [wp] / [hp] if you want unambiguous fraction/percentage intent.
/// - Values `> 1` on [w] and [h] scale from the design size
///   (`120.w`, `48.h`).
/// - Use [wp] and [hp] for explicit percentages (`30.wp`, `20.hp`).
/// - Use [sp] for scaled typography (`16.sp`), [r] for corner radius (`12.r`),
///   and [dp] for density-independent spacing (`16.dp`).
extension MGNumExtensions on num {
  double get _vw {
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return MagicAdaptiveRegistry.currentMetrics?.width ??
        engine.designSize.width;
  }

  double get _vh {
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return MagicAdaptiveRegistry.currentMetrics?.height ??
        engine.designSize.height;
  }

  /// Responsive width: fraction of viewport width for `(0, 1]`, otherwise
  /// scaled horizontal pixels.
  double get w {
    final v = toDouble();
    if (v > 0 && v <= 1.0) return _vw * v;
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return engine.scale(base: v, factor: engine.widthFactor(_vw));
  }

  /// Responsive height: fraction of viewport height for `(0, 1]`, otherwise
  /// scaled vertical pixels.
  double get h {
    final v = toDouble();
    if (v > 0 && v <= 1.0) return _vh * v;
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return engine.scale(base: v, factor: engine.heightFactor(_vh));
  }

  /// Scaled density-independent dimension (width-biased).
  double get dp {
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return engine.scale(base: toDouble(), factor: engine.widthFactor(_vw));
  }

  /// Scaled corner radius.
  double get r => dp;

  /// Geometrically scaled font size (accessibility `TextScaler` is applied by Flutter).
  double get sp {
    final engine = MagicAdaptiveRegistry.scaleEngine;
    return engine.scaleFont(baseSize: toDouble(), viewportWidth: _vw);
  }

  /// Fraction (`0.0`–`1.0`) of the viewport width.
  double get vw => _vw * toDouble();

  /// Fraction (`0.0`–`1.0`) of the viewport height.
  double get vh => _vh * toDouble();

  /// Percentage (`0`–`100`) of the viewport width.
  double get wp => _vw * (toDouble() / 100.0);

  /// Percentage (`0`–`100`) of the viewport height.
  double get hp => _vh * (toDouble() / 100.0);

  /// Uniform scaled padding on all sides.
  EdgeInsets get padAll => EdgeInsets.all(dp);

  /// Horizontal-only scaled padding.
  EdgeInsets get padH => EdgeInsets.symmetric(horizontal: dp);

  /// Vertical-only scaled padding.
  EdgeInsets get padV => EdgeInsets.symmetric(vertical: dp);

  /// Alias for [padH] matching `MagicNumExtensions.padHorizontal`.
  EdgeInsets get padHorizontal => padH;

  /// Alias for [padV] matching `MagicNumExtensions.padVertical`.
  EdgeInsets get padVertical => padV;

  /// A scaled square spacer widget (`16.gap`).
  Widget get gap => MagicGap(toDouble());

  /// A scaled horizontal spacer widget (`12.hGap`).
  Widget get hGap => MagicGap.horizontal(toDouble());

  /// A scaled vertical spacer widget (`24.vGap`).
  Widget get vGap => MagicGap.vertical(toDouble());
}
