import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import 'adaptive_card.dart';

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.progress,
    required this.trackColor,
    required this.gradient,
    required this.strokeWidth,
  });

  final double progress; // 0.0–1.0
  final Color trackColor;
  final Gradient gradient;
  final double strokeWidth;

  // Arc starts at 135° (bottom-left) and sweeps 270° clockwise.
  static const double _startAngle = 135.0 * math.pi / 180.0;
  static const double _sweepTotal = 270.0 * math.pi / 180.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Background track
    canvas.drawArc(rect, _startAngle, _sweepTotal, false, trackPaint);

    if (progress <= 0) return;

    // Gradient filled arc
    final shader = SweepGradient(
      startAngle: _startAngle,
      endAngle: _startAngle + _sweepTotal,
      colors: gradient is LinearGradient
          ? (gradient as LinearGradient).colors
          : [const Color(0xFFF97316), const Color(0xFFFBBF24)],
      tileMode: TileMode.clamp,
    ).createShader(rect);

    final fillPaint = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
        rect, _startAngle, _sweepTotal * progress.clamp(0.0, 1.0), false, fillPaint);
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------

/// An animated circular arc energy meter.
///
/// Displays live power usage as a 270-degree sweeping arc with a gradient fill,
/// central value text, optional "Live" badge, and a subtle pulse animation.
class MagicEnergyMeter extends StatefulWidget {
  const MagicEnergyMeter({
    super.key,
    required this.value,
    required this.unit,
    required this.label,
    this.maxValue = 10.0,
    this.isLive = true,
    this.headerLabel,
    this.gradient,
    this.size = 220.0,
    this.strokeWidth = 18.0,
    this.backgroundColor,
    this.showPulse = true,
    this.onTap,
  });

  /// Current value (e.g. 5.70).
  final double value;

  /// Unit label (e.g. 'kW').
  final String unit;

  /// Descriptive label below the value (e.g. 'Current Consumption').
  final String label;

  /// Maximum value that maps to full arc. Defaults to 10.0.
  final double maxValue;

  /// Whether the reading is live (enables pulse animation and Live badge).
  final bool isLive;

  /// Optional header label shown above the meter (e.g. 'Live Usage').
  final String? headerLabel;

  /// Gradient used for the filled arc. Defaults to amber → orange.
  final LinearGradient? gradient;

  /// Diameter of the meter canvas. Defaults to 220.
  final double size;

  /// Arc stroke width. Defaults to 18.
  final double strokeWidth;

  /// Card background colour. Defaults to [ColorScheme.surfaceContainerLowest].
  final Color? backgroundColor;

  /// Whether to show a breathing pulse when [isLive] is true.
  final bool showPulse;

  final VoidCallback? onTap;

  @override
  State<MagicEnergyMeter> createState() => _MagicEnergyMeterState();
}

class _MagicEnergyMeterState extends State<MagicEnergyMeter>
    with TickerProviderStateMixin {
  late AnimationController _arcController;
  late AnimationController _pulseController;
  late Animation<double> _arcAnim;
  late Animation<double> _pulseAnim;

  static const LinearGradient _defaultGradient = LinearGradient(
    colors: [Color(0xFFF97316), Color(0xFFFBBF24)],
  );

  @override
  void initState() {
    super.initState();

    _arcController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _arcAnim = Tween<double>(begin: 0, end: _progress).animate(
      CurvedAnimation(parent: _arcController, curve: Curves.easeInOut),
    );
    _arcController.forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  double get _progress =>
      (widget.value / widget.maxValue).clamp(0.0, 1.0);

  @override
  void didUpdateWidget(MagicEnergyMeter old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value || old.maxValue != widget.maxValue) {
      final prev = _arcAnim.value;
      _arcAnim = Tween<double>(begin: prev, end: _progress).animate(
        CurvedAnimation(parent: _arcController, curve: Curves.easeInOut),
      );
      _arcController
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _arcController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.magicTokens;
    final gradient = widget.gradient ?? _defaultGradient;
    final trackColor = scheme.outlineVariant.withValues(alpha: 0.2);

    Widget meter = SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _arcAnim,
        builder: (ctx, _) => CustomPaint(
          painter: _ArcPainter(
            progress: _arcAnim.value,
            trackColor: trackColor,
            gradient: gradient,
            strokeWidth: widget.strokeWidth,
          ),
          child: Center(
            child: _CenterContent(
              value: widget.value,
              unit: widget.unit,
              label: widget.label,
              gradient: gradient,
            ),
          ),
        ),
      ),
    );

    // Pulse wrapper
    if (widget.showPulse && widget.isLive) {
      meter = AnimatedBuilder(
        animation: _pulseAnim,
        builder: (ctx, child) =>
            Transform.scale(scale: _pulseAnim.value, child: child),
        child: meter,
      );
    }

    final cardChild = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.headerLabel != null && widget.isLive) ...[
          _LiveHeader(label: widget.headerLabel!),
          SizedBox(height: tokens.spaceMedium),
        ],
        meter,
      ],
    );

    return AdaptiveCard(
      outlined: false,
      onTap: widget.onTap,
      color: widget.backgroundColor,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          gradient.colors.first.withValues(alpha: 0.08),
          gradient.colors.last.withValues(alpha: 0.04),
        ],
      ),
      child: cardChild,
    );
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _LiveHeader extends StatelessWidget {
  const _LiveHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF22C55E).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: Color(0xFF22C55E),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                'Live',
                style:
                    Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: const Color(0xFF22C55E),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CenterContent extends StatelessWidget {
  const _CenterContent({
    required this.value,
    required this.unit,
    required this.label,
    required this.gradient,
  });

  final double value;
  final String unit;
  final String label;
  final LinearGradient gradient;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Lightning bolt icon
        ShaderMask(
          shaderCallback: (bounds) => gradient.createShader(bounds),
          blendMode: BlendMode.srcIn,
          child: const Icon(Icons.bolt_rounded, size: 28),
        ),
        const SizedBox(height: 2),
        // Value + unit
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value.toStringAsFixed(2),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                      height: 1.0,
                    ),
              ),
              TextSpan(
                text: ' $unit',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface.withValues(alpha: 0.6),
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.5),
                letterSpacing: 0.2,
              ),
        ),
      ],
    );
  }
}
