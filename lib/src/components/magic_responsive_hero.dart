import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// A responsive two-slot hero section (e.g. a search bar + promo banner) that
/// stacks vertically on compact mobile and aligns side by side on tablet and
/// desktop.
class MagicResponsiveHero extends StatelessWidget {
  const MagicResponsiveHero({
    super.key,
    required this.primary,
    required this.secondary,
    this.primaryFlex = 5,
    this.secondaryFlex = 6,
    this.gap = 16.0,
  });

  final Widget primary;
  final Widget secondary;
  final int primaryFlex;
  final int secondaryFlex;
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (context.isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          primary,
          SizedBox(height: gap),
          secondary,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(flex: primaryFlex, child: primary),
        SizedBox(width: gap),
        Expanded(flex: secondaryFlex, child: secondary),
      ],
    );
  }
}
