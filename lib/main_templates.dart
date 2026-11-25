// The premium template gallery.
//
//   cd example
//   flutter create . --platforms=macos      # once, if not already done
//   flutter run -t lib/main_templates.dart
//
// A separate entry point, like lib/main_lab.dart, so that the showcase in
// lib/main.dart stays byte-identical: it is what test/screenshots_test.dart
// renders to produce the 16 benchmark references.

import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'templates/template_gallery.dart';

void main() => runApp(const TemplateApp());

class TemplateApp extends StatelessWidget {
  const TemplateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Magic Adaptive UI templates',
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
      home: const TemplateGallery(),
    );
  }
}
