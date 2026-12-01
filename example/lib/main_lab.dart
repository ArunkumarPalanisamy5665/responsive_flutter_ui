// The AI lab: a development harness for the dynamic-UI and model layers.
//
// Run it with:
//   flutter run -t lib/main_lab.dart
//
// It is a separate entry point on purpose. The showcase app in main.dart is
// what test/screenshots_test.dart renders to produce the 16 reference
// screenshots the offline benchmark measures against, so adding anything to
// it -- even one navigation destination -- changes those references and
// invalidates every comparison against the stored baseline.

import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'lab/lab_screen.dart';

void main() => runApp(const LabApp());

class LabApp extends StatelessWidget {
  const LabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Magic Adaptive UI lab',
      debugShowCheckedModeBanner: false,
      theme: MagicThemeFactory.createTheme(
        preset: MagicPreset.premiumSaaS,
        brightness: Brightness.light,
      ),
      darkTheme: MagicThemeFactory.createTheme(
        preset: MagicPreset.premiumSaaS,
        brightness: Brightness.dark,
      ),
      builder: MagicAdaptive.builder(),
      home: const LabScreen(),
    );
  }
}
