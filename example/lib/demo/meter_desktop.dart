import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'meter_data.dart';

// ─── Palette ──────────────────────────────────────────────────────────────────

const Color _kAmber = Color(0xFFF97316);
const Color _kGreen = Color(0xFF22C55E);
const Color _kBlue = Color(0xFF3B82F6);
const Color _kDarkBg = Color(0xFF0F172A);
const Color _kDarkCard = Color(0xFF1E293B);

// ─── Sidebar nav model ────────────────────────────────────────────────────────

@immutable
class _SideNavItem {
  const _SideNavItem({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;
}

const List<_SideNavItem> _kNavItems = <_SideNavItem>[
  _SideNavItem(icon: Icons.dashboard_rounded, label: 'Dashboard'),
  _SideNavItem(icon: Icons.bar_chart_rounded, label: 'Analytics'),
  _SideNavItem(icon: Icons.devices_rounded, label: 'Devices'),
  _SideNavItem(icon: Icons.auto_mode_rounded, label: 'Automation'),
  _SideNavItem(icon: Icons.receipt_long_rounded, label: 'Bills'),
  _SideNavItem(icon: Icons.summarize_rounded, label: 'Reports'),
];

// ─── Sidebar ──────────────────────────────────────────────────────────────────

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.selectedIndex,
    required this.onSelect,
    required this.collapsed,
    required this.onToggleCollapse,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool collapsed;
  final VoidCallback onToggleCollapse;

  @override
  Widget build(BuildContext context) {
    final width = collapsed ? 72.0 : 220.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: width,
      color: _kDarkBg,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showLabels = !collapsed && constraints.maxWidth >= 150;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Brand row — fits cleanly in both collapsed (72px) & expanded (220px)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  showLabels ? 16 : 8,
                  20,
                  8,
                  20,
                ),
                child: showLabels
                    ? Row(
                        children: <Widget>[
                          const Icon(Icons.bolt_rounded,
                              color: _kAmber, size: 26),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Meter',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.chevron_left_rounded,
                              color: Colors.white38,
                              size: 20,
                            ),
                            onPressed: onToggleCollapse,
                            tooltip: 'Collapse',
                          ),
                        ],
                      )
                    : Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(Icons.bolt_rounded,
                                color: _kAmber, size: 26),
                            const SizedBox(height: 6),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(
                                width: 32,
                                height: 28,
                              ),
                              icon: const Icon(
                                Icons.chevron_right_rounded,
                                color: Colors.white54,
                                size: 18,
                              ),
                              onPressed: onToggleCollapse,
                              tooltip: 'Expand',
                            ),
                          ],
                        ),
                      ),
              ),
              // Nav items
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: _kNavItems.length,
                  itemBuilder: (context, i) {
                    final item = _kNavItems[i];
                    final isSelected = i == selectedIndex;

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _kAmber.withAlpha(30)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => onSelect(i),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: collapsed ? 16 : 12,
                                vertical: 10,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    item.icon,
                                    color:
                                        isSelected ? _kAmber : Colors.white54,
                                    size: 20,
                                  ),
                                  if (!collapsed) ...<Widget>[
                                    const SizedBox(width: 12),
                                    Text(
                                      item.label,
                                      style: TextStyle(
                                        color: isSelected
                                            ? _kAmber
                                            : Colors.white70,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Bottom user chip
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: collapsed
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: <Widget>[
                    const MagicAvatar(
                        name: 'Martin G', size: MagicAvatarSize.sm),
                    if (!collapsed) ...<Widget>[
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Martin G.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─── KPI card ─────────────────────────────────────────────────────────────────

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.delta,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? delta;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AdaptiveCard(
      padding: const EdgeInsets.all(20),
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
                  color: color.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              if (delta != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _kGreen.withAlpha(30),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    delta!,
                    style: const TextStyle(
                      color: _kGreen,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 24,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Energy flow visualization ────────────────────────────────────────────────

class _EnergyFlowPainter extends CustomPainter {
  const _EnergyFlowPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final nodeColor = isDark ? _kDarkCard : Colors.white;
    final arrowColor = _kAmber.withAlpha(200);
    final textColor = isDark ? Colors.white70 : const Color(0xFF0F172A);

    void drawNode(
      Offset center,
      String label,
      String value,
      Color accent,
      IconData icon,
    ) {
      const r = 46.0;
      // Shadow
      canvas.drawCircle(
        center + const Offset(0, 3),
        r,
        Paint()
          ..color = Colors.black.withAlpha(30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      // Fill
      canvas.drawCircle(center, r, Paint()..color = nodeColor);
      // Border
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = accent.withAlpha(100)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      // Label below
      final tp = TextPainter(
        text: TextSpan(
          text: '$label\n',
          style: TextStyle(
            color: textColor,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          children: <TextSpan>[
            TextSpan(
              text: value,
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 100);
      tp.paint(
        canvas,
        center + Offset(-tp.width / 2, r + 6),
      );
    }

    void drawArrow(Offset from, Offset to, String label) {
      final paint = Paint()
        ..color = arrowColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;

      final mid = Offset((from.dx + to.dx) / 2, (from.dy + to.dy) / 2);
      canvas.drawLine(from, to, paint);

      // Arrowhead
      final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
      const arrowSize = 10.0;
      final a1 = Offset(
        to.dx - arrowSize * math.cos(angle - 0.4),
        to.dy - arrowSize * math.sin(angle - 0.4),
      );
      final a2 = Offset(
        to.dx - arrowSize * math.cos(angle + 0.4),
        to.dy - arrowSize * math.sin(angle + 0.4),
      );
      canvas.drawPath(
        Path()
          ..moveTo(to.dx, to.dy)
          ..lineTo(a1.dx, a1.dy)
          ..lineTo(a2.dx, a2.dy)
          ..close(),
        Paint()..color = arrowColor,
      );

      // Label
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: arrowColor,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, mid + Offset(-tp.width / 2, -16));
    }

    // Node positions
    final grid = Offset(w * 0.15, h * 0.45);
    final home = Offset(w * 0.5, h * 0.4);
    final ev = Offset(w * 0.85, h * 0.3);
    final other = Offset(w * 0.85, h * 0.65);

    // Arrows
    drawArrow(
      grid + const Offset(46, 0),
      home - const Offset(46, 0),
      '0.3 kW',
    );
    drawArrow(
      home + const Offset(46, -10),
      ev - const Offset(46, 10),
      '5.7 kW',
    );
    drawArrow(
      home + const Offset(46, 10),
      other - const Offset(46, -10),
      '0.0 kW',
    );

    // Nodes
    drawNode(grid, 'Grid', '0.3 kW', _kBlue, Icons.power);
    drawNode(home, 'Home', '5.70 kW', _kAmber, Icons.home_rounded);
    drawNode(ev, 'EV Charger', '5.7 kW', _kBlue, Icons.ev_station_rounded);
    drawNode(other, 'Devices', '0.0 kW', _kGreen, Icons.devices_rounded);
  }

  @override
  bool shouldRepaint(_EnergyFlowPainter old) => old.isDark != isDark;
}

// ─── Donut chart ─────────────────────────────────────────────────────────────

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.segments});

  final List<MeterDonutSegment> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 8;
    const startAngle = -math.pi / 2;
    const full = math.pi * 2;
    const gap = 0.03;

    var current = startAngle;
    for (final seg in segments) {
      final sweep = full * seg.pct / 100 - gap;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        current,
        sweep,
        false,
        Paint()
          ..color = Color(seg.colorHex)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 24
          ..strokeCap = StrokeCap.round,
      );
      current += sweep + gap;
    }

    // Center text
    final tp = TextPainter(
      text: const TextSpan(
        text: '5.70\n',
        style: TextStyle(
          color: Color(0xFFF97316),
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        children: <TextSpan>[
          TextSpan(
            text: 'kW',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center + Offset(-tp.width / 2, -tp.height / 2));
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.segments != segments;
}

// ─── Desktop Screen ───────────────────────────────────────────────────────────

/// Full desktop layout with dark sidebar and main content area.
class MeterDesktopScreen extends StatefulWidget {
  const MeterDesktopScreen({
    super.key,
    this.isDark = false,
    this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<MeterDesktopScreen> createState() => _MeterDesktopScreenState();
}

class _MeterDesktopScreenState extends State<MeterDesktopScreen> {
  int _navIndex = 0;
  bool _sidebarCollapsed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    return Scaffold(
      body: Row(
        children: <Widget>[
          // ── Sidebar ─────────────────────────────────────────────────────
          _DesktopSidebar(
            selectedIndex: _navIndex,
            onSelect: (i) => setState(() => _navIndex = i),
            collapsed: _sidebarCollapsed,
            onToggleCollapse: () =>
                setState(() => _sidebarCollapsed = !_sidebarCollapsed),
          ),
          // ── Main area ────────────────────────────────────────────────────
          Expanded(
            child: IndexedStack(
              index: _navIndex,
              children: <Widget>[
                _DesktopDashboard(
                  key: const PageStorageKey<String>('desk-dash'),
                  isDark: isDark,
                  onToggleTheme: widget.onToggleTheme,
                ),
                _DesktopAnalytics(
                  key: const PageStorageKey<String>('desk-analytics'),
                  isDark: isDark,
                ),
                _DesktopDevices(
                  key: const PageStorageKey<String>('desk-devices'),
                  isDark: isDark,
                ),
                _DesktopAutomation(
                  key: const PageStorageKey<String>('desk-auto'),
                ),
                _DesktopBills(
                  key: const PageStorageKey<String>('desk-bills'),
                ),
                _DesktopReports(
                  key: const PageStorageKey<String>('desk-reports'),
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

class _DesktopDashboard extends StatefulWidget {
  const _DesktopDashboard({
    super.key,
    required this.isDark,
    this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<_DesktopDashboard> createState() => _DesktopDashboardState();
}

class _DesktopDashboardState extends State<_DesktopDashboard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: <Widget>[
        // ── Toolbar ──────────────────────────────────────────────────────
        Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: scheme.outlineVariant,
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: <Widget>[
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Home Energy Hub',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    'Real-time monitoring dashboard',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Date pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Mon, 30 Nov 2026',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                icon: Icon(
                  widget.isDark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
                onPressed: widget.onToggleTheme,
                tooltip: widget.isDark ? 'Light mode' : 'Dark mode',
              ),
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {},
                tooltip: 'Notifications',
              ),
              const SizedBox(width: 4),
              MagicAvatar(name: 'Martin G', size: MagicAvatarSize.sm),
            ],
          ),
        ),

        // ── Content ───────────────────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // KPI cards
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _KpiCard(
                        icon: Icons.bolt_rounded,
                        label: 'Live Usage',
                        value: '5.70 kW',
                        color: _kAmber,
                        subtitle: 'Grid: 0.3 kW · Solar: 0.0 kW',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _KpiCard(
                        icon: Icons.today_rounded,
                        label: "Today's Usage",
                        value: '34.6 kWh',
                        color: _kBlue,
                        delta: '-12%',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _KpiCard(
                        icon: Icons.attach_money_rounded,
                        label: 'Est. Cost',
                        value: '\$11.76',
                        color: _kGreen,
                        delta: '-18%',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _KpiCard(
                        icon: Icons.eco_rounded,
                        label: 'Efficiency',
                        value: '87%',
                        color: _kGreen,
                        subtitle: 'Above avg. by 12%',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Bottom row 60/40
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Energy Flow — 60%
                    Expanded(
                      flex: 60,
                      child: AdaptiveCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Energy Flow',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Live power distribution',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 260,
                              child: CustomPaint(
                                painter:
                                    _EnergyFlowPainter(isDark: widget.isDark),
                                size: const Size.fromHeight(260),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    // Donut — 40%
                    Expanded(
                      flex: 40,
                      child: AdaptiveCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Consumption by Device',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Share of total usage',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 180,
                              child: CustomPaint(
                                painter: _DonutPainter(
                                  segments: kDonutSegments,
                                ),
                                size: const Size.fromHeight(180),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Legend
                            ...kDonutSegments.map(
                              (s) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: <Widget>[
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: Color(s.colorHex),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        s.label,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${s.pct}%',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Analytics ─────────────────────────────────────────────────────────────────

class _DesktopAnalytics extends StatefulWidget {
  const _DesktopAnalytics({super.key, required this.isDark});

  final bool isDark;

  @override
  State<_DesktopAnalytics> createState() => _DesktopAnalyticsState();
}

class _DesktopAnalyticsState extends State<_DesktopAnalytics>
    with AutomaticKeepAliveClientMixin {
  String _period = 'today';

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Energy Analytics',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    'Hourly load profile, peak demand, and solar offset',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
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
                label: 'Peak Load',
                value: '7.40 kW',
                icon: Icons.bolt_rounded,
                tone: MagicTone.warning,
                delta: '18:00 PM',
                deltaTone: MagicTone.neutral,
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: MagicStatCard(
                label: 'Solar Offset',
                value: '41%',
                icon: Icons.wb_sunny_outlined,
                tone: MagicTone.success,
                delta: '+6.2%',
                deltaTone: MagicTone.success,
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: MagicStatCard(
                label: 'Off-Peak Share',
                value: '64%',
                icon: Icons.nightlight_outlined,
                tone: MagicTone.info,
                delta: '+4.0%',
                deltaTone: MagicTone.success,
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: MagicStatCard(
                label: 'Carbon Saved',
                value: '14.2 kg',
                icon: Icons.eco_outlined,
                tone: MagicTone.success,
                delta: 'Today',
                deltaTone: MagicTone.neutral,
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
              Text(
                'Hourly Consumption vs Solar Generation',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              MagicDataTable<MeterReading>(
                columns: <MagicTableColumn<MeterReading>>[
                  MagicTableColumn<MeterReading>(
                    label: 'Hour',
                    cellBuilder: (r) => Text(
                      '${r.hour.toString().padLeft(2, '0')}:00',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  MagicTableColumn<MeterReading>(
                    label: 'Consumption',
                    numeric: true,
                    cellBuilder: (r) => Text('${r.kw.toStringAsFixed(1)} kW'),
                  ),
                  MagicTableColumn<MeterReading>(
                    label: 'Est. Solar Offset',
                    numeric: true,
                    cellBuilder: (r) =>
                        Text('${(r.kw * 0.35).toStringAsFixed(1)} kW'),
                  ),
                  MagicTableColumn<MeterReading>(
                    label: 'Load Tier',
                    numeric: true,
                    cellBuilder: (r) => MagicBadge(
                      r.kw >= 5.0 ? 'Peak' : 'Normal',
                      tone: r.kw >= 5.0 ? MagicTone.warning : MagicTone.success,
                    ),
                  ),
                ],
                rows: kUsageTrend.take(6).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Devices ───────────────────────────────────────────────────────────────────

class _DesktopDevices extends StatefulWidget {
  const _DesktopDevices({super.key, required this.isDark});

  final bool isDark;

  @override
  State<_DesktopDevices> createState() => _DesktopDevicesState();
}

class _DesktopDevicesState extends State<_DesktopDevices>
    with AutomaticKeepAliveClientMixin {
  late final Map<String, bool> _states = <String, bool>{
    for (final d in kMockDevices) d.id: d.isOn,
  };

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        Text(
          'Connected Devices',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        Text(
          'Real-time circuit loads and remote power controls',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        SmartGrid(
          minItemWidth: 230,
          spacing: 14,
          runSpacing: 14,
          sizing: SmartGridSizing.intrinsic,
          children: kMockDevices.map((d) {
            final isOn = _states[d.id] ?? d.isOn;
            return AdaptiveCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.electrical_services_rounded,
                        color: isOn ? _kAmber : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          d.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Switch(
                        value: isOn,
                        activeTrackColor: _kAmber,
                        activeThumbColor: Colors.white,
                        inactiveTrackColor:
                            scheme.outlineVariant.withValues(alpha: 0.45),
                        inactiveThumbColor: Colors.white,
                        trackOutlineColor: const WidgetStatePropertyAll<Color>(
                            Colors.transparent),
                        onChanged: (v) => setState(() => _states[d.id] = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${d.pctOfTotal}% of household load',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Text(
                        isOn ? '${d.powerKw.toStringAsFixed(1)} kW' : '0.0 kW',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      MagicBadge(
                        isOn ? (d.statusLabel ?? 'Active') : 'Standby',
                        tone: isOn ? MagicTone.success : MagicTone.neutral,
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ── Automation ────────────────────────────────────────────────────────────────

class _DesktopAutomation extends StatefulWidget {
  const _DesktopAutomation({super.key});

  @override
  State<_DesktopAutomation> createState() => _DesktopAutomationState();
}

class _DesktopAutomationState extends State<_DesktopAutomation>
    with AutomaticKeepAliveClientMixin {
  bool _offPeakEv = true;
  bool _solarSurplus = true;
  bool _hvacEco = false;
  bool _peakAlert = true;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        Text(
          'Smart Automation',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        Text(
          'Automated schedules to cut peak-hour tariffs',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        MagicSwitchTile(
          title: 'Off-Peak EV Charging',
          subtitle: 'Charge garage EV only between 11:00 PM and 6:00 AM',
          value: _offPeakEv,
          onChanged: (v) => setState(() => _offPeakEv = v),
        ),
        const SizedBox(height: 12),
        MagicSwitchTile(
          title: 'Solar Surplus Diversion',
          subtitle: 'Route excess solar above 2.5 kW to water heater & EV',
          value: _solarSurplus,
          onChanged: (v) => setState(() => _solarSurplus = v),
        ),
        const SizedBox(height: 12),
        MagicSwitchTile(
          title: 'HVAC Peak Shaving',
          subtitle: 'Raise thermostat by 2°C during peak grid pricing',
          value: _hvacEco,
          onChanged: (v) => setState(() => _hvacEco = v),
        ),
        const SizedBox(height: 12),
        MagicSwitchTile(
          title: 'High Load Threshold Alert',
          subtitle: 'Notify when whole-home draw exceeds 8.0 kW',
          value: _peakAlert,
          onChanged: (v) => setState(() => _peakAlert = v),
        ),
      ],
    );
  }
}

// ── Bills ─────────────────────────────────────────────────────────────────────

class _DesktopBills extends StatelessWidget {
  const _DesktopBills({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    const bills = <({String cycle, String kwh, String amount, String status})>[
      (
        cycle: 'Jun 2026 (Current)',
        kwh: '342.4 kWh',
        amount: '\$108.40',
        status: 'In Progress'
      ),
      (cycle: 'May 2026', kwh: '618.0 kWh', amount: '\$184.20', status: 'Paid'),
      (cycle: 'Apr 2026', kwh: '590.5 kWh', amount: '\$176.90', status: 'Paid'),
      (cycle: 'Mar 2026', kwh: '645.2 kWh', amount: '\$192.10', status: 'Paid'),
    ];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        Text(
          'Billing & Tariffs',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        Text(
          'Time-of-Use plan • \$0.28/kWh off-peak • \$0.42/kWh peak',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        Row(
          children: const <Widget>[
            Expanded(
              child: MagicStatCard(
                label: 'Estimated Bill',
                value: '\$108.40',
                icon: Icons.receipt_long_rounded,
                tone: MagicTone.warning,
                delta: '-14% vs May',
                deltaTone: MagicTone.success,
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: MagicStatCard(
                label: 'Cycle Usage',
                value: '342.4 kWh',
                icon: Icons.electric_meter_outlined,
                tone: MagicTone.info,
                delta: 'Day 18 of 30',
                deltaTone: MagicTone.neutral,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AdaptiveCard(
          padding: const EdgeInsets.all(20),
          child: MagicDataTable<
              ({String cycle, String kwh, String amount, String status})>(
            columns: <MagicTableColumn<
                ({String cycle, String kwh, String amount, String status})>>[
              MagicTableColumn(
                label: 'Billing Cycle',
                cellBuilder: (b) => Text(
                  b.cycle,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              MagicTableColumn(
                label: 'Energy Used',
                numeric: true,
                cellBuilder: (b) => Text(b.kwh),
              ),
              MagicTableColumn(
                label: 'Amount',
                numeric: true,
                cellBuilder: (b) => Text(
                  b.amount,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              MagicTableColumn(
                label: 'Status',
                cellBuilder: (b) => MagicBadge(
                  b.status,
                  tone: b.status == 'Paid'
                      ? MagicTone.success
                      : MagicTone.warning,
                ),
              ),
            ],
            rows: bills,
          ),
        ),
      ],
    );
  }
}

// ── Reports ───────────────────────────────────────────────────────────────────

class _DesktopReports extends StatelessWidget {
  const _DesktopReports({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    const reports = <({String title, String subtitle, String tag})>[
      (
        title: 'Monthly Energy Audit — May 2026',
        subtitle: '618.0 kWh total • 87% efficiency score',
        tag: 'PDF • 1.2 MB',
      ),
      (
        title: 'EV Charging Cost Breakdown',
        subtitle: 'Garage charger tariff & off-peak savings',
        tag: 'CSV • 420 KB',
      ),
      (
        title: 'Solar & Grid Carbon Report Q2',
        subtitle: '382 kg CO2 offset compared to grid baseline',
        tag: 'PDF • 2.1 MB',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        Text(
          'Energy Reports',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        Text(
          'Downloadable audits and tariff summaries',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        ...reports.map(
          (r) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AdaptiveCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _kAmber.withAlpha(24),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child:
                        const Icon(Icons.description_outlined, color: _kAmber),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          r.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          r.subtitle,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  MagicBadge(r.tag, tone: MagicTone.neutral),
                  const SizedBox(width: 12),
                  AdaptiveButton(
                    pill: true,
                    backgroundColor: _kAmber,
                    foregroundColor: Colors.white,
                    onPressed: () {
                      MagicToast.show(
                        context,
                        message: 'Exported ${r.title}',
                        tone: MagicTone.success,
                      );
                    },
                    child: const Text('Export'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
