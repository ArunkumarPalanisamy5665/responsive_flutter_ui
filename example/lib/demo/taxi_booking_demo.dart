import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Creates the Taxi Booking theme with warm amber primary accents and crisp
/// light/dark surfaces.
ThemeData taxiBookingTheme({
  Brightness brightness = Brightness.light,
  String? fontFamily = MagicTypographyTokens.defaultFontFamily,
}) {
  return MagicThemeFactory.createTheme(
    preset: MagicPreset.modern,
    brightness: brightness,
    seedColor: const Color(0xFFFFA826),
    secondarySeed: const Color(0xFF18181B),
    fontFamily: fontFamily,
  );
}

@immutable
class _RideOption {
  const _RideOption({
    required this.id,
    required this.label,
    required this.icon,
    required this.eta,
    required this.priceEstimate,
    required this.badgeColor,
  });

  final String id;
  final String label;
  final IconData icon;
  final String eta;
  final String priceEstimate;
  final Color badgeColor;
}

@immutable
class _TripActivity {
  const _TripActivity({
    required this.destination,
    required this.date,
    required this.fare,
    required this.rideType,
    required this.status,
    required this.tone,
  });

  final String destination;
  final String date;
  final String fare;
  final String rideType;
  final String status;
  final MagicTone tone;
}

/// Taxi Booking mobile UI built with `magic_adaptive_ui` components.
class TaxiBookingScreen extends StatefulWidget {
  const TaxiBookingScreen({
    super.key,
    this.isDark = false,
    this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<TaxiBookingScreen> createState() => _TaxiBookingScreenState();
}

class _TaxiBookingScreenState extends State<TaxiBookingScreen> {
  static const Color _kAmber = Color(0xFFFFA826);
  static const Color _kAmberDeep = Color(0xFFF59E0B);
  static const Color _kPromoBgLight = Color(0xFFFFF1D6);
  static const Color _kParcelBgLight = Color(0xFFEDEAF6);
  static const Color _kDarkNav = Color(0xFF141416);
  static const Color _kInk = Color(0xFF18181B);

  int _navIndex = 0;
  String _selectedRideId = 'basic';
  String _scheduleLabel = 'Now';
  String _destination = '';
  bool _notificationsEnabled = true;
  bool _cashlessAutoPay = true;

  static const List<_RideOption> _rideOptions = <_RideOption>[
    _RideOption(
      id: 'basic',
      label: 'Basic',
      icon: Icons.local_taxi_outlined,
      eta: '3 min',
      priceEstimate: '\$8 - \$12',
      badgeColor: _kAmber,
    ),
    _RideOption(
      id: 'suv',
      label: 'SUV',
      icon: Icons.directions_car_filled_outlined,
      eta: '5 min',
      priceEstimate: '\$14 - \$19',
      badgeColor: _kAmber,
    ),
    _RideOption(
      id: 'luxurious',
      label: 'Luxurious',
      icon: Icons.airport_shuttle_outlined,
      eta: '6 min',
      priceEstimate: '\$24 - \$32',
      badgeColor: _kAmber,
    ),
    _RideOption(
      id: 'bid',
      label: 'Bid for Taxi',
      icon: Icons.gavel_rounded,
      eta: '4 min',
      priceEstimate: 'Your price',
      badgeColor: _kAmber,
    ),
    _RideOption(
      id: 'pool',
      label: 'Taxi Pool',
      icon: Icons.groups_outlined,
      eta: '7 min',
      priceEstimate: '\$5 - \$8',
      badgeColor: _kAmber,
    ),
    _RideOption(
      id: 'driver',
      label: 'Personal\nDriver',
      icon: Icons.person_pin_outlined,
      eta: '10 min',
      priceEstimate: '\$20 / hr',
      badgeColor: _kAmber,
    ),
    _RideOption(
      id: 'later',
      label: 'Book\nfor later',
      icon: Icons.event_available_outlined,
      eta: 'Schedule',
      priceEstimate: 'Fixed fare',
      badgeColor: _kAmber,
    ),
    _RideOption(
      id: 'intercity',
      label: 'Intercity',
      icon: Icons.route_outlined,
      eta: '15 min',
      priceEstimate: 'From \$45',
      badgeColor: _kAmber,
    ),
  ];

  static const List<_TripActivity> _recentTrips = <_TripActivity>[
    _TripActivity(
      destination: 'Central Station Terminal 2',
      date: 'Today, 09:42 AM',
      fare: '\$14.50',
      rideType: 'Basic Taxi',
      status: 'Completed',
      tone: MagicTone.success,
    ),
    _TripActivity(
      destination: 'Skyline Tech Park, Block B',
      date: 'Yesterday, 06:15 PM',
      fare: '\$21.00',
      rideType: 'SUV',
      status: 'Completed',
      tone: MagicTone.success,
    ),
    _TripActivity(
      destination: 'Downtown Parcel Hub',
      date: 'Nov 28, 02:10 PM',
      fare: '\$9.80',
      rideType: 'Send Parcel',
      status: 'Delivered',
      tone: MagicTone.info,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? scheme.surface : const Color(0xFFFAFAFC),
      body: IndexedStack(
        index: _navIndex,
        children: <Widget>[
          _buildHomeTab(context),
          _buildServicesTab(context),
          _buildActivityTab(context),
          _buildAccountTab(context),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildHomeTab(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    return CustomScrollView(
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: _buildAmberHeader(context),
        ),
        SliverToBoxAdapter(
          child: AdaptiveContainer(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildPromoBanner(context, isDark),
                const MagicGap.vertical(20),
                MagicSectionHeader(
                  title: 'Book A Ride Now',
                  actionLabel: 'See All',
                  onAction: () => _openAllServicesSheet(context),
                ),
                const MagicGap.vertical(12),
                _buildRideOptionsGrid(context, isDark),
                const MagicGap.vertical(20),
                _buildSendParcelCard(context, isDark),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAmberHeader(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final topInset = MediaQuery.paddingOf(context).top;

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        // Warm amber top header background
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 46),
          decoration: const BoxDecoration(
            color: _kAmber,
          ),
          child: Row(
            children: <Widget>[
              // Left greeting: Hello, Emma
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  FluidText(
                    'Hello,',
                    role: FluidTextRole.bodySmall,
                    style: const TextStyle(
                      color: _kInk,
                      fontWeight: FontWeight.w500,
                      height: 1.1,
                    ),
                  ),
                  const MagicGap.vertical(2),
                  FluidText(
                    'Emma',
                    role: FluidTextRole.titleMedium,
                    style: const TextStyle(
                      color: _kInk,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
              // Center app title
              Expanded(
                child: Center(
                  child: FluidText(
                    'Taxi Booking',
                    role: FluidTextRole.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _kInk,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ),
              // Right profile avatar
              GestureDetector(
                onTap: () => setState(() => _navIndex = 3),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.7),
                      width: 1.5,
                    ),
                  ),
                  child: const MagicAvatar(
                    name: 'Emma Watson',
                    size: MagicAvatarSize.sm,
                    backgroundColor: Color(0xFFFFF3E0),
                    foregroundColor: _kInk,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Floating search bar straddling the bottom edge of the amber header
        Positioned(
          left: 16,
          right: 16,
          bottom: -22,
          child: AdaptiveCard(
            outlined: false,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            color: isDark ? scheme.surfaceContainerHigh : Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
            onTap: () => _openDestinationSheet(context),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.search_rounded,
                  color: scheme.onSurfaceVariant,
                  size: 22,
                ),
                const MagicGap.horizontal(10),
                Expanded(
                  child: FluidText(
                    _destination.isEmpty ? 'Where to?' : _destination,
                    role: FluidTextRole.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _destination.isEmpty
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface,
                      fontWeight: _destination.isEmpty
                          ? FontWeight.w500
                          : FontWeight.w600,
                    ),
                  ),
                ),
                const MagicGap.horizontal(8),
                InkWell(
                  onTap: () => _openScheduleSheet(context),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? scheme.surfaceContainerHighest
                          : const Color(0xFFF4F4F6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 15,
                          color: scheme.onSurface,
                        ),
                        const MagicGap.horizontal(6),
                        FluidText(
                          _scheduleLabel,
                          role: FluidTextRole.labelMedium,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w600,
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
        // Reserve space for the overhanging search bar
        const SizedBox(height: 120),
      ],
    );
  }

  Widget _buildPromoBanner(BuildContext context, bool isDark) {
    final scheme = Theme.of(context).colorScheme;
    final bgColor = isDark ? const Color(0xFF332612) : _kPromoBgLight;
    final inkColor = isDark ? Colors.white : _kInk;

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: AdaptiveCard(
        outlined: false,
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
        child: Row(
          children: <Widget>[
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      RotatedBox(
                        quarterTurns: 3,
                        child: Text(
                          'UPTO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: inkColor,
                          ),
                        ),
                      ),
                      const MagicGap.horizontal(2),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '20%',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              height: 0.95,
                              color: inkColor,
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 24),
                              child: Text(
                                'OFF*',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: inkColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const MagicGap.vertical(4),
                  FluidText(
                    'ON THE FIRST TRIP',
                    role: FluidTextRole.labelMedium,
                    style: TextStyle(
                      color: inkColor,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const MagicGap.vertical(10),
                  SizedBox(
                    height: 32,
                    child: AdaptiveButton(
                      pill: true,
                      backgroundColor: _kAmber,
                      foregroundColor: Colors.white,
                      onPressed: () => _openDestinationSheet(context),
                      child: const Text(
                        'BOOK NOW',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const MagicGap.horizontal(8),
            Expanded(
              flex: 6,
              child: SizedBox(
                height: 108,
                child: CustomPaint(
                  painter: _TaxiPromoIllustrationPainter(
                    accentColor: _kAmber,
                    darkColor: isDark ? scheme.surfaceContainerHighest : _kInk,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRideOptionsGrid(BuildContext context, bool isDark) {
    final scheme = Theme.of(context).colorScheme;

    return SmartGrid(
      minItemWidth: 74,
      maxColumns: 4,
      spacing: 12,
      runSpacing: 14,
      sizing: SmartGridSizing.intrinsic,
      children: _rideOptions.map((option) {
        final selected = option.id == _selectedRideId;
        return GestureDetector(
          onTap: () {
            setState(() => _selectedRideId = option.id);
            MagicToast.show(
              context,
              message:
                  '${option.label.replaceAll('\n', ' ')} selected • ${option.eta} (${option.priceEstimate})',
              tone: MagicTone.info,
              icon: option.icon,
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AdaptiveCard(
                outlined: true,
                color: selected
                    ? _kAmber.withValues(alpha: isDark ? 0.2 : 0.12)
                    : (isDark ? scheme.surfaceContainerHigh : Colors.white),
                borderSide: BorderSide(
                  color: selected
                      ? _kAmberDeep
                      : scheme.outlineVariant.withValues(alpha: 0.45),
                  width: selected ? 1.5 : 1,
                ),
                borderRadius: BorderRadius.circular(14),
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 12,
                ),
                child: Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      Icon(
                        option.icon,
                        size: 32,
                        color: isDark ? Colors.white : _kInk,
                      ),
                      Positioned(
                        right: -3,
                        bottom: -2,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _kAmber,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark ? scheme.surface : Colors.white,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const MagicGap.vertical(8),
              FluidText(
                option.label,
                role: FluidTextRole.labelMedium,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color:
                      selected ? (isDark ? _kAmber : _kInk) : scheme.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSendParcelCard(BuildContext context, bool isDark) {
    final scheme = Theme.of(context).colorScheme;
    final bgColor = isDark ? scheme.surfaceContainerHigh : _kParcelBgLight;

    return AdaptiveCard(
      outlined: false,
      color: bgColor,
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      onTap: () => _openParcelSheet(context),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                FluidText(
                  'Send Parcel',
                  role: FluidTextRole.titleMedium,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const MagicGap.vertical(6),
                FluidText(
                  'Send. Track. Deliver. Quick, safe and convenient parcel delivery at your fingertips.',
                  role: FluidTextRole.bodySmall,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                const MagicGap.vertical(12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    FluidText(
                      'Book Now',
                      role: FluidTextRole.labelLarge,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const MagicGap.horizontal(6),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: scheme.onSurface,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const MagicGap.horizontal(8),
          Expanded(
            flex: 4,
            child: SizedBox(
              height: 100,
              child: CustomPaint(
                painter: _ParcelIllustrationPainter(
                  accentColor: _kAmber,
                  primaryColor: const Color(0xFF4F46E5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesTab(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          MagicPageHeader(
            headline: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                FluidText(
                  'Ride & Delivery Services',
                  role: FluidTextRole.titleLarge,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                FluidText(
                  'Choose the right ride or parcel service for your trip',
                  role: FluidTextRole.bodySmall,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const MagicGap.vertical(16),
          ..._rideOptions.map((option) {
            final cleanName = option.label.replaceAll('\n', ' ');
            final isSelected = option.id == _selectedRideId;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AdaptiveCard(
                outlined: true,
                borderSide: BorderSide(
                  color: isSelected
                      ? _kAmberDeep
                      : scheme.outlineVariant.withValues(alpha: 0.5),
                ),
                onTap: () {
                  setState(() {
                    _selectedRideId = option.id;
                    _navIndex = 0;
                  });
                  MagicToast.show(
                    context,
                    message: 'Switched to $cleanName',
                    tone: MagicTone.success,
                  );
                },
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _kAmber.withValues(alpha: isDark ? 0.2 : 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(option.icon, color: _kInk),
                    ),
                    const MagicGap.horizontal(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          FluidText(
                            cleanName,
                            role: FluidTextRole.titleSmall,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          FluidText(
                            'ETA ${option.eta} • ${option.priceEstimate}',
                            role: FluidTextRole.bodySmall,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      const MagicBadge(
                        'Selected',
                        tone: MagicTone.warning,
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildActivityTab(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          MagicPageHeader(
            headline: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                FluidText(
                  'Your Activity',
                  role: FluidTextRole.titleLarge,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                FluidText(
                  'Recent rides and parcel deliveries',
                  role: FluidTextRole.bodySmall,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const MagicGap.vertical(14),
          Row(
            children: const <Widget>[
              Expanded(
                child: MagicStatCard(
                  label: 'Total Trips',
                  value: '24',
                  icon: Icons.local_taxi_rounded,
                  tone: MagicTone.warning,
                ),
              ),
              MagicGap.horizontal(12),
              Expanded(
                child: MagicStatCard(
                  label: 'Saved',
                  value: '\$42.50',
                  icon: Icons.savings_outlined,
                  tone: MagicTone.success,
                ),
              ),
            ],
          ),
          const MagicGap.vertical(16),
          ..._recentTrips.map((trip) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AdaptiveCard(
                outlined: true,
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: _kAmber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.location_on_outlined,
                        color: _kInk,
                      ),
                    ),
                    const MagicGap.horizontal(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          FluidText(
                            trip.destination,
                            role: FluidTextRole.titleSmall,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const MagicGap.vertical(2),
                          FluidText(
                            '${trip.date} • ${trip.rideType}',
                            role: FluidTextRole.bodySmall,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        FluidText(
                          trip.fare,
                          role: FluidTextRole.titleSmall,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const MagicGap.vertical(4),
                        MagicBadge(
                          trip.status,
                          tone: trip.tone,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAccountTab(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          AdaptiveCard(
            outlined: true,
            child: Row(
              children: <Widget>[
                const MagicAvatar(
                  name: 'Emma Watson',
                  size: MagicAvatarSize.lg,
                  showStatus: true,
                  backgroundColor: Color(0xFFFFF1D6),
                  foregroundColor: _kInk,
                ),
                const MagicGap.horizontal(14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      FluidText(
                        'Emma',
                        role: FluidTextRole.titleMedium,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      FluidText(
                        'emma.rider@example.com',
                        role: FluidTextRole.bodySmall,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const MagicBadge(
                  '4.95 ★',
                  tone: MagicTone.warning,
                ),
              ],
            ),
          ),
          const MagicGap.vertical(16),
          MagicSwitchTile(
            title: 'Ride Status Notifications',
            subtitle: 'Driver arrival and trip progress alerts',
            value: _notificationsEnabled,
            onChanged: (v) => setState(() => _notificationsEnabled = v),
          ),
          const MagicGap.vertical(10),
          MagicSwitchTile(
            title: 'Auto-pay with Saved Card',
            subtitle: 'Visa ending in 4242',
            value: _cashlessAutoPay,
            onChanged: (v) => setState(() => _cashlessAutoPay = v),
          ),
          if (widget.onToggleTheme != null) ...<Widget>[
            const MagicGap.vertical(10),
            MagicSwitchTile(
              title: 'Dark Mode',
              subtitle: 'Toggle light and dark appearance',
              value: widget.isDark,
              onChanged: (_) => widget.onToggleTheme?.call(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    const items = <({IconData icon, IconData activeIcon, String label})>[
      (
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Home'
      ),
      (
        icon: Icons.directions_car_outlined,
        activeIcon: Icons.directions_car_rounded,
        label: 'Services',
      ),
      (
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
        label: 'Activity',
      ),
      (
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: 'Account',
      ),
    ];

    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        color: _kDarkNav,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding:
          EdgeInsets.fromLTRB(8, 10, 8, bottomInset > 0 ? bottomInset : 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List<Widget>.generate(items.length, (index) {
          final item = items[index];
          final active = _navIndex == index;
          final color = active ? _kAmber : Colors.white.withValues(alpha: 0.48);

          return InkWell(
            onTap: () => setState(() => _navIndex = index),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    active ? item.activeIcon : item.icon,
                    color: color,
                    size: 24,
                  ),
                  const MagicGap.vertical(4),
                  Text(
                    item.label,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  void _openDestinationSheet(BuildContext context) {
    final controller = TextEditingController(text: _destination);
    const suggestions = <String>[
      'Airport Terminal 1',
      'Central Station',
      'Downtown Mall',
      'Skyline Tech Park',
    ];

    showMagicBottomSheet<void>(
      context,
      title: 'Where to?',
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              MagicSearchBar(
                controller: controller,
                hintText: 'Enter drop-off address',
                onSubmitted: (value) {
                  setState(() => _destination = value.trim());
                  Navigator.of(ctx).pop();
                },
              ),
              const MagicGap.vertical(14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: suggestions.map((place) {
                  return MagicChip(
                    label: place,
                    pill: true,
                    selected: _destination == place,
                    selectedColor: _kAmber,
                    selectedForegroundColor: _kInk,
                    onTap: () {
                      setState(() => _destination = place);
                      Navigator.of(ctx).pop();
                      MagicToast.show(
                        context,
                        message: 'Destination set to $place ($_scheduleLabel)',
                        tone: MagicTone.success,
                      );
                    },
                  );
                }).toList(),
              ),
              const MagicGap.vertical(16),
              AdaptiveButton(
                expand: true,
                pill: true,
                backgroundColor: _kAmber,
                foregroundColor: _kInk,
                onPressed: () {
                  final text = controller.text.trim();
                  if (text.isNotEmpty) {
                    setState(() => _destination = text);
                  }
                  Navigator.of(ctx).pop();
                },
                child: const Text('Confirm Destination'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openScheduleSheet(BuildContext context) {
    const slots = <String>['Now', 'In 15m', 'In 1 hr', 'Tomorrow'];

    showMagicBottomSheet<void>(
      context,
      title: 'Pickup Time',
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: slots.map((slot) {
              return MagicChip(
                label: slot,
                pill: true,
                selected: _scheduleLabel == slot,
                selectedColor: _kAmber,
                selectedForegroundColor: _kInk,
                onTap: () {
                  setState(() => _scheduleLabel = slot);
                  Navigator.of(ctx).pop();
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  void _openAllServicesSheet(BuildContext context) {
    setState(() => _navIndex = 1);
  }

  void _openParcelSheet(BuildContext context) {
    showMagicBottomSheet<void>(
      context,
      title: 'Send Parcel',
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FluidText(
                'Same-day doorstep pickup & live tracking.',
                role: FluidTextRole.bodyMedium,
              ),
              const MagicGap.vertical(14),
              AdaptiveButton(
                expand: true,
                pill: true,
                backgroundColor: _kAmber,
                foregroundColor: _kInk,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  MagicToast.show(
                    context,
                    message: 'Parcel courier request started!',
                    tone: MagicTone.success,
                  );
                },
                child: const Text('Request Courier Pickup'),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Vector-style taxi promo illustration (yellow cab + map pins).
class _TaxiPromoIllustrationPainter extends CustomPainter {
  _TaxiPromoIllustrationPainter({
    required this.accentColor,
    required this.darkColor,
  });

  final Color accentColor;
  final Color darkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Ground shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.56, h * 0.86),
        width: w * 0.78,
        height: 10,
      ),
      shadowPaint,
    );

    // Taxi body
    final carPaint = Paint()..color = const Color(0xFFFFD12A);
    final carRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.48, w * 0.78, h * 0.30),
      const Radius.circular(12),
    );
    canvas.drawRRect(carRect, carPaint);

    // Cabin roof
    final roofPath = Path()
      ..moveTo(w * 0.32, h * 0.48)
      ..lineTo(w * 0.42, h * 0.30)
      ..lineTo(w * 0.72, h * 0.30)
      ..lineTo(w * 0.82, h * 0.48)
      ..close();
    canvas.drawPath(roofPath, carPaint);

    // Taxi top sign
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.52, h * 0.23, w * 0.12, h * 0.07),
        const Radius.circular(3),
      ),
      Paint()..color = accentColor,
    );

    // Windows
    final windowPaint = Paint()..color = const Color(0xFFE0F2FE);
    final windowPath = Path()
      ..moveTo(w * 0.37, h * 0.46)
      ..lineTo(w * 0.44, h * 0.33)
      ..lineTo(w * 0.70, h * 0.33)
      ..lineTo(w * 0.77, h * 0.46)
      ..close();
    canvas.drawPath(windowPath, windowPaint);

    // Checkered taxi stripe
    final checkerPaint = Paint()..color = darkColor;
    for (int i = 0; i < 8; i++) {
      if (i.isEven) {
        canvas.drawRect(
          Rect.fromLTWH(w * (0.28 + i * 0.065), h * 0.62, w * 0.045, 4),
          checkerPaint,
        );
      }
    }

    // Wheels
    final wheelPaint = Paint()..color = darkColor;
    final hubPaint = Paint()..color = Colors.white;
    for (final cx in <double>[w * 0.32, w * 0.78]) {
      canvas.drawCircle(Offset(cx, h * 0.78), 11, wheelPaint);
      canvas.drawCircle(Offset(cx, h * 0.78), 5, hubPaint);
    }

    // Red map pin above taxi
    final pinPaint = Paint()..color = const Color(0xFFDC2626);
    canvas.drawCircle(Offset(w * 0.48, h * 0.14), 8, pinPaint);
    canvas.drawCircle(Offset(w * 0.48, h * 0.14), 3, hubPaint);

    final pinSmallPaint = Paint()..color = const Color(0xFFEF4444);
    canvas.drawCircle(Offset(w * 0.86, h * 0.26), 5, pinSmallPaint);
  }

  @override
  bool shouldRepaint(covariant _TaxiPromoIllustrationPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor ||
      oldDelegate.darkColor != darkColor;
}

/// Vector-style parcel delivery illustration.
class _ParcelIllustrationPainter extends CustomPainter {
  _ParcelIllustrationPainter({
    required this.accentColor,
    required this.primaryColor,
  });

  final Color accentColor;
  final Color primaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft backdrop circle
    canvas.drawCircle(
      Offset(w * 0.52, h * 0.55),
      w * 0.36,
      Paint()..color = Colors.white.withValues(alpha: 0.65),
    );

    // Parcel box
    final boxRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.26, h * 0.44, w * 0.46, h * 0.34),
      const Radius.circular(8),
    );
    canvas.drawRRect(boxRect, Paint()..color = const Color(0xFFF59E0B));

    // Box tape stripe
    canvas.drawRect(
      Rect.fromLTWH(w * 0.45, h * 0.44, w * 0.08, h * 0.34),
      Paint()..color = const Color(0xFFFDE68A),
    );

    // Courier badge/cap
    canvas.drawCircle(
      Offset(w * 0.68, h * 0.32),
      12,
      Paint()..color = primaryColor,
    );

    // Location pin
    canvas.drawCircle(
      Offset(w * 0.34, h * 0.24),
      9,
      Paint()..color = const Color(0xFFDC2626),
    );
    canvas.drawCircle(
      Offset(w * 0.34, h * 0.24),
      3.5,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _ParcelIllustrationPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor ||
      oldDelegate.primaryColor != primaryColor;
}
