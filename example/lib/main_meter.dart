import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'demo/meter_home_screen.dart';
import 'demo/meter_theme.dart';

void main() => runApp(const MeterDemoApp());

/// Standalone launcher for the Meter Home Energy Hub demo.
class MeterDemoApp extends StatefulWidget {
  const MeterDemoApp({super.key});

  @override
  State<MeterDemoApp> createState() => _MeterDemoAppState();
}

class _MeterDemoAppState extends State<MeterDemoApp> {
  ThemeMode _mode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    final isDark = _mode == ThemeMode.dark;
    return MaterialApp(
      title: 'Meter — Home Energy Hub',
      debugShowCheckedModeBanner: false,
      theme: meterTheme(brightness: Brightness.light),
      darkTheme: meterTheme(brightness: Brightness.dark),
      themeMode: _mode,
      builder: MagicAdaptive.builder(),
      home: MeterHomeScreen(
        isDark: isDark,
        onToggleTheme: () => setState(() {
          _mode = isDark ? ThemeMode.light : ThemeMode.dark;
        }),
      ),
    );
  }
}
