import 'package:flutter/material.dart';

import 'meter_desktop.dart';
import 'meter_mobile.dart';
import 'meter_tablet.dart';

/// Adaptive root screen for the Meter Home Energy Hub demo.
///
/// Uses [LayoutBuilder] to switch structurally between three independently
/// designed layouts:
/// - `< 600` dp -> [MeterMobileScreen] (bottom navigation + card stack)
/// - `600..1023` dp -> [MeterTabletScreen] (navigation rail + visual split)
/// - `>= 1024` dp -> [MeterDesktopScreen] (collapsible dark sidebar + dashboard)
///
/// Stable `ValueKey` identities prevent unnecessary widget recreation when
/// resizing within a breakpoint class.
class MeterHomeScreen extends StatelessWidget {
  const MeterHomeScreen({
    super.key,
    this.isDark = false,
    this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < 600) {
          return MeterMobileScreen(
            key: const ValueKey<String>('meter-mobile'),
            isDark: isDark,
            onToggleTheme: onToggleTheme,
          );
        }
        if (width < 1024) {
          return MeterTabletScreen(
            key: const ValueKey<String>('meter-tablet'),
            isDark: isDark,
            onToggleTheme: onToggleTheme,
          );
        }
        return MeterDesktopScreen(
          key: const ValueKey<String>('meter-desktop'),
          isDark: isDark,
          onToggleTheme: onToggleTheme,
        );
      },
    );
  }
}
