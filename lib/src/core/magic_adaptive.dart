import 'package:flutter/widgets.dart';
import 'config.dart';
import 'magic_adaptive_app.dart';

/// Top-level helper class for streamlined setup of Magic Adaptive UI.
class MagicAdaptive {
  MagicAdaptive._();

  /// Returns a [TransitionBuilder] for direct integration into [MaterialApp.builder]
  /// or [CupertinoApp.builder] in a single line of code.
  ///
  /// ```dart
  /// MaterialApp(
  ///   builder: MagicAdaptive.builder(),
  ///   home: const HomeScreen(),
  /// )
  /// ```
  static TransitionBuilder builder({
    MagicAdaptiveConfig config = const MagicAdaptiveConfig(),
  }) {
    return (BuildContext context, Widget? child) {
      return MagicAdaptiveApp(
        config: config,
        child: child ?? const SizedBox.shrink(),
      );
    };
  }
}
