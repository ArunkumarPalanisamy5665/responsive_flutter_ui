import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// A desktop/tablet horizontal split view with a draggable divider that
/// automatically stacks vertically on compact mobile viewports.
class MagicSplitView extends StatefulWidget {
  const MagicSplitView({
    super.key,
    required this.leading,
    required this.trailing,
    this.initialRatio = 0.35,
    this.minRatio = 0.2,
    this.maxRatio = 0.7,
  });

  final Widget leading;
  final Widget trailing;
  final double initialRatio;
  final double minRatio;
  final double maxRatio;

  @override
  State<MagicSplitView> createState() => _MagicSplitViewState();
}

class _MagicSplitViewState extends State<MagicSplitView> {
  late double _ratio;

  @override
  void initState() {
    super.initState();
    _ratio = widget.initialRatio.clamp(widget.minRatio, widget.maxRatio);
  }

  @override
  Widget build(BuildContext context) {
    if (context.isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          widget.leading,
          const SizedBox(height: 12),
          widget.trailing,
        ],
      );
    }

    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final total = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final leadingWidth = (total * _ratio).clamp(
          total * widget.minRatio,
          total * widget.maxRatio,
        );

        return Row(
          crossAxisAlignment: constraints.hasBoundedHeight
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(width: leadingWidth, child: widget.leading),
            MouseRegion(
              cursor: SystemMouseCursors.resizeColumn,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragUpdate: (d) {
                  if (total <= 0) return;
                  setState(() {
                    _ratio = (_ratio + d.delta.dx / total)
                        .clamp(widget.minRatio, widget.maxRatio);
                  });
                },
                child: Container(
                  width: 10,
                  alignment: Alignment.center,
                  child: Container(
                    width: 2,
                    height: 36,
                    decoration: BoxDecoration(
                      color: scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(child: widget.trailing),
          ],
        );
      },
    );
  }
}
