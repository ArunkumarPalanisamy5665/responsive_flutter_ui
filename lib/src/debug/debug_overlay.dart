import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/inherited_magic.dart';

/// Floating visual debug badge and HUD for responsive telemetry.
class MagicDebugOverlay extends StatefulWidget {
  const MagicDebugOverlay({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  State<MagicDebugOverlay> createState() => _MagicDebugOverlayState();
}

class _MagicDebugOverlayState extends State<MagicDebugOverlay> {
  Offset _position = const Offset(16, 48);
  bool _expanded = false;
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || kReleaseMode || _dismissed) {
      return widget.child;
    }

    final scope = MagicAdaptiveScope.maybeOf(context);
    if (scope == null) {
      return widget.child;
    }

    final metrics = scope.metrics;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          widget.child,
          Positioned(
            left: _position.dx,
            top: _position.dy,
            // The HUD is a development instrument, not part of the app's
            // content. Excluding it keeps it out of the semantics tree, so it
            // cannot be announced by screen readers or show up in the host
            // app's accessibility tests and golden semantics dumps.
            child: ExcludeSemantics(
              child: GestureDetector(
                onPanUpdate: (details) {
                  setState(() {
                    _position += details.delta;
                  });
                },
                onTap: () {
                  setState(() {
                    _expanded = !_expanded;
                  });
                },
                // Long-press to dismiss for the rest of the session, for when
                // the HUD sits over the thing you are trying to inspect.
                onLongPress: () {
                  setState(() {
                    _dismissed = true;
                  });
                },
                child: Material(
                  elevation: 6,
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    constraints:
                        BoxConstraints(maxWidth: _expanded ? 300 : 220),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _getBreakpointColor(
                                    metrics.breakpoint.name),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              metrics.breakpoint.name.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${metrics.width.toStringAsFixed(0)}×${metrics.height.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                        if (_expanded) ...[
                          const Divider(color: Colors.white24, height: 12),
                          _infoRow('Orientation', metrics.orientation.name),
                          _infoRow('Text Scale',
                              metrics.textScaler.scale(1.0).toStringAsFixed(2)),
                          _infoRow('Safe Top/Btm',
                              '${metrics.padding.top.toInt()}/${metrics.padding.bottom.toInt()}'),
                          _infoRow('Keyboard',
                              metrics.isKeyboardVisible ? 'Yes' : 'No'),
                          _infoRow('Device Ratio',
                              metrics.devicePixelRatio.toStringAsFixed(1)),
                          const Divider(color: Colors.white24, height: 12),
                          _infoRow(
                            'Design Size',
                            '${scope.config.designSize.width.toInt()}'
                                '×${scope.config.designSize.height.toInt()}',
                          ),
                          _infoRow(
                            'Width Factor',
                            scope.scaleEngine
                                .widthFactor(metrics.width)
                                .toStringAsFixed(3),
                          ),
                          _infoRow(
                            'Font Factor',
                            scope.scaleEngine
                                .fontFactor(metrics.width)
                                .toStringAsFixed(3),
                          ),
                          _infoRow('Sizing', scope.config.sizingMode.name),
                          _infoRow(
                              'Typography', scope.config.typographyPolicy.name),
                          const Divider(color: Colors.white24, height: 12),
                          _infoRow('Long-press', 'hide HUD'),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white60, fontSize: 10)),
          Text(value,
              style: const TextStyle(
                  color: Colors.white, fontSize: 10, fontFamily: 'monospace')),
        ],
      ),
    );
  }

  Color _getBreakpointColor(String name) {
    switch (name) {
      case 'compact':
        return Colors.amberAccent;
      case 'medium':
        return Colors.lightBlueAccent;
      case 'expanded':
        return Colors.greenAccent;
      case 'large':
        return Colors.purpleAccent;
      default:
        return Colors.white;
    }
  }
}
