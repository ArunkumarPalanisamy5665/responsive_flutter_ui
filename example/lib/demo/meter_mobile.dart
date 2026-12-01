import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'meter_data.dart';

// ─── Palette helpers ──────────────────────────────────────────────────────────

const Color _kAmber = Color(0xFFF97316);
const Color _kAmberLight = Color(0xFFFBBF24);
const Color _kGreen = Color(0xFF22C55E);
const Color _kBlue = Color(0xFF3B82F6);
const Color _kDarkBg = Color(0xFF0F172A);
const Color _kDarkCard = Color(0xFF1E293B);

// ─── Private gauge painter ────────────────────────────────────────────────────

class _GaugePainter extends CustomPainter {
  const _GaugePainter({required this.value, required this.max});

  final double value;
  final double max;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.6);
    final radius = math.min(size.width, size.height) * 0.4;
    const startAngle = math.pi * 0.75;
    const sweepAngle = math.pi * 1.5;

    // Track
    final trackPaint = Paint()
      ..color = Colors.white.withAlpha(40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      trackPaint,
    );

    // Fill
    final fraction = (value / max).clamp(0.0, 1.0);
    final fillPaint = Paint()
      ..shader = SweepGradient(
        colors: const <Color>[_kAmber, _kAmberLight],
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle,
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle * fraction,
      false,
      fillPaint,
    );

    // Dot
    if (fraction > 0) {
      final angle = startAngle + sweepAngle * fraction;
      final dot = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.drawCircle(
        dot,
        8,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.max != max;
}

// ─── Gauge hero card ──────────────────────────────────────────────────────────

class _GaugeCard extends StatelessWidget {
  const _GaugeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[_kDarkBg, _kDarkCard],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            height: 168,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                // Gauge arc
                Positioned.fill(
                  child: CustomPaint(
                    painter: _GaugePainter(value: kLiveUsageKw, max: 10),
                  ),
                ),
                // Central text
                Align(
                  alignment: const Alignment(0, 0.14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '${kLiveUsageKw.toStringAsFixed(2)} kW',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Live Usage',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          // Grid/Solar row cleanly below arc
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              _GaugeStat(
                label: 'Grid',
                value: '${kGridKw.toStringAsFixed(1)} kW',
                color: _kAmber,
              ),
              _GaugeStat(
                label: 'Solar',
                value: '${kSolarKw.toStringAsFixed(1)} kW',
                color: _kGreen,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GaugeStat extends StatelessWidget {
  const _GaugeStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ─── Area chart painter ───────────────────────────────────────────────────────

class _TrendPainter extends CustomPainter {
  const _TrendPainter({required this.readings, required this.color});

  final List<MeterReading> readings;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (readings.isEmpty) return;
    final maxKw = readings.map((r) => r.kw).reduce(math.max);
    final step = size.width / (readings.length - 1);

    Offset point(int i) {
      final x = i * step;
      final y = size.height - (readings[i].kw / maxKw) * size.height * 0.9;
      return Offset(x, y);
    }

    // Build smooth path
    final path = Path()..moveTo(0, size.height);
    path.lineTo(point(0).dx, point(0).dy);
    for (int i = 0; i < readings.length - 1; i++) {
      final p0 = point(i);
      final p1 = point(i + 1);
      final cp1 = Offset((p0.dx + p1.dx) / 2, p0.dy);
      final cp2 = Offset((p0.dx + p1.dx) / 2, p1.dy);
      path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p1.dx, p1.dy);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();

    // Fill
    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[color.withAlpha(100), color.withAlpha(0)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(path, fillPaint);

    // Stroke
    final strokePath = Path()..moveTo(point(0).dx, point(0).dy);
    for (int i = 0; i < readings.length - 1; i++) {
      final p0 = point(i);
      final p1 = point(i + 1);
      final cp1 = Offset((p0.dx + p1.dx) / 2, p0.dy);
      final cp2 = Offset((p0.dx + p1.dx) / 2, p1.dy);
      strokePath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p1.dx, p1.dy);
    }
    canvas.drawPath(
      strokePath,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.readings != readings || old.color != color;
}

// ─── Device list card ─────────────────────────────────────────────────────────

class _DeviceListCard extends StatelessWidget {
  const _DeviceListCard({required this.device, required this.onToggle});

  final MeterDevice device;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isEv = device.id == 'ev';

    return AdaptiveCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          // Icon badge
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: device.isOn
                  ? _kAmber.withAlpha(30)
                  : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Icon(
                isEv ? Icons.ev_station_rounded : Icons.local_laundry_service,
                color: device.isOn ? _kAmber : scheme.onSurfaceVariant,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Name + power
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  device.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      device.powerKw > 0
                          ? '${device.powerKw.toStringAsFixed(1)} kW'
                          : '0 kW',
                      style: TextStyle(
                        color: device.isOn ? _kAmber : scheme.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (device.statusLabel != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: device.isOn
                              ? _kBlue.withAlpha(30)
                              : scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          device.statusLabel!,
                          style: TextStyle(
                            color: device.isOn
                                ? _kBlue
                                : scheme.onSurfaceVariant,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Switch(
            value: device.isOn,
            onChanged: onToggle,
            activeTrackColor: _kAmber,
            activeThumbColor: Colors.white,
            inactiveTrackColor:
                scheme.outlineVariant.withValues(alpha: 0.45),
            inactiveThumbColor: Colors.white,
            trackOutlineColor:
                const WidgetStatePropertyAll<Color>(Colors.transparent),
          ),
        ],
      ),
    );
  }
}

// ─── Mobile Home tab ──────────────────────────────────────────────────────────

/// Mobile home tab content — scrollable, no scaffold.
class MeterMobileHome extends StatefulWidget {
  const MeterMobileHome({super.key});

  @override
  State<MeterMobileHome> createState() => _MeterMobileHomeState();
}

class _MeterMobileHomeState extends State<MeterMobileHome>
    with AutomaticKeepAliveClientMixin {
  final Map<String, bool> _deviceStates = <String, bool>{
    'ev': true,
    'hvac': true,
    'fridge': true,
    'dryer': false,
    'washer': false,
  };

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;

    final previewDevices = kMockDevices
        .where((d) => d.id == 'ev' || d.id == 'dryer')
        .toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // ── Greeting header ──────────────────────────────────────────────
          Row(
            children: <Widget>[
              // Brand
              Row(
                children: <Widget>[
                  Icon(Icons.bolt_rounded, color: _kAmber, size: 22),
                  const SizedBox(width: 4),
                  const Text(
                    'Meter',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {},
                tooltip: 'Notifications',
              ),
              MagicAvatar(name: 'Martin G', size: MagicAvatarSize.sm),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Hello Martin! 👋',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            'Your home energy hub',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 20),

          // ── Gauge card ───────────────────────────────────────────────────
          const _GaugeCard(),
          const SizedBox(height: 14),

          // ── Stat cards row (auto-stacks on < 340dp so values never clip) ──
          SmartGrid(
            minItemWidth: 155,
            maxColumns: 2,
            spacing: 10,
            runSpacing: 10,
            sizing: SmartGridSizing.intrinsic,
            children: <Widget>[
              MagicStatCard(
                icon: Icons.bolt_rounded,
                label: 'Today',
                value: '${kTodayKwh.toStringAsFixed(1)} kWh',
                delta: '-12%',
                deltaTone: MagicTone.success,
                tone: MagicTone.warning,
              ),
              MagicStatCard(
                icon: Icons.attach_money_rounded,
                label: 'Est. Cost',
                value: '\$${kEstCostUsd.toStringAsFixed(2)}',
                delta: '-18%',
                deltaTone: MagicTone.success,
                tone: MagicTone.success,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Connected Devices ─────────────────────────────────────────────
          Row(
            children: <Widget>[
              Text(
                'Connected Devices',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {},
                child: const Text('See All'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...previewDevices.map(
            (d) => _DeviceListCard(
              device: d,
              onToggle: (v) => setState(() => _deviceStates[d.id] = v),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Mobile Usage tab ─────────────────────────────────────────────────────────

/// Mobile usage trend chart tab.
class MeterMobileUsage extends StatefulWidget {
  const MeterMobileUsage({super.key});

  @override
  State<MeterMobileUsage> createState() => _MeterMobileUsageState();
}

class _MeterMobileUsageState extends State<MeterMobileUsage>
    with AutomaticKeepAliveClientMixin {
  String _period = 'Today';

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Usage Trend',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
          ),
          const SizedBox(height: 16),
          MagicSegmentedControl<String>(
            segments: const <MagicSegment<String>>[
              MagicSegment(value: 'Today', label: 'Today'),
              MagicSegment(value: 'Week', label: 'Week'),
              MagicSegment(value: 'Month', label: 'Month'),
            ],
            selected: _period,
            onChanged: (v) => setState(() => _period = v),
            expand: true,
          ),
          const SizedBox(height: 20),
          // Area chart
          AdaptiveCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _ChartLegendDot(color: _kAmber, label: 'Consumption'),
                    const SizedBox(width: 16),
                    _ChartLegendDot(color: _kGreen, label: 'Solar'),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 160,
                  child: CustomPaint(
                    painter: _TrendPainter(
                      readings: kUsageTrend,
                      color: _kAmber,
                    ),
                    size: const Size.fromHeight(160),
                  ),
                ),
                const SizedBox(height: 8),
                // Hour labels
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    for (final h in <int>[0, 6, 12, 18, 23])
                      Text(
                        h == 0
                            ? '12am'
                            : h < 12
                                ? '${h}am'
                                : h == 12
                                    ? '12pm'
                                    : '${h - 12}pm',
                        style: TextStyle(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Stats breakdown
          Text(
            'Breakdown',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          ...kMockDevices
              .where((d) => d.pctOfTotal > 0)
              .map((d) => _BreakdownRow(device: d)),
        ],
      ),
    );
  }
}

class _ChartLegendDot extends StatelessWidget {
  const _ChartLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            )),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.device});

  final MeterDevice device;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 3,
            child: Text(
              device.name,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: device.pctOfTotal / 100,
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(_kAmber),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 32,
            child: Text(
              '${device.pctOfTotal}%',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Mobile Devices tab ───────────────────────────────────────────────────────

/// Mobile devices grid tab.
class MeterMobileDevices extends StatefulWidget {
  const MeterMobileDevices({super.key});

  @override
  State<MeterMobileDevices> createState() => _MeterMobileDevicesState();
}

class _MeterMobileDevicesState extends State<MeterMobileDevices>
    with AutomaticKeepAliveClientMixin {
  final Map<String, bool> _states = <String, bool>{
    'ev': true,
    'hvac': true,
    'fridge': true,
    'dryer': false,
    'washer': false,
  };

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Devices',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
          ),
          const SizedBox(height: 16),
          SmartGrid(
            minItemWidth: 150,
            maxColumns: 2,
            spacing: 10,
            runSpacing: 10,
            sizing: SmartGridSizing.intrinsic,
            children: kMockDevices
                .map(
                  (d) => _DeviceMiniCard(
                    device: d,
                    isOn: _states[d.id] ?? d.isOn,
                    onToggle: (v) => setState(() => _states[d.id] = v),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _DeviceMiniCard extends StatelessWidget {
  const _DeviceMiniCard({
    required this.device,
    required this.isOn,
    required this.onToggle,
  });

  final MeterDevice device;
  final bool isOn;
  final ValueChanged<bool> onToggle;

  static IconData _iconFor(String id) {
    switch (id) {
      case 'ev':
        return Icons.ev_station_rounded;
      case 'hvac':
        return Icons.ac_unit_rounded;
      case 'fridge':
        return Icons.kitchen_rounded;
      case 'dryer':
        return Icons.local_laundry_service_rounded;
      case 'washer':
        return Icons.local_laundry_service_rounded;
      default:
        return Icons.devices_other_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AdaptiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isOn
                      ? _kAmber.withAlpha(30)
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _iconFor(device.id),
                  color: isOn ? _kAmber : scheme.onSurfaceVariant,
                  size: 20,
                ),
              ),
              const Spacer(),
              Switch(
                value: isOn,
                onChanged: onToggle,
                activeTrackColor: _kAmber,
                activeThumbColor: Colors.white,
                inactiveTrackColor:
                    scheme.outlineVariant.withValues(alpha: 0.45),
                inactiveThumbColor: Colors.white,
                trackOutlineColor:
                    const WidgetStatePropertyAll<Color>(Colors.transparent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            device.name,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            isOn && device.powerKw > 0
                ? '${device.powerKw.toStringAsFixed(1)} kW'
                : 'Off',
            style: TextStyle(
              color: isOn ? _kAmber : scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Mobile Profile tab ───────────────────────────────────────────────────────

/// Mobile profile tab.
class MeterMobileProfile extends StatefulWidget {
  const MeterMobileProfile({
    super.key,
    this.isDark = false,
    this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<MeterMobileProfile> createState() => _MeterMobileProfileState();
}

class _MeterMobileProfileState extends State<MeterMobileProfile>
    with AutomaticKeepAliveClientMixin {
  bool _notifications = true;
  bool _autoSchedule = true;
  bool _peakAlert = true;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        children: <Widget>[
          const SizedBox(height: 8),
          // Avatar section
          AdaptiveCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: <Widget>[
                MagicAvatar(name: 'Martin G', size: MagicAvatarSize.lg),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Martin G.',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'martin@example.com',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Preferences',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
            textAlign: TextAlign.left,
          ),
          const SizedBox(height: 10),
          MagicSwitchTile(
            title: 'Notifications',
            subtitle: 'Receive energy alerts',
            icon: Icons.notifications_outlined,
            value: _notifications,
            onChanged: (v) => setState(() => _notifications = v),
          ),
          const SizedBox(height: 8),
          MagicSwitchTile(
            title: 'Dark Mode',
            subtitle: 'Use dark theme',
            icon: Icons.dark_mode_outlined,
            value: widget.isDark,
            onChanged: (_) => widget.onToggleTheme?.call(),
          ),
          const SizedBox(height: 8),
          MagicSwitchTile(
            title: 'Auto Schedule',
            subtitle: 'Smart device scheduling',
            icon: Icons.schedule_rounded,
            value: _autoSchedule,
            onChanged: (v) => setState(() => _autoSchedule = v),
          ),
          const SizedBox(height: 8),
          MagicSwitchTile(
            title: 'Peak Alert',
            subtitle: 'Alert on high usage peaks',
            icon: Icons.warning_amber_rounded,
            value: _peakAlert,
            onChanged: (v) => setState(() => _peakAlert = v),
          ),
        ],
      ),
    );
  }
}

// ─── Full Mobile Screen with bottom nav ──────────────────────────────────────

/// Full mobile screen with bottom navigation.
class MeterMobileScreen extends StatefulWidget {
  const MeterMobileScreen({
    super.key,
    this.isDark = false,
    this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<MeterMobileScreen> createState() => _MeterMobileScreenState();
}

class _MeterMobileScreenState extends State<MeterMobileScreen> {
  int _navIndex = 0;

  static const List<_NavItem> _items = <_NavItem>[
    _NavItem(icon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.bar_chart_rounded, label: 'Usage'),
    _NavItem(icon: Icons.devices_rounded, label: 'Devices'),
    _NavItem(icon: Icons.person_rounded, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const MeterMobileHome(key: PageStorageKey<String>('mobile-home')),
      const MeterMobileUsage(key: PageStorageKey<String>('mobile-usage')),
      const MeterMobileDevices(key: PageStorageKey<String>('mobile-devices')),
      MeterMobileProfile(
        key: const PageStorageKey<String>('mobile-profile'),
        isDark: widget.isDark,
        onToggleTheme: widget.onToggleTheme,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _navIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (i) => setState(() => _navIndex = i),
        destinations: _items
            .map(
              (item) => NavigationDestination(
                icon: Icon(item.icon),
                label: item.label,
              ),
            )
            .toList(),
      ),
    );
  }
}

@immutable
class _NavItem {
  const _NavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}
