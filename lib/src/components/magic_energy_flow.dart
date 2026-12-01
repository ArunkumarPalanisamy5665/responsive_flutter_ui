import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import 'adaptive_card.dart';

// ---------------------------------------------------------------------------
// Flow line painter
// ---------------------------------------------------------------------------

class _FlowLinePainter extends CustomPainter {
  const _FlowLinePainter({
    required this.progress,
    required this.color,
    required this.dashLength,
    required this.gapLength,
  });

  final double progress; // 0.0–1.0, drives the dot position
  final Color color;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    // Draw dashes along the full width
    double x = 0;
    while (x < size.width) {
      final end = math.min(x + dashLength, size.width);
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(end, size.height / 2),
        paint,
      );
      x += dashLength + gapLength;
    }

    // Animated dot
    final dotX = size.width * progress;
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(dotX, size.height / 2), 4.5, dotPaint);
  }

  @override
  bool shouldRepaint(_FlowLinePainter old) =>
      old.progress != progress || old.color != color;
}

// ---------------------------------------------------------------------------
// Node widget
// ---------------------------------------------------------------------------

class _FlowNode extends StatelessWidget {
  const _FlowNode({
    required this.icon,
    required this.label,
    required this.kw,
    this.accent = false,
    this.size = 60.0,
  });

  final IconData icon;
  final String label;
  final double kw;
  final bool accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const accentStart = Color(0xFFF97316);
    const accentEnd = Color(0xFFFBBF24);

    final iconBg = accent
        ? const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [accentStart, accentEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x40F97316),
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          )
        : BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surfaceContainerHigh,
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
              width: 1.5,
            ),
          );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: iconBg,
          child: Icon(
            icon,
            size: size * 0.42,
            color: accent ? Colors.white : scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurface.withValues(alpha: 0.7),
                letterSpacing: 0.2,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          '${kw.toStringAsFixed(1)} kW',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: accent ? accentStart : scheme.onSurface,
              ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Main widget
// ---------------------------------------------------------------------------

/// An energy flow visualization showing Grid → Home → Devices connections
/// with animated flowing dots along dashed lines.
class MagicEnergyFlow extends StatefulWidget {
  const MagicEnergyFlow({
    super.key,
    required this.gridKw,
    required this.homeKw,
    required this.devicesKw,
    this.solarKw,
    this.animated = true,
  });

  /// Power coming from the grid (kW).
  final double gridKw;

  /// Total home consumption (kW).
  final double homeKw;

  /// Power consumed by devices (kW).
  final double devicesKw;

  /// Optional solar panel contribution (kW).
  final double? solarKw;

  /// Whether to animate the flow dots.
  final bool animated;

  @override
  State<MagicEnergyFlow> createState() => _MagicEnergyFlowState();
}

class _MagicEnergyFlowState extends State<MagicEnergyFlow>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (widget.animated) _controller.repeat();
  }

  @override
  void didUpdateWidget(MagicEnergyFlow old) {
    super.didUpdateWidget(old);
    if (widget.animated && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animated && _controller.isAnimating) {
      _controller.stop();
    }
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
    const accentColor = Color(0xFFF97316);

    return AdaptiveCard(
      outlined: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Energy Flow',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          SizedBox(height: tokens.spaceLarge),
          AnimatedBuilder(
            animation: _controller,
            builder: (ctx, _) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Grid node
                  _FlowNode(
                    icon: Icons.electrical_services_rounded,
                    label: 'Grid',
                    kw: widget.gridKw,
                  ),
                  // Grid → Home line
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: SizedBox(
                        height: 20,
                        child: CustomPaint(
                          painter: _FlowLinePainter(
                            progress: _controller.value,
                            color: accentColor,
                            dashLength: 10,
                            gapLength: 6,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Home node (central, larger)
                  _FlowNode(
                    icon: Icons.home_rounded,
                    label: 'Home',
                    kw: widget.homeKw,
                    accent: true,
                    size: 72,
                  ),
                  // Home → Devices line
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: SizedBox(
                        height: 20,
                        child: CustomPaint(
                          painter: _FlowLinePainter(
                            progress: _controller.value,
                            color: scheme.primary,
                            dashLength: 10,
                            gapLength: 6,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Devices node
                  _FlowNode(
                    icon: Icons.devices_rounded,
                    label: 'Devices',
                    kw: widget.devicesKw,
                  ),
                ],
              );
            },
          ),
          // Optional solar row
          if (widget.solarKw != null) ...[
            SizedBox(height: tokens.spaceMedium),
            _SolarRow(solarKw: widget.solarKw!),
          ],
        ],
      ),
    );
  }
}

class _SolarRow extends StatelessWidget {
  const _SolarRow({required this.solarKw});
  final double solarKw;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF22C55E).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF22C55E).withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.solar_power_rounded,
              size: 18, color: Color(0xFF22C55E)),
          const SizedBox(width: 8),
          Text(
            'Solar  ${solarKw.toStringAsFixed(1)} kW',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface.withValues(alpha: 0.75),
                ),
          ),
        ],
      ),
    );
  }
}
