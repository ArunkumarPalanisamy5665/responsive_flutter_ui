import 'package:flutter/widgets.dart';

/// Proportionally scales a fixed-[designWidth] subtree to fit the available
/// width (useful for fixed-ratio banners, kiosks, or legacy canvases).
class MagicScaledBox extends StatelessWidget {
  const MagicScaledBox({
    super.key,
    required this.designWidth,
    required this.child,
    this.minScale = 0.5,
    this.maxScale = 2.0,
    this.alignment = Alignment.topCenter,
  });

  final double designWidth;
  final Widget child;
  final double minScale;
  final double maxScale;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final scale = (available / designWidth).clamp(minScale, maxScale);
        return Align(
          alignment: alignment,
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.topCenter,
            child: SizedBox(width: designWidth, child: child),
          ),
        );
      },
    );
  }
}
