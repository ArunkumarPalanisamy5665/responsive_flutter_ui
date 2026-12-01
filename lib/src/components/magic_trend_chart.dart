import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// A single data series for [MagicTrendChart].
@immutable
class MagicTrendSeries {
  const MagicTrendSeries({
    required this.name,
    required this.values,
    required this.color,
    this.fillAlpha = 0.18,
    this.strokeWidth = 2.4,
  });

  final String name;
  final List<double> values;
  final Color color;
  final double fillAlpha;
  final double strokeWidth;
}

/// Smooth multi-series spline area chart with gridlines, X/Y axis labels,
/// interactive hover/tap point inspection, and [RepaintBoundary] isolation.
class MagicTrendChart extends StatefulWidget {
  const MagicTrendChart({
    super.key,
    required this.series,
    required this.xLabels,
    this.yUnit = 'kW',
    this.maxY,
    this.height = 190.0,
    this.showLegend = true,
  });

  final List<MagicTrendSeries> series;
  final List<String> xLabels;
  final String yUnit;
  final double? maxY;
  final double height;
  final bool showLegend;

  @override
  State<MagicTrendChart> createState() => _MagicTrendChartState();
}

class _MagicTrendChartState extends State<MagicTrendChart> {
  int? _hoverIndex;

  double get _resolvedMaxY {
    if (widget.maxY != null) return widget.maxY!;
    var peak = 1.0;
    for (final s in widget.series) {
      for (final v in s.values) {
        if (v > peak) peak = v;
      }
    }
    return (peak * 1.15).ceilToDouble();
  }

  int get _pointCount {
    var count = 0;
    for (final s in widget.series) {
      if (s.values.length > count) count = s.values.length;
    }
    return count;
  }

  void _updateHover(Offset localPosition, double width) {
    final count = _pointCount;
    if (count <= 1) return;
    const leftPad = 40.0;
    const rightPad = 12.0;
    final chartW = (width - leftPad - rightPad).clamp(1.0, double.infinity);
    final relX = (localPosition.dx - leftPad).clamp(0.0, chartW);
    final idx = ((relX / chartW) * (count - 1)).round().clamp(0, count - 1);
    if (_hoverIndex != idx) {
      setState(() => _hoverIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;
    final maxY = _resolvedMaxY;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.showLegend && widget.series.isNotEmpty) ...<Widget>[
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: <Widget>[
              for (final s in widget.series)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: s.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.name,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          SizedBox(height: tokens.spaceSmall),
        ],
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return MouseRegion(
                onHover: (e) =>
                    _updateHover(e.localPosition, constraints.maxWidth),
                onExit: (_) => setState(() => _hoverIndex = null),
                child: GestureDetector(
                  onTapDown: (d) =>
                      _updateHover(d.localPosition, constraints.maxWidth),
                  onHorizontalDragUpdate: (d) =>
                      _updateHover(d.localPosition, constraints.maxWidth),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, widget.height),
                      painter: _TrendChartPainter(
                        series: widget.series,
                        xLabels: widget.xLabels,
                        yUnit: widget.yUnit,
                        maxY: maxY,
                        hoverIndex: _hoverIndex,
                        gridColor:
                            scheme.outlineVariant.withValues(alpha: 0.35),
                        labelColor: scheme.onSurfaceVariant,
                        tooltipBg: scheme.inverseSurface,
                        tooltipFg: scheme.onInverseSurface,
                        textStyle: theme.textTheme.labelSmall ??
                            const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  _TrendChartPainter({
    required this.series,
    required this.xLabels,
    required this.yUnit,
    required this.maxY,
    required this.hoverIndex,
    required this.gridColor,
    required this.labelColor,
    required this.tooltipBg,
    required this.tooltipFg,
    required this.textStyle,
  });

  final List<MagicTrendSeries> series;
  final List<String> xLabels;
  final String yUnit;
  final double maxY;
  final int? hoverIndex;
  final Color gridColor;
  final Color labelColor;
  final Color tooltipBg;
  final Color tooltipFg;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 40.0;
    const rightPad = 12.0;
    const topPad = 12.0;
    const bottomPad = 24.0;

    final chartW = math.max(1.0, size.width - leftPad - rightPad);
    final chartH = math.max(1.0, size.height - topPad - bottomPad);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    // Horizontal gridlines & Y labels
    const ticks = 4;
    for (int i = 0; i <= ticks; i++) {
      final t = i / ticks;
      final y = topPad + chartH * (1 - t);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartW, y),
        gridPaint,
      );

      final yVal = (maxY * t).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$yVal $yUnit',
          style: textStyle.copyWith(color: labelColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    // X-axis labels
    if (xLabels.isNotEmpty) {
      final denom = math.max(1, xLabels.length - 1);
      for (int i = 0; i < xLabels.length; i++) {
        final x = leftPad + (chartW * i / denom);
        final tp = TextPainter(
          text: TextSpan(
            text: xLabels[i],
            style: textStyle.copyWith(color: labelColor, fontSize: 10),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final clampedX =
            (x - tp.width / 2).clamp(leftPad, leftPad + chartW - tp.width);
        tp.paint(canvas, Offset(clampedX, topPad + chartH + 6));
      }
    }

    // Series curves
    for (final s in series) {
      if (s.values.length < 2) continue;
      final n = s.values.length;
      final pts = <Offset>[
        for (int i = 0; i < n; i++)
          Offset(
            leftPad + chartW * (i / (n - 1)),
            topPad + chartH * (1 - (s.values[i] / maxY).clamp(0.0, 1.0)),
          ),
      ];

      final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 0; i < pts.length - 1; i++) {
        final p0 = pts[i];
        final p1 = pts[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      final fillPath = Path.from(linePath)
        ..lineTo(pts.last.dx, topPad + chartH)
        ..lineTo(pts.first.dx, topPad + chartH)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            s.color.withValues(alpha: s.fillAlpha),
            s.color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH));
      canvas.drawPath(fillPath, fillPaint);

      final strokePaint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, strokePaint);
    }

    // Hover crosshair & dots
    if (hoverIndex != null && series.isNotEmpty) {
      final n = series.first.values.length;
      if (n > 1 && hoverIndex! < n) {
        final x = leftPad + chartW * (hoverIndex! / (n - 1));
        canvas.drawLine(
          Offset(x, topPad),
          Offset(x, topPad + chartH),
          Paint()
            ..color = labelColor.withValues(alpha: 0.45)
            ..strokeWidth = 1,
        );

        final lines = <String>[];
        for (final s in series) {
          if (hoverIndex! < s.values.length) {
            final v = s.values[hoverIndex!];
            final y = topPad + chartH * (1 - (v / maxY).clamp(0.0, 1.0));
            canvas.drawCircle(Offset(x, y), 4.5, Paint()..color = s.color);
            canvas.drawCircle(
              Offset(x, y),
              2.2,
              Paint()..color = Colors.white,
            );
            lines.add('${s.name}: ${v.toStringAsFixed(1)} $yUnit');
          }
        }

        if (lines.isNotEmpty) {
          final tp = TextPainter(
            text: TextSpan(
              text: lines.join('\n'),
              style: textStyle.copyWith(
                color: tooltipFg,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();

          final boxW = tp.width + 14;
          final boxH = tp.height + 10;
          final boxX = (x + 8 + boxW > size.width) ? x - boxW - 8 : x + 8;
          final boxRect = RRect.fromRectAndRadius(
            Rect.fromLTWH(boxX, topPad + 4, boxW, boxH),
            const Radius.circular(8),
          );
          canvas.drawRRect(boxRect, Paint()..color = tooltipBg);
          tp.paint(canvas, Offset(boxX + 7, topPad + 9));
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.maxY != maxY ||
      oldDelegate.hoverIndex != hoverIndex ||
      oldDelegate.gridColor != gridColor;
}
