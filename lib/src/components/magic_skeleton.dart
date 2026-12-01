import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// A smooth animated shimmer/pulse skeleton loader for placeholders.
class MagicSkeleton extends StatefulWidget {
  const MagicSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius,
    this.circle = false,
  });

  /// Convenience constructor for a multi-line text skeleton.
  static Widget text({int lines = 3, double spacing = 8}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < lines; i++) ...<Widget>[
          MagicSkeleton(
            width: i == lines - 1 ? 140 : double.infinity,
            height: 14,
          ),
          if (i < lines - 1) SizedBox(height: spacing),
        ],
      ],
    );
  }

  final double? width;
  final double height;
  final BorderRadius? borderRadius;
  final bool circle;

  @override
  State<MagicSkeleton> createState() => _MagicSkeletonState();
}

class _MagicSkeletonState extends State<MagicSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.magicTokens;
    final base = scheme.surfaceContainerHighest;
    final highlight = scheme.surfaceContainerLowest;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          base.withValues(alpha: 0.75),
          highlight,
          _controller.value * 0.45,
        );
        return Container(
          width: widget.circle ? widget.height : widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: widget.circle
                ? null
                : (widget.borderRadius ??
                    BorderRadius.circular(tokens.radiusSmall)),
          ),
        );
      },
    );
  }
}
