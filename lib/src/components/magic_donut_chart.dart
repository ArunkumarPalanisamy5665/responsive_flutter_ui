import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import 'adaptive_card.dart';

// ---------------------------------------------------------------------------
// Data model
// ---------------------------------------------------------------------------

/// A single segment of [MagicDonutChart].
@immutable
class MagicDonutSegment {
  const MagicDonutSegment({
    required this.label,
    required this.value,
    required this.color,
    this.icon,
  });

  /// Display name for this segment.
  final String label;

  /// Fraction of the total (0.0–1.0). The chart normalises automatically.
  final double value;

  /// Fill colour for this segment.
  final Color color;

  /// Optional icon shown in the legend.
  final IconData? icon;
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.segments,
    required this.animationValue, // 0.0–1.0
    required this.strokeWidth,
    required this.selectedIndex,
    required this.gapDegrees,
  });

  final List<MagicDonutSegment> segments;
  final double animationValue;
  final double strokeWidth;
  final int? selectedIndex;
  final double gapDegrees;

  /// Map from segment index to its sweep rect (used for hit testing).
  final List<_SegmentGeometry> geometry = [];

  @override
  void paint(Canvas canvas, Size size) {
    geometry.clear();

    final total = segments.fold(0.0, (s, e) => s + e.value);
    if (total == 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final gapRad = gapDegrees * math.pi / 180.0;

    double currentAngle = -math.pi / 2; // start at top

    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final fraction = seg.value / total;
      final sweep =
          (2 * math.pi * fraction * animationValue) - gapRad;

      if (sweep <= 0) {
        currentAngle += 2 * math.pi * fraction * animationValue;
        continue;
      }

      final isSelected = selectedIndex == i;
      final effectiveStroke =
          isSelected ? strokeWidth + 4 : strokeWidth;

      final paint = Paint()
        ..color = isSelected
            ? seg.color
            : seg.color.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = effectiveStroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, currentAngle, sweep, false, paint);

      geometry.add(_SegmentGeometry(
        index: i,
        startAngle: currentAngle,
        sweepAngle: sweep,
        center: center,
        innerRadius: radius - effectiveStroke / 2,
        outerRadius: radius + effectiveStroke / 2,
      ));

      currentAngle += sweep + gapRad;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.animationValue != animationValue ||
      old.selectedIndex != selectedIndex ||
      old.segments != segments ||
      old.strokeWidth != strokeWidth;
}

class _SegmentGeometry {
  const _SegmentGeometry({
    required this.index,
    required this.startAngle,
    required this.sweepAngle,
    required this.center,
    required this.innerRadius,
    required this.outerRadius,
  });

  final int index;
  final double startAngle;
  final double sweepAngle;
  final Offset center;
  final double innerRadius;
  final double outerRadius;

  bool containsPoint(Offset point) {
    final dx = point.dx - center.dx;
    final dy = point.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < innerRadius || dist > outerRadius) return false;

    var angle = math.atan2(dy, dx);
    // Normalise angle into [startAngle, startAngle + sweep)
    while (angle < startAngle) {
      angle += 2 * math.pi;
    }
    return angle <= startAngle + sweepAngle;
  }
}

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------

/// A donut/pie chart for device energy consumption breakdown.
///
/// Segments animate in on first build, support tap selection, and optionally
/// display a legend with coloured dots, labels, and percentage values.
class MagicDonutChart extends StatefulWidget {
  const MagicDonutChart({
    super.key,
    required this.segments,
    this.centerLabel,
    this.centerSubLabel,
    this.strokeWidth = 28.0,
    this.size = 180.0,
    this.showLegend = true,
    this.animated = true,
  });

  /// The data segments to display.
  final List<MagicDonutSegment> segments;

  /// Large text in the donut hole (e.g. '5.70 kW').
  final String? centerLabel;

  /// Smaller text below [centerLabel] (e.g. 'Total').
  final String? centerSubLabel;

  /// Arc stroke width. Defaults to 28.
  final double strokeWidth;

  /// Outer diameter of the donut. Defaults to 180.
  final double size;

  /// Whether to render the legend below the chart.
  final bool showLegend;

  /// Whether to animate segments in on first build.
  final bool animated;

  @override
  State<MagicDonutChart> createState() => _MagicDonutChartState();
}

class _MagicDonutChartState extends State<MagicDonutChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _anim;
  int? _selectedIndex;

  /// Painter instance kept so we can reference geometry for hit testing.
  _DonutPainter? _painter;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _anim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    if (widget.animated) {
      _controller.forward();
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(MagicDonutChart old) {
    super.didUpdateWidget(old);
    if (old.segments != widget.segments) {
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    final painter = _painter;
    if (painter == null) return;
    for (final geom in painter.geometry) {
      if (geom.containsPoint(details.localPosition)) {
        setState(() {
          _selectedIndex = _selectedIndex == geom.index ? null : geom.index;
        });
        return;
      }
    }
    setState(() => _selectedIndex = null);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.magicTokens;

    return AdaptiveCard(
      outlined: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTapDown: _onTapDown,
            child: AnimatedBuilder(
              animation: _anim,
              builder: (ctx, _) {
                _painter = _DonutPainter(
                  segments: widget.segments,
                  animationValue: _anim.value,
                  strokeWidth: widget.strokeWidth,
                  selectedIndex: _selectedIndex,
                  gapDegrees: 3.0,
                );
                return SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: CustomPaint(
                    painter: _painter,
                    child: Center(
                      child: _CenterText(
                        label: widget.centerLabel,
                        subLabel: widget.centerSubLabel,
                        scheme: scheme,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (widget.showLegend && widget.segments.isNotEmpty) ...[
            SizedBox(height: tokens.spaceMedium),
            _Legend(
              segments: widget.segments,
              selectedIndex: _selectedIndex,
              onTap: (i) => setState(() {
                _selectedIndex = _selectedIndex == i ? null : i;
              }),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _CenterText extends StatelessWidget {
  const _CenterText({
    required this.label,
    required this.subLabel,
    required this.scheme,
  });

  final String? label;
  final String? subLabel;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    if (label == null && subLabel == null) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Text(
            label!,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
          ),
        if (subLabel != null)
          Text(
            subLabel!,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.5),
                ),
          ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.segments,
    required this.selectedIndex,
    required this.onTap,
  });

  final List<MagicDonutSegment> segments;
  final int? selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final total = segments.fold(0.0, (s, e) => s + e.value);
    final scheme = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: List.generate(segments.length, (i) {
        final seg = segments[i];
        final pct = total > 0 ? (seg.value / total * 100).round() : 0;
        final isSelected = selectedIndex == i;

        return GestureDetector(
          onTap: () => onTap(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isSelected
                  ? seg.color.withValues(alpha: 0.15)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected
                    ? seg.color.withValues(alpha: 0.5)
                    : Colors.transparent,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (seg.icon != null) ...[
                  Icon(seg.icon, size: 12, color: seg.color),
                  const SizedBox(width: 4),
                ] else
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: seg.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                Text(
                  seg.label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? scheme.onSurface
                            : scheme.onSurface.withValues(alpha: 0.65),
                      ),
                ),
                const SizedBox(width: 4),
                Text(
                  '$pct%',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: seg.color,
                      ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
