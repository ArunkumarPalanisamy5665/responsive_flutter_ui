import 'package:flutter/widgets.dart';
import '../extensions/context_extensions.dart';

/// Declarative entrance fade + optional vertical/horizontal slide animation.
class MagicEntrance extends StatefulWidget {
  const MagicEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration,
    this.offset = const Offset(0, 12),
  });

  final Widget child;
  final Duration delay;
  final Duration? duration;
  final Offset offset;

  @override
  State<MagicEntrance> createState() => _MagicEntranceState();
}

class _MagicEntranceState extends State<MagicEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration ?? const Duration(milliseconds: 260),
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _slide = Tween<Offset>(begin: widget.offset, end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return widget.child;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(offset: _slide.value, child: child),
      ),
      child: widget.child,
    );
  }
}

/// Staggers entrance animations across a list of [children].
class MagicStaggeredList extends StatelessWidget {
  const MagicStaggeredList({
    super.key,
    required this.children,
    this.stepDelay = const Duration(milliseconds: 50),
    this.spacing = 12,
  });

  final List<Widget> children;
  final Duration stepDelay;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < children.length; i++) ...<Widget>[
          MagicEntrance(
            delay: stepDelay * i,
            duration: context.magicTokens.normalDuration,
            child: children[i],
          ),
          if (i < children.length - 1) SizedBox(height: spacing),
        ],
      ],
    );
  }
}

/// Declarative animation extensions on [Widget].
extension MagicAnimationExtensions on Widget {
  Widget magicFadeIn({Duration delay = Duration.zero}) =>
      MagicEntrance(delay: delay, offset: Offset.zero, child: this);

  Widget magicSlideIn({
    Duration delay = Duration.zero,
    Offset offset = const Offset(0, 14),
  }) =>
      MagicEntrance(delay: delay, offset: offset, child: this);
}
