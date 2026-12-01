import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Creates the EV Charger Energy Hub theme inspired by modern EV telemetry apps,
/// with deep obsidian dark surfaces, crisp light surfaces, and teal/indigo accents.
ThemeData evChargerTheme({
  Brightness brightness = Brightness.light,
  String? fontFamily = MagicTypographyTokens.defaultFontFamily,
}) {
  return MagicThemeFactory.createTheme(
    preset: MagicPreset.premiumSaaS,
    brightness: brightness,
    seedColor: const Color(0xFF00BFA5),
    secondarySeed: const Color(0xFF6344F5),
    fontFamily: fontFamily,
  );
}

@immutable
class _ChargerUnit {
  const _ChargerUnit({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.status,
    required this.tone,
    required this.edgeColor,
    required this.icon,
    required this.batteryPct,
    required this.powerKw,
    required this.isCharging,
  });

  final String id;
  final String name;
  final String subtitle;
  final String status;
  final MagicTone tone;
  final Color edgeColor;
  final IconData icon;
  final int batteryPct;
  final String powerKw;
  final bool isCharging;
}

@immutable
class _ChargingSession {
  const _ChargingSession({
    required this.id,
    required this.station,
    required this.energy,
    required this.duration,
    required this.cost,
    required this.status,
    required this.tone,
  });

  final String id;
  final String station;
  final String energy;
  final String duration;
  final String cost;
  final String status;
  final MagicTone tone;
}

/// EV Charger & Home Energy Hub demo built with `magic_adaptive_ui` components.
class EvChargerStationScreen extends StatefulWidget {
  const EvChargerStationScreen({
    super.key,
    this.isDark = false,
    this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<EvChargerStationScreen> createState() => _EvChargerStationScreenState();
}

class _EvChargerStationScreenState extends State<EvChargerStationScreen> {
  int _navIndex = 0;
  int _selectedVehicle = 1;
  String _statsPeriod = 'week';
  double _targetSoc = 80;
  bool _autoStopAtTarget = true;
  bool _offPeakSmartCharge = true;
  bool _pushAlerts = true;

  static const Color _kPurple = Color(0xFF6344F5);
  static const Color _kTeal = Color(0xFF00BFA5);
  static const Color _kAmber = Color(0xFFF59E0B);

  static const List<_ChargerUnit> _units = <_ChargerUnit>[
    _ChargerUnit(
      id: 'EV-01',
      name: 'Tesla',
      subtitle: 'Model Y',
      status: 'Charging',
      tone: MagicTone.success,
      edgeColor: _kPurple,
      icon: Icons.electric_car_rounded,
      batteryPct: 46,
      powerKw: '5.7 kW',
      isCharging: true,
    ),
    _ChargerUnit(
      id: 'EV-02',
      name: 'Chevy',
      subtitle: 'Bolt',
      status: 'Unplugged',
      tone: MagicTone.neutral,
      edgeColor: Color(0xFFA78BFA),
      icon: Icons.directions_car_rounded,
      batteryPct: 87,
      powerKw: '5.7 kW',
      isCharging: false,
    ),
    _ChargerUnit(
      id: 'EV-03',
      name: 'EV Charger',
      subtitle: 'Garage',
      status: 'Charging',
      tone: MagicTone.success,
      edgeColor: Color(0xFFEF4444),
      icon: Icons.ev_station_rounded,
      batteryPct: 78,
      powerKw: '24 A',
      isCharging: true,
    ),
  ];

  static const List<_ChargingSession> _sessions = <_ChargingSession>[
    _ChargingSession(
      id: 'SES-9042',
      station: 'Garage Wallbox (5.7 kW)',
      energy: '46.8 kWh',
      duration: '8h 12m',
      cost: r'$7.49',
      status: 'Completed',
      tone: MagicTone.success,
    ),
    _ChargingSession(
      id: 'SES-9039',
      station: 'VoltGrid SuperHub',
      energy: '31.2 kWh',
      duration: '19 min',
      cost: r'$11.86',
      status: 'Completed',
      tone: MagicTone.success,
    ),
    _ChargingSession(
      id: 'SES-9031',
      station: 'Harbor Plaza DC',
      energy: '18.5 kWh',
      duration: '14 min',
      cost: r'$6.29',
      status: 'Stopped',
      tone: MagicTone.neutral,
    ),
  ];

  static const List<({String day, double home, double other})> _chartBars =
      <({String day, double home, double other})>[
    (day: 'Mo, 17', home: 0.42, other: 0.18),
    (day: 'Tu, 18', home: 0.30, other: 0.25),
    (day: 'We, 19', home: 0.50, other: 0.24),
    (day: 'Th, 20', home: 0.28, other: 0.14),
    (day: 'Fr, 21', home: 0.46, other: 0.22),
    (day: 'Sa, 22', home: 0.18, other: 0.0),
    (day: 'Su, 23', home: 0.38, other: 0.44),
  ];

  void _openUnitSheet(_ChargerUnit unit) {
    showMagicBottomSheet<void>(
      context,
      title: '${unit.name} • ${unit.subtitle}',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                MagicBadge(unit.status, tone: unit.tone, dot: true),
                const SizedBox(width: 8),
                MagicBadge('${unit.batteryPct}% SOC', tone: MagicTone.info),
                const Spacer(),
                Text(
                  unit.powerKw,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            MagicSlider(
              label: 'Charge Limit',
              value: _targetSoc,
              min: 50,
              max: 100,
              divisions: 10,
              valueFormatter: (v) => '${v.round()}%',
              onChanged: (v) {
                setSheetState(() => _targetSoc = v);
                setState(() => _targetSoc = v);
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: AdaptiveButton(
                    variant: MagicButtonVariant.outline,
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AdaptiveButton(
                    variant: unit.isCharging
                        ? MagicButtonVariant.destructive
                        : MagicButtonVariant.primary,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      MagicToast.show(
                        context,
                        message: unit.isCharging
                            ? 'Paused charging on ${unit.name}'
                            : 'Started charging ${unit.name} to ${_targetSoc.round()}%',
                        tone: unit.isCharging
                            ? MagicTone.warning
                            : MagicTone.success,
                      );
                    },
                    child:
                        Text(unit.isCharging ? 'Stop Charge' : 'Start Charge'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.magicTokens;

    return AdaptiveScaffold(
      selectedIndex: _navIndex,
      onSelectedIndexChange: (i) => setState(() => _navIndex = i),
      appBar: AppBar(
        title: const Text('Your Home Energy Hub'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: MagicIconButton(
              icon: Icons.power_outlined,
              variant: MagicIconButtonVariant.outlined,
              size: MagicIconButtonSize.sm,
              tooltip: 'Smart Splitter',
              onPressed: () => MagicToast.show(
                context,
                message: 'Smart Splitter online • 5,700 W load balanced',
                tone: MagicTone.success,
              ),
            ),
          ),
          if (widget.onToggleTheme != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: MagicIconButton(
                icon: widget.isDark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                variant: MagicIconButtonVariant.outlined,
                size: MagicIconButtonSize.sm,
                tooltip: 'Toggle theme',
                onPressed: widget.onToggleTheme,
              ),
            ),
        ],
      ),
      destinations: const <AdaptiveNavigationDestination>[
        AdaptiveNavigationDestination(
          label: 'Energy Hub',
          icon: Icon(Icons.bolt_outlined),
          selectedIcon: Icon(Icons.bolt_rounded),
        ),
        AdaptiveNavigationDestination(
          label: 'Charge Stats',
          icon: Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart_rounded),
        ),
        AdaptiveNavigationDestination(
          label: 'Settings',
          icon: Icon(Icons.tune_outlined),
          selectedIcon: Icon(Icons.tune_rounded),
        ),
      ],
      body: AdaptiveContainer(
        maxContentWidth: 920,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(tokens.spaceMedium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (_navIndex == 0) ...<Widget>[
                // Smart Splitter Hero Card
                AdaptiveCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: _kPurple.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.bolt_rounded,
                              size: 14,
                              color: _kPurple,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Smart Splitter',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          const MagicBadge(
                            'Live',
                            tone: MagicTone.success,
                            dot: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '5,700 W',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _SplitterNode(
                              title: 'Dryer',
                              subtitle: 'Laundry Room',
                              power: '0 kW',
                              amps: '0 A',
                              icon: Icons.local_laundry_service_outlined,
                              active: false,
                            ),
                          ),
                          Container(
                            width: 36,
                            height: 36,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHigh,
                              borderRadius:
                                  BorderRadius.circular(tokens.radiusMedium),
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            child: Icon(
                              Icons.swap_horiz_rounded,
                              size: 18,
                              color: scheme.primary,
                            ),
                          ),
                          const Expanded(
                            child: _SplitterNode(
                              title: 'EV Charger',
                              subtitle: 'Garage',
                              power: '5.7 kW',
                              amps: '24 A',
                              icon: Icons.ev_station_rounded,
                              active: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: tokens.spaceMedium),
                for (var i = 0; i < _units.length; i++) ...<Widget>[
                  AdaptiveCard(
                    accentEdgeColor: _units[i].edgeColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    onTap: () => _openUnitSheet(_units[i]),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: _units[i].edgeColor.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _units[i].icon,
                            size: 18,
                            color: _units[i].edgeColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Text(
                                    _units[i].name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(width: 8),
                                  MagicBadge(
                                    _units[i].status,
                                    tone: _units[i].tone,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _units[i].subtitle,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.battery_charging_full_rounded,
                                  size: 14,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${_units[i].batteryPct}%',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _units[i].powerKw,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                  if (i < _units.length - 1) const SizedBox(height: 10),
                ],
              ] else if (_navIndex == 1) ...<Widget>[
                // Charge Stats View
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _VehicleChipCard(
                        title: 'Home',
                        subtitle: 'San Diego, CA',
                        icon: Icons.home_rounded,
                        selected: _selectedVehicle == 0,
                        accent: _kTeal,
                        onTap: () => setState(() => _selectedVehicle = 0),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _VehicleChipCard(
                        title: 'Tesla',
                        subtitle: 'Model Y',
                        icon: Icons.electric_car_rounded,
                        selected: _selectedVehicle == 1,
                        accent: _kPurple,
                        onTap: () => setState(() => _selectedVehicle = 1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _VehicleChipCard(
                        title: 'Chevy',
                        subtitle: 'Bolt',
                        icon: Icons.directions_car_rounded,
                        selected: _selectedVehicle == 2,
                        accent: _kPurple,
                        onTap: () => setState(() => _selectedVehicle = 2),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: tokens.spaceMedium),
                MagicSegmentedControl<String>(
                  expand: true,
                  selected: _statsPeriod,
                  onChanged: (v) => setState(() => _statsPeriod = v),
                  segments: const <MagicSegment<String>>[
                    MagicSegment<String>(value: 'week', label: 'Week'),
                    MagicSegment<String>(value: 'month', label: 'Month'),
                    MagicSegment<String>(value: 'year', label: 'Year'),
                  ],
                ),
                SizedBox(height: tokens.spaceMedium),
                AdaptiveCard(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    children: <Widget>[
                      Text(
                        'Total Charged',
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '385 kWh',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: tokens.spaceMedium),
                AdaptiveCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SizedBox(
                        height: 150,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: <Widget>[
                            for (final bar in _chartBars)
                              Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: <Widget>[
                                  Container(
                                    width: 7,
                                    height: 110 * bar.other,
                                    decoration: const BoxDecoration(
                                      color: _kAmber,
                                      borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(4),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 7,
                                    height: 110 * bar.home,
                                    decoration: BoxDecoration(
                                      color: _kTeal,
                                      borderRadius: BorderRadius.vertical(
                                        top: bar.other == 0
                                            ? const Radius.circular(4)
                                            : Radius.zero,
                                        bottom: const Radius.circular(4),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    bar.day,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                          fontSize: 10,
                                        ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          _LegendDot(color: _kTeal, label: 'Home 70%'),
                          const SizedBox(width: 24),
                          _LegendDot(color: _kAmber, label: 'Other 30%'),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: tokens.spaceMedium),
                MagicDataTable<_ChargingSession>(
                  columns: <MagicTableColumn<_ChargingSession>>[
                    MagicTableColumn<_ChargingSession>(
                      label: 'Session',
                      cellBuilder: (r) => Text(
                        r.id,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    MagicTableColumn<_ChargingSession>(
                      label: 'Station',
                      cellBuilder: (r) => Text(r.station),
                    ),
                    MagicTableColumn<_ChargingSession>(
                      label: 'Energy',
                      numeric: true,
                      cellBuilder: (r) => Text(r.energy),
                    ),
                    MagicTableColumn<_ChargingSession>(
                      label: 'Cost',
                      numeric: true,
                      cellBuilder: (r) => Text(
                        r.cost,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    MagicTableColumn<_ChargingSession>(
                      label: 'Status',
                      cellBuilder: (r) => MagicBadge(r.status, tone: r.tone),
                    ),
                  ],
                  rows: _sessions,
                ),
              ] else ...<Widget>[
                MagicSwitchTile(
                  icon: Icons.battery_saver_rounded,
                  title: 'Auto-stop at ${_targetSoc.round()}%',
                  subtitle: 'Protects long-term lithium battery health',
                  value: _autoStopAtTarget,
                  onChanged: (v) => setState(() => _autoStopAtTarget = v),
                ),
                const SizedBox(height: 10),
                MagicSwitchTile(
                  icon: Icons.nights_stay_rounded,
                  title: 'Off-peak smart charging',
                  subtitle: 'Prefer lower utility rates after 11:00 PM',
                  value: _offPeakSmartCharge,
                  onChanged: (v) => setState(() => _offPeakSmartCharge = v),
                ),
                const SizedBox(height: 10),
                MagicSwitchTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Session completion alerts',
                  subtitle:
                      'Notify when charge reaches target or idle fee nears',
                  value: _pushAlerts,
                  onChanged: (v) => setState(() => _pushAlerts = v),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SplitterNode extends StatelessWidget {
  const _SplitterNode({
    required this.title,
    required this.subtitle,
    required this.power,
    required this.amps,
    required this.icon,
    required this.active,
  });

  final String title;
  final String subtitle;
  final String power;
  final String amps;
  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active
              ? scheme.primary.withValues(alpha: 0.4)
              : scheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                icon,
                size: 16,
                color: active ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                power,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                amps,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VehicleChipCard extends StatelessWidget {
  const _VehicleChipCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AdaptiveCard(
      onTap: onTap,
      outlined: !selected,
      color: selected ? accent : scheme.surfaceContainerLowest,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: selected ? Colors.white : scheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
          ),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.85)
                      : scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Icon(
              icon,
              size: 24,
              color: selected ? Colors.white : scheme.onSurfaceVariant,
            ),
          ),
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
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
