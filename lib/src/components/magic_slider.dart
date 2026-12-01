import 'package:flutter/material.dart';
import '../design/tone.dart';
import 'magic_badge.dart';

/// A labeled slider with a live value badge and optional min/max captions.
class MagicSlider extends StatelessWidget {
  const MagicSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 100.0,
    this.divisions,
    this.label,
    this.valueFormatter,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final int? divisions;
  final String? label;
  final String Function(double value)? valueFormatter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final formatted = valueFormatter?.call(value) ?? value.toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (label != null)
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label!,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              MagicBadge(formatted, tone: MagicTone.accent),
            ],
          ),
        SliderTheme(
          data: theme.sliderTheme.copyWith(
            trackHeight: 6.0,
            activeTrackColor: scheme.primary,
            inactiveTrackColor: scheme.surfaceContainerHighest,
            overlayColor: scheme.primary.withValues(alpha: 0.12),
            thumbShape: _RingSliderThumbShape(
              ringColor: scheme.primary,
              fillColor: Colors.white,
            ),
            trackShape: const RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            label: formatted,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _RingSliderThumbShape extends SliderComponentShape {
  const _RingSliderThumbShape({
    required this.ringColor,
    required this.fillColor,
  });

  final Color ringColor;
  final Color fillColor;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(20, 20);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    const radius = 9.0;

    // Soft contact shadow
    canvas.drawCircle(
      center + const Offset(0, 1.5),
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Crisp white center
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = fillColor,
    );

    // Primary ring border
    canvas.drawCircle(
      center,
      radius - 1.25,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }
}
