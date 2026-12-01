// ignore_for_file: constant_identifier_names

/// Pure data models and mock data for the Meter Home Energy Hub demo.
/// No Flutter imports — only dart:core types.
library;

// ─── KPI constants ────────────────────────────────────────────────────────────

const double kLiveUsageKw = 5.70;
const double kTodayKwh = 34.6;
const double kEstCostUsd = 11.76;
const int kEfficiencyPct = 87;
const double kGridKw = 0.3;
const double kSolarKw = 0.0;

// ─── Models ───────────────────────────────────────────────────────────────────

/// A smart home device with current power draw.
class MeterDevice {
  const MeterDevice({
    required this.id,
    required this.name,
    required this.icon,
    required this.powerKw,
    required this.isOn,
    required this.pctOfTotal,
    this.statusLabel,
    this.batteryPct,
  });

  final String id;
  final String name;

  /// Unicode / simple label used as icon fallback; real icon supplied from
  /// the device's caller using IconData from material.
  final String icon;
  final double powerKw;
  final bool isOn;

  /// Share of total household consumption (0–100).
  final int pctOfTotal;

  /// E.g. "Charging", "Running", "Standby".
  final String? statusLabel;

  /// Battery SOC 0–100 for EV, null otherwise.
  final int? batteryPct;
}

/// One hourly reading in a 24-hour usage trend.
class MeterReading {
  const MeterReading({required this.hour, required this.kw});

  /// 0–23.
  final int hour;
  final double kw;
}

/// Aggregate statistics shown in KPI cards.
class MeterStats {
  const MeterStats({
    required this.liveKw,
    required this.todayKwh,
    required this.estCostUsd,
    required this.efficiencyPct,
    required this.gridKw,
    required this.solarKw,
  });

  final double liveKw;
  final double todayKwh;
  final double estCostUsd;
  final int efficiencyPct;
  final double gridKw;
  final double solarKw;
}

/// A donut-chart segment for the consumption-by-device breakdown.
class MeterDonutSegment {
  const MeterDonutSegment({
    required this.label,
    required this.pct,
    required this.colorHex,
  });

  final String label;
  final int pct;
  final int colorHex;
}

// ─── Mock data ────────────────────────────────────────────────────────────────

const MeterStats kMockStats = MeterStats(
  liveKw: kLiveUsageKw,
  todayKwh: kTodayKwh,
  estCostUsd: kEstCostUsd,
  efficiencyPct: kEfficiencyPct,
  gridKw: kGridKw,
  solarKw: kSolarKw,
);

const List<MeterDevice> kMockDevices = <MeterDevice>[
  MeterDevice(
    id: 'ev',
    name: 'EV Charger',
    icon: '⚡',
    powerKw: 5.7,
    isOn: true,
    pctOfTotal: 72,
    statusLabel: 'Charging',
    batteryPct: 68,
  ),
  MeterDevice(
    id: 'hvac',
    name: 'HVAC',
    icon: '❄️',
    powerKw: 1.2,
    isOn: true,
    pctOfTotal: 15,
    statusLabel: 'Running',
  ),
  MeterDevice(
    id: 'fridge',
    name: 'Refrigerator',
    icon: '🧊',
    powerKw: 0.8,
    isOn: true,
    pctOfTotal: 10,
    statusLabel: 'Running',
  ),
  MeterDevice(
    id: 'dryer',
    name: 'Dryer',
    icon: '👕',
    powerKw: 0.0,
    isOn: false,
    pctOfTotal: 0,
    statusLabel: 'Standby',
  ),
  MeterDevice(
    id: 'washer',
    name: 'Washing Machine',
    icon: '🫧',
    powerKw: 0.0,
    isOn: false,
    pctOfTotal: 3,
    statusLabel: 'Standby',
  ),
];

/// 24 hourly readings with morning and evening peaks.
const List<MeterReading> kUsageTrend = <MeterReading>[
  MeterReading(hour: 0, kw: 2.1),
  MeterReading(hour: 1, kw: 1.8),
  MeterReading(hour: 2, kw: 1.6),
  MeterReading(hour: 3, kw: 1.5),
  MeterReading(hour: 4, kw: 1.7),
  MeterReading(hour: 5, kw: 2.4),
  MeterReading(hour: 6, kw: 3.8),
  MeterReading(hour: 7, kw: 5.2),
  MeterReading(hour: 8, kw: 6.1),
  MeterReading(hour: 9, kw: 5.6),
  MeterReading(hour: 10, kw: 4.3),
  MeterReading(hour: 11, kw: 3.9),
  MeterReading(hour: 12, kw: 4.1),
  MeterReading(hour: 13, kw: 3.7),
  MeterReading(hour: 14, kw: 3.5),
  MeterReading(hour: 15, kw: 4.0),
  MeterReading(hour: 16, kw: 4.8),
  MeterReading(hour: 17, kw: 6.4),
  MeterReading(hour: 18, kw: 7.8),
  MeterReading(hour: 19, kw: 7.2),
  MeterReading(hour: 20, kw: 6.5),
  MeterReading(hour: 21, kw: 5.7),
  MeterReading(hour: 22, kw: 4.2),
  MeterReading(hour: 23, kw: 2.9),
];

/// Donut segments matching device breakdown.
const List<MeterDonutSegment> kDonutSegments = <MeterDonutSegment>[
  MeterDonutSegment(label: 'EV Charger', pct: 72, colorHex: 0xFF3B82F6),
  MeterDonutSegment(label: 'HVAC', pct: 15, colorHex: 0xFFF97316),
  MeterDonutSegment(label: 'Refrigerator', pct: 10, colorHex: 0xFF22C55E),
  MeterDonutSegment(label: 'Washer', pct: 3, colorHex: 0xFFFBBF24),
];
