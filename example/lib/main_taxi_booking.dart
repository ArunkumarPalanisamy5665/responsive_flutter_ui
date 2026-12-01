import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'demo/taxi_booking_demo.dart';

void main() {
  runApp(const TaxiBookingDemoApp());
}

/// Standalone launcher for the Taxi Booking UI demo.
class TaxiBookingDemoApp extends StatefulWidget {
  const TaxiBookingDemoApp({super.key});

  @override
  State<TaxiBookingDemoApp> createState() => _TaxiBookingDemoAppState();
}

class _TaxiBookingDemoAppState extends State<TaxiBookingDemoApp> {
  ThemeMode _mode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    final isDark = _mode == ThemeMode.dark;
    return MaterialApp(
      title: 'Taxi Booking — Magic Adaptive UI',
      debugShowCheckedModeBanner: false,
      theme: taxiBookingTheme(brightness: Brightness.light),
      darkTheme: taxiBookingTheme(brightness: Brightness.dark),
      themeMode: _mode,
      builder: MagicAdaptive.builder(),
      home: TaxiBookingScreen(
        isDark: isDark,
        onToggleTheme: () => setState(() {
          _mode = isDark ? ThemeMode.light : ThemeMode.dark;
        }),
      ),
    );
  }
}
