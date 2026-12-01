import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'demo/ecommerce_demo.dart';

void main() {
  runApp(const EcommerceDemoApp());
}

/// Standalone launcher for the E-Commerce Storefront template.
class EcommerceDemoApp extends StatelessWidget {
  const EcommerceDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NovaStore — Magic Adaptive UI',
      debugShowCheckedModeBanner: false,
      theme: ecommerceTheme(),
      builder: MagicAdaptive.builder(),
      home: const EcommerceStoreScreen(),
    );
  }
}
