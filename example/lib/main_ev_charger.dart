import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'demo/ev_charger_demo.dart';

void main() {
  runApp(const EvChargerDemoApp());
}

/// Standalone launcher for the VoltGrid EV Charger Station demo.
class EvChargerDemoApp extends StatefulWidget {
  const EvChargerDemoApp({super.key});

  @override
  State<EvChargerDemoApp> createState() => _EvChargerDemoAppState();
}

class _EvChargerDemoAppState extends State<EvChargerDemoApp> {
  ThemeMode _mode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    final isDark = _mode == ThemeMode.dark;
    return MaterialApp(
      title: 'VoltGrid EV — Magic Adaptive UI',
      debugShowCheckedModeBanner: false,
      theme: evChargerTheme(brightness: Brightness.light),
      darkTheme: evChargerTheme(brightness: Brightness.dark),
      themeMode: _mode,
      builder: MagicAdaptive.builder(),
      home: EvChargerStationScreen(
        isDark: isDark,
        onToggleTheme: () => setState(() {
          _mode = isDark ? ThemeMode.light : ThemeMode.dark;
        }),
      ),
    );
  }
}
