import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Template 4: SaaS Analytics & CRM Console using `MagicDataTable`,
/// `MagicPagination`, `MagicTabs`, `MagicStatCard`, and `MagicToast`.
class SaasAnalyticsTemplate extends StatefulWidget {
  const SaasAnalyticsTemplate({super.key});

  @override
  State<SaasAnalyticsTemplate> createState() => _SaasAnalyticsTemplateState();
}

class _SaasAnalyticsTemplateState extends State<SaasAnalyticsTemplate> {
  int _nav = 0;
  int _tab = 0;
  int _page = 1;

  static const _rows =
      <({String id, String account, String mrr, String state})>[
    (id: 'AC-901', account: 'Acme Cloud', mrr: r'$4,200', state: 'Active'),
    (id: 'AC-902', account: 'Northstar AI', mrr: r'$2,850', state: 'Trial'),
    (id: 'AC-903', account: 'Helios Bio', mrr: r'$6,100', state: 'Active'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AdaptiveScaffold(
      selectedIndex: _nav,
      onSelectedIndexChange: (i) => setState(() => _nav = i),
      destinations: const <AdaptiveNavigationDestination>[
        AdaptiveNavigationDestination(
          icon: Icon(Icons.analytics_outlined),
          selectedIcon: Icon(Icons.analytics_rounded),
          label: 'Overview',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.people_outline_rounded),
          selectedIcon: Icon(Icons.people_rounded),
          label: 'Accounts',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings_rounded),
          label: 'Settings',
        ),
      ],
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: AdaptiveContainer(
            maxContentWidth: 1120,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                MagicPageHeader(
                  headline: Text(
                    'SaaS Revenue Console',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  actions: <Widget>[
                    MagicIconButton(
                      icon: Icons.download_rounded,
                      variant: MagicIconButtonVariant.outlined,
                      tooltip: 'Export CSV',
                      onPressed: () => MagicToast.show(
                        context,
                        message: 'Exported revenue snapshot',
                        tone: MagicTone.success,
                      ),
                    ),
                  ],
                ),
                const MagicGap(16),
                SmartGrid(
                  minItemWidth: 200,
                  spacing: 14,
                  runSpacing: 14,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: const <Widget>[
                    MagicStatCard(
                      icon: Icons.attach_money_rounded,
                      label: 'Monthly Recurring',
                      value: r'$13,150',
                      delta: '+18.2%',
                      deltaTone: MagicTone.success,
                    ),
                    MagicStatCard(
                      icon: Icons.group_add_rounded,
                      tone: MagicTone.accent,
                      label: 'Active Workspaces',
                      value: '142',
                      delta: '+9 this week',
                      deltaTone: MagicTone.info,
                    ),
                  ],
                ),
                const MagicGap(16),
                MagicTabs(
                  selectedIndex: _tab,
                  onSelected: (i) => setState(() => _tab = i),
                  tabs: const <MagicTabItem>[
                    MagicTabItem(label: 'All Accounts', badge: '3'),
                    MagicTabItem(label: 'Active', badge: '2'),
                    MagicTabItem(label: 'Trials', badge: '1'),
                  ],
                ),
                const MagicGap(12),
                MagicDataTable<
                    ({String id, String account, String mrr, String state})>(
                  columns: <MagicTableColumn<
                      ({
                        String id,
                        String account,
                        String mrr,
                        String state,
                      })>>[
                    MagicTableColumn(
                      label: 'ID',
                      cellBuilder: (r) => Text(r.id),
                    ),
                    MagicTableColumn(
                      label: 'Account',
                      cellBuilder: (r) => Text(r.account),
                    ),
                    MagicTableColumn(
                      label: 'Status',
                      cellBuilder: (r) => MagicBadge(
                        r.state,
                        tone: r.state == 'Active'
                            ? MagicTone.success
                            : MagicTone.warning,
                        dot: true,
                      ),
                    ),
                    MagicTableColumn(
                      label: 'MRR',
                      numeric: true,
                      cellBuilder: (r) => Text(r.mrr),
                    ),
                  ],
                  rows: _rows,
                ),
                const MagicGap(14),
                Center(
                  child: MagicPagination(
                    currentPage: _page,
                    totalPages: 4,
                    onPageChanged: (p) => setState(() => _page = p),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Template 5: Healthcare Clinic Booking App using `MagicDatePickerField`,
/// `MagicChip`, `MagicAvatar`, `MagicAccordion`, and `showMagicBottomSheet`.
class ClinicBookingTemplate extends StatefulWidget {
  const ClinicBookingTemplate({super.key});

  @override
  State<ClinicBookingTemplate> createState() => _ClinicBookingTemplateState();
}

class _ClinicBookingTemplateState extends State<ClinicBookingTemplate> {
  int _nav = 0;
  int _slot = 1;
  DateTime? _visitDate = DateTime(2026, 11, 28);

  static const _slots = <String>[
    '09:30 AM',
    '11:00 AM',
    '02:15 PM',
    '04:00 PM',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AdaptiveScaffold(
      selectedIndex: _nav,
      onSelectedIndexChange: (i) => setState(() => _nav = i),
      destinations: const <AdaptiveNavigationDestination>[
        AdaptiveNavigationDestination(
          icon: Icon(Icons.medical_services_outlined),
          selectedIcon: Icon(Icons.medical_services_rounded),
          label: 'Care',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.calendar_today_outlined),
          selectedIcon: Icon(Icons.calendar_today_rounded),
          label: 'Visits',
        ),
      ],
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: AdaptiveContainer(
            maxContentWidth: 920,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                MagicPageHeader(
                  headline: Text(
                    'Book Consultation',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  leading: const MagicAvatar(
                    name: 'Dr. Maya',
                    showStatus: true,
                  ),
                ),
                const MagicGap(16),
                AdaptiveCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      MagicDatePickerField(
                        label: 'Preferred Date',
                        value: _visitDate,
                        onChanged: (d) => setState(() => _visitDate = d),
                      ),
                      const MagicGap(14),
                      const MagicSectionHeader(title: 'Available Time Slots'),
                      const MagicGap(8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (var i = 0; i < _slots.length; i++)
                            MagicChip(
                              label: _slots[i],
                              selected: _slot == i,
                              onTap: () => setState(() => _slot = i),
                            ),
                        ],
                      ),
                      const MagicGap(18),
                      AdaptiveButton(
                        pill: true,
                        expand: true,
                        onPressed: () => showMagicBottomSheet<void>(
                          context,
                          title: 'Appointment Confirmed',
                          builder: (_) => const MagicStateView(
                            kind: MagicStateKind.success,
                            title: 'Booking Confirmed',
                            message:
                                'Dr. Maya will see you at your selected slot.',
                          ),
                        ),
                        child: const Text('Confirm Appointment'),
                      ),
                    ],
                  ),
                ),
                const MagicGap(16),
                const MagicAccordion(
                  title: 'Preparation Guidelines',
                  subtitle: 'Before your clinic visit',
                  child: Text('Bring a valid ID and your recent lab summary.'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Template 6: Learning & Course Hub App using `MagicCarousel`,
/// `MagicProgressBanner`, `MagicSegmentedControl`, and `MagicSwitchTile`.
class LearningHubTemplate extends StatefulWidget {
  const LearningHubTemplate({super.key});

  @override
  State<LearningHubTemplate> createState() => _LearningHubTemplateState();
}

class _LearningHubTemplateState extends State<LearningHubTemplate> {
  int _nav = 0;
  String _track = 'ui';
  bool _reminders = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AdaptiveScaffold(
      selectedIndex: _nav,
      onSelectedIndexChange: (i) => setState(() => _nav = i),
      destinations: const <AdaptiveNavigationDestination>[
        AdaptiveNavigationDestination(
          icon: Icon(Icons.school_outlined),
          selectedIcon: Icon(Icons.school_rounded),
          label: 'Learn',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.workspace_premium_outlined),
          selectedIcon: Icon(Icons.workspace_premium_rounded),
          label: 'Tracks',
        ),
      ],
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: AdaptiveContainer(
            maxContentWidth: 960,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                MagicPageHeader(
                  headline: Text(
                    'Flutter Academy',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  actions: const <Widget>[MagicAvatar(name: 'Sam Lee')],
                ),
                const MagicGap(14),
                const MagicProgressBanner(
                  icon: Icons.auto_stories_rounded,
                  message: 'Weekly Goal: 4 of 5 lessons completed',
                  progress: 0.8,
                ),
                const MagicGap(16),
                MagicSegmentedControl<String>(
                  expand: true,
                  selected: _track,
                  onChanged: (v) => setState(() => _track = v),
                  segments: const <MagicSegment<String>>[
                    MagicSegment<String>(value: 'ui', label: 'Adaptive UI'),
                    MagicSegment<String>(value: 'state', label: 'Architecture'),
                  ],
                ),
                const MagicGap(16),
                const MagicCarousel(
                  height: 188,
                  items: <Widget>[
                    MagicPromoBanner(
                      eyebrow: 'MODULE 1',
                      headline: 'Responsive Grids',
                      subtitle: 'Master SmartGrid & breakpoints',
                    ),
                    MagicPromoBanner(
                      eyebrow: 'MODULE 2',
                      headline: 'Fluid Type',
                      subtitle: 'Scale typography across viewports',
                    ),
                  ],
                ),
                const MagicGap(16),
                MagicSwitchTile(
                  icon: Icons.alarm_rounded,
                  title: 'Daily Study Reminder',
                  subtitle: 'Notify at 7:00 PM local time',
                  value: _reminders,
                  onChanged: (v) => setState(() => _reminders = v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
