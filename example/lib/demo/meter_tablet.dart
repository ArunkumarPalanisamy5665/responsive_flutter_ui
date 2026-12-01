import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'meter_data.dart';

// ─── Palette ──────────────────────────────────────────────────────────────────

const Color _kAmber = Color(0xFFF97316);
const Color _kGreen = Color(0xFF22C55E);

// ─── Area chart painter ───────────────────────────────────────────────────────

class _TabletTrendPainter extends CustomPainter {
  const _TabletTrendPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final readings = kUsageTrend;
    if (readings.isEmpty) return;
    final maxKw = readings.map((r) => r.kw).reduce(math.max);
    final step = size.width / (readings.length - 1);

    Offset point(int i) {
      final x = i * step;
      final y = size.height - (readings[i].kw / maxKw) * size.height * 0.9;
      return Offset(x, y);
    }

    // Green secondary
    final greenReadings = readings
        .map((r) => MeterReading(hour: r.hour, kw: r.kw * 0.1))
        .toList();

    void drawArea(List<MeterReading> data, Color color) {
      final p = Path()..moveTo(0, size.height);
      p.lineTo(0, size.height - (data[0].kw / maxKw) * size.height * 0.9);
      for (int i = 0; i < data.length - 1; i++) {
        final p0x = i * step;
        final p0y = size.height - (data[i].kw / maxKw) * size.height * 0.9;
        final p1x = (i + 1) * step;
        final p1y =
            size.height - (data[i + 1].kw / maxKw) * size.height * 0.9;
        final cp1 = Offset((p0x + p1x) / 2, p0y);
        final cp2 = Offset((p0x + p1x) / 2, p1y);
        p.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p1x, p1y);
      }
      p
        ..lineTo(size.width, size.height)
        ..close();

      canvas.drawPath(
        p,
        Paint()
          ..shader = LinearGradient(
            colors: <Color>[color.withAlpha(80), color.withAlpha(0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
      );

      final stroke = Path()
        ..moveTo(0, size.height - (data[0].kw / maxKw) * size.height * 0.9);
      for (int i = 0; i < data.length - 1; i++) {
        final p0x = i * step;
        final p0y = size.height - (data[i].kw / maxKw) * size.height * 0.9;
        final p1x = (i + 1) * step;
        final p1y =
            size.height - (data[i + 1].kw / maxKw) * size.height * 0.9;
        stroke.cubicTo(
          (p0x + p1x) / 2,
          p0y,
          (p0x + p1x) / 2,
          p1y,
          p1x,
          p1y,
        );
      }
      canvas.drawPath(
        stroke,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }

    drawArea(readings, _kAmber);
    drawArea(greenReadings, _kGreen);

    // Current marker
    final curIdx = 21; // 9 PM
    final curPt = point(curIdx);
    canvas.drawCircle(
      curPt,
      5,
      Paint()..color = _kAmber,
    );
    canvas.drawCircle(
      curPt,
      3,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_TabletTrendPainter old) => false;
}

// ─── Home image placeholder ───────────────────────────────────────────────────

class _HomeImagePlaceholder extends StatelessWidget {
  const _HomeImagePlaceholder({this.height = 340});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF1E3A5F), Color(0xFF0F172A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: <Widget>[
          // House silhouette painted
          Positioned.fill(
            child: CustomPaint(painter: _HousePainter()),
          ),
          Positioned(
            bottom: 16,
            left: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: const <Widget>[
                Text(
                  'Martin\'s Home',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  '123 Energy Ave',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HousePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withAlpha(20)
      ..style = PaintingStyle.fill;

    final cx = size.width * 0.5;
    final baseline = size.height * 0.85;
    final w = size.width * 0.3;
    final h = size.height * 0.4;

    // Body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w / 2, baseline - h, w, h),
        const Radius.circular(4),
      ),
      paint,
    );

    // Roof
    final roof = Path()
      ..moveTo(cx - w / 2 - 10, baseline - h)
      ..lineTo(cx, baseline - h - size.height * 0.18)
      ..lineTo(cx + w / 2 + 10, baseline - h)
      ..close();
    canvas.drawPath(
      roof,
      Paint()
        ..color = Colors.white.withAlpha(30)
        ..style = PaintingStyle.fill,
    );

    // Windows
    final winPaint = Paint()
      ..color = _kAmber.withAlpha(160)
      ..style = PaintingStyle.fill;
    for (int i = 0; i < 2; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            cx - w / 2 + 10 + i * (w / 2 - 5),
            baseline - h + 12,
            w / 4,
            h * 0.3,
          ),
          const Radius.circular(2),
        ),
        winPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_HousePainter old) => false;
}

// ─── Device mini card ─────────────────────────────────────────────────────────

class _TabletDeviceCard extends StatelessWidget {
  const _TabletDeviceCard({
    required this.device,
    this.isOn,
    this.onToggle,
  });

  final MeterDevice device;
  final bool? isOn;
  final ValueChanged<bool>? onToggle;

  static IconData _iconFor(String id) {
    switch (id) {
      case 'ev':
        return Icons.ev_station_rounded;
      case 'hvac':
        return Icons.ac_unit_rounded;
      case 'fridge':
        return Icons.kitchen_rounded;
      case 'dryer':
      case 'washer':
        return Icons.local_laundry_service_rounded;
      default:
        return Icons.devices_other_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = isOn ?? device.isOn;

    return AdaptiveCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: active
                      ? _kAmber.withAlpha(30)
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _iconFor(device.id),
                  color: active ? _kAmber : scheme.onSurfaceVariant,
                  size: 18,
                ),
              ),
              const Spacer(),
              if (onToggle != null)
                Transform.scale(
                  scale: 0.78,
                  child: Switch(
                    value: active,
                    onChanged: onToggle,
                    activeTrackColor: _kAmber,
                    activeThumbColor: Colors.white,
                    inactiveTrackColor:
                        scheme.outlineVariant.withValues(alpha: 0.45),
                    inactiveThumbColor: Colors.white,
                    trackOutlineColor:
                        const WidgetStatePropertyAll<Color>(Colors.transparent),
                  ),
                )
              else
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? _kGreen : scheme.onSurfaceVariant,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            device.name,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Row(
            children: <Widget>[
              Text(
                active && device.powerKw > 0
                    ? '${device.powerKw.toStringAsFixed(1)} kW'
                    : 'Standby',
                style: TextStyle(
                  color: active ? _kAmber : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                '${active ? device.pctOfTotal : 0}%',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: active ? (device.pctOfTotal / 100.0).clamp(0.04, 1.0) : 0.0,
              minHeight: 5,
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(
                active ? _kAmber : scheme.outlineVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tablet Screen ────────────────────────────────────────────────────────────

/// Full tablet layout with NavigationRail + main content.
class MeterTabletScreen extends StatefulWidget {
  const MeterTabletScreen({
    super.key,
    this.isDark = false,
    this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<MeterTabletScreen> createState() => _MeterTabletScreenState();
}

class _MeterTabletScreenState extends State<MeterTabletScreen> {
  int _navIndex = 0;

  static const List<NavigationRailDestination> _railDestinations =
      <NavigationRailDestination>[
    NavigationRailDestination(
      icon: Icon(Icons.home_rounded),
      label: Text('Home'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.bar_chart_rounded),
      label: Text('Usage'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.devices_rounded),
      label: Text('Devices'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.person_rounded),
      label: Text('Profile'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: <Widget>[
          // ── Rail ────────────────────────────────────────────────────────
          NavigationRail(
            selectedIndex: _navIndex,
            onDestinationSelected: (i) => setState(() => _navIndex = i),
            destinations: _railDestinations,
            labelType: NavigationRailLabelType.selected,
            minWidth: 72,
            indicatorColor: _kAmber.withAlpha(30),
            selectedIconTheme: const IconThemeData(color: _kAmber),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: IconButton(
                    tooltip: widget.isDark ? 'Light mode' : 'Dark mode',
                    icon: Icon(
                      widget.isDark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                    ),
                    onPressed: widget.onToggleTheme,
                  ),
                ),
              ),
            ),
          ),
          const VerticalDivider(width: 1, thickness: 1),
          // ── Main content ────────────────────────────────────────────────
          Expanded(
            child: IndexedStack(
              index: _navIndex,
              children: <Widget>[
                const _TabletDashboard(
                  key: PageStorageKey<String>('tablet-dash'),
                ),
                const _TabletUsage(
                  key: PageStorageKey<String>('tablet-usage'),
                ),
                const _TabletDevices(
                  key: PageStorageKey<String>('tablet-devices'),
                ),
                _TabletProfile(
                  key: const PageStorageKey<String>('tablet-profile'),
                  isDark: widget.isDark,
                  onToggleTheme: widget.onToggleTheme,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Dashboard ─────────────────────────────────────────────────────────────────

class _TabletDashboard extends StatefulWidget {
  const _TabletDashboard({super.key});

  @override
  State<_TabletDashboard> createState() => _TabletDashboardState();
}

class _TabletDashboardState extends State<_TabletDashboard>
    with AutomaticKeepAliveClientMixin {
  late final Map<String, bool> _deviceStates = <String, bool>{
    for (final d in kMockDevices) d.id: d.isOn,
  };

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;
    final isWideTablet = MediaQuery.sizeOf(context).width >= 780;

    final homeCard = const _HomeImagePlaceholder(height: 360);
    final trendAndDevices = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AdaptiveCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    'Usage Trend',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const Spacer(),
                  const _LegendDot(color: _kAmber, label: 'Consumption'),
                  const SizedBox(width: 12),
                  const _LegendDot(color: _kGreen, label: 'Generation'),
                ],
              ),
              const SizedBox(height: 16),
              const SizedBox(
                height: 150,
                width: double.infinity,
                child: CustomPaint(painter: _TabletTrendPainter()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Top Devices',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        SmartGrid(
          minItemWidth: 130,
          maxColumns: 4,
          spacing: 10,
          runSpacing: 10,
          sizing: SmartGridSizing.intrinsic,
          children: kMockDevices.take(4).map((d) {
            final on = _deviceStates[d.id] ?? d.isOn;
            return _TabletDeviceCard(
              device: d,
              isOn: on,
              onToggle: (v) => setState(() => _deviceStates[d.id] = v),
            );
          }).toList(),
        ),
      ],
    );

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Header row + KPI cards (stacks cleanly on narrow tablet widths)
          LayoutBuilder(
            builder: (context, constraints) {
              final titleBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Your Home Energy Hub',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Monitor, control and optimize your energy usage',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
              );

              if (constraints.maxWidth < 740) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    titleBlock,
                    const SizedBox(height: 16),
                    Row(
                      children: const <Widget>[
                        Expanded(
                          child: MagicStatCard(
                            icon: Icons.bolt_rounded,
                            label: 'Live Usage',
                            value: '5.70 kW',
                            tone: MagicTone.warning,
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: MagicStatCard(
                            icon: Icons.today_rounded,
                            label: 'Today',
                            value: '34.6 kWh',
                            delta: '-12%',
                            deltaTone: MagicTone.success,
                            tone: MagicTone.info,
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: MagicStatCard(
                            icon: Icons.attach_money_rounded,
                            label: 'Est. Cost',
                            value: '\$11.76',
                            delta: '-18%',
                            deltaTone: MagicTone.success,
                            tone: MagicTone.success,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(child: titleBlock),
                  const SizedBox(width: 16),
                  const SizedBox(
                    width: 145,
                    child: MagicStatCard(
                      icon: Icons.bolt_rounded,
                      label: 'Live Usage',
                      value: '5.70 kW',
                      tone: MagicTone.warning,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const SizedBox(
                    width: 145,
                    child: MagicStatCard(
                      icon: Icons.today_rounded,
                      label: 'Today',
                      value: '34.6 kWh',
                      delta: '-12%',
                      deltaTone: MagicTone.success,
                      tone: MagicTone.info,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const SizedBox(
                    width: 145,
                    child: MagicStatCard(
                      icon: Icons.attach_money_rounded,
                      label: 'Est. Cost',
                      value: '\$11.76',
                      delta: '-18%',
                      deltaTone: MagicTone.success,
                      tone: MagicTone.success,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),

          // Split-view body on landscape/wide tablet, stacked on narrow portrait
          if (isWideTablet)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(flex: 4, child: homeCard),
                const SizedBox(width: 20),
                Expanded(flex: 6, child: trendAndDevices),
              ],
            )
          else ...<Widget>[
            const _HomeImagePlaceholder(height: 200),
            const SizedBox(height: 20),
            trendAndDevices,
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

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
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

// ── Usage ─────────────────────────────────────────────────────────────────────

class _TabletUsage extends StatefulWidget {
  const _TabletUsage({super.key});

  @override
  State<_TabletUsage> createState() => _TabletUsageState();
}

class _TabletUsageState extends State<_TabletUsage>
    with AutomaticKeepAliveClientMixin {
  String _period = 'today';

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Usage & Analytics',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'Consumption vs solar generation across the day',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              MagicSegmentedControl<String>(
                segments: const <MagicSegment<String>>[
                  MagicSegment(value: 'today', label: 'Today'),
                  MagicSegment(value: 'week', label: 'Week'),
                  MagicSegment(value: 'month', label: 'Month'),
                ],
                selected: _period,
                onChanged: (v) => setState(() => _period = v),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: const <Widget>[
              Expanded(
                child: MagicStatCard(
                  label: 'Today Total',
                  value: '34.6 kWh',
                  icon: Icons.eco_rounded,
                  tone: MagicTone.success,
                  delta: '-12%',
                  deltaTone: MagicTone.success,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: MagicStatCard(
                  label: 'Peak Demand',
                  value: '7.40 kW',
                  icon: Icons.bolt_rounded,
                  tone: MagicTone.warning,
                  delta: '18:00',
                  deltaTone: MagicTone.neutral,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: MagicStatCard(
                  label: 'Est. Cost',
                  value: '\$11.76',
                  icon: Icons.attach_money_rounded,
                  tone: MagicTone.warning,
                  delta: '-18%',
                  deltaTone: MagicTone.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AdaptiveCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      'Usage Trend ($_period)',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    const _LegendDot(color: _kAmber, label: 'Consumption'),
                    const SizedBox(width: 14),
                    const _LegendDot(
                        color: Color(0xFF7C3AED), label: 'Generation'),
                  ],
                ),
                const SizedBox(height: 16),
                const SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: CustomPaint(painter: _TabletTrendPainter()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AdaptiveCard(
            padding: const EdgeInsets.all(20),
            child: MagicDonutChart(
              size: 160,
              centerLabel: '5.70 kW',
              centerSubLabel: 'Total',
              segments: kDonutSegments
                  .map(
                    (s) => MagicDonutSegment(
                      label: s.label,
                      value: s.pct / 100.0,
                      color: Color(s.colorHex),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Devices ───────────────────────────────────────────────────────────────────

class _TabletDevices extends StatefulWidget {
  const _TabletDevices({super.key});

  @override
  State<_TabletDevices> createState() => _TabletDevicesState();
}

class _TabletDevicesState extends State<_TabletDevices>
    with AutomaticKeepAliveClientMixin {
  late final Map<String, bool> _deviceStates = <String, bool>{
    for (final d in kMockDevices) d.id: d.isOn,
  };

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'All Devices',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 20),
          SmartGrid(
            minItemWidth: 180,
            spacing: 14,
            runSpacing: 14,
            sizing: SmartGridSizing.intrinsic,
            children: kMockDevices.map((d) {
              final on = _deviceStates[d.id] ?? d.isOn;
              return _TabletDeviceCard(
                device: d,
                isOn: on,
                onToggle: (v) => setState(() => _deviceStates[d.id] = v),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ── Profile ───────────────────────────────────────────────────────────────────

class _TabletProfile extends StatefulWidget {
  const _TabletProfile({
    super.key,
    this.isDark = false,
    this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<_TabletProfile> createState() => _TabletProfileState();
}

class _TabletProfileState extends State<_TabletProfile>
    with AutomaticKeepAliveClientMixin {
  bool _smartCharge = true;
  bool _peakAlerts = true;
  bool _solarExport = false;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Home & Account',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 20),
          AdaptiveCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: <Widget>[
                const MagicAvatar(
                  name: 'Martin G',
                  size: MagicAvatarSize.lg,
                  showStatus: true,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Martin',
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '240V Smart Panel • San Francisco, CA',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const MagicBadge('Efficiency 87%', tone: MagicTone.success),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MagicSwitchTile(
            title: 'Off-Peak EV Smart Charging',
            subtitle: 'Automatically schedule garage EV charger after 11:00 PM',
            value: _smartCharge,
            onChanged: (v) => setState(() => _smartCharge = v),
          ),
          const SizedBox(height: 10),
          MagicSwitchTile(
            title: 'Peak Load Alerts',
            subtitle: 'Push alert when live draw exceeds 7.5 kW',
            value: _peakAlerts,
            onChanged: (v) => setState(() => _peakAlerts = v),
          ),
          const SizedBox(height: 10),
          MagicSwitchTile(
            title: 'Dark Mode',
            subtitle: 'Switch between light and dark theme',
            icon: Icons.dark_mode_outlined,
            value: widget.isDark,
            onChanged: (_) => widget.onToggleTheme?.call(),
          ),
          const SizedBox(height: 10),
          MagicSwitchTile(
            title: 'Solar Surplus Grid Export',
            subtitle: 'Sell unused daytime generation back to utility grid',
            value: _solarExport,
            onChanged: (v) => setState(() => _solarExport = v),
          ),
        ],
      ),
    );
  }
}
