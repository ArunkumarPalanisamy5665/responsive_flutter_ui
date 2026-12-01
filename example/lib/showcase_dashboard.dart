import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// A reference dashboard composed entirely from existing package widgets.
///
/// Nothing here is a new component: the layout is `AdaptiveContainer`,
/// `SmartGrid`, `SmartFlex`, `AdaptiveCard` and `FluidText`. The point is to
/// show that premium composition is a matter of applying the design system
/// consistently, not of adding decoration — and that one widget tree covers
/// phone, tablet and desktop without a device check anywhere in this file.
///
/// The content is deliberately generic so the showcase does not imply the
/// package is for any one industry.
class ShowcaseDashboard extends StatelessWidget {
  const ShowcaseDashboard({super.key});

  static const _metrics = <_Metric>[
    _Metric(
      'Total revenue',
      r'$48,260',
      '+12.4%',
      true,
      Icons.trending_up,
      MagicTone.success,
    ),
    _Metric(
      'Active users',
      '3,842',
      '+5.1%',
      true,
      Icons.people_outline,
      MagicTone.info,
    ),
    _Metric(
      'Conversion',
      '4.7%',
      '-0.3%',
      false,
      Icons.percent,
      MagicTone.warning,
    ),
    _Metric(
      'Avg. session',
      '6m 12s',
      '+48s',
      true,
      Icons.schedule,
      MagicTone.accent,
    ),
  ];

  static const _activity = <_Activity>[
    _Activity(
      'Workspace created',
      'Northwind migration',
      '2m ago',
      Icons.folder_outlined,
    ),
    _Activity(
      'Report exported',
      'Q3 performance summary',
      '18m ago',
      Icons.download_outlined,
    ),
    _Activity(
      'Member invited',
      'two seats added to Design',
      '1h ago',
      Icons.person_add_alt,
    ),
    _Activity(
      'Integration linked',
      'billing sync enabled',
      '3h ago',
      Icons.link,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.magicTokens;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(vertical: tokens.spaceLarge),
          child: AdaptiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const _PageHeader(),
                MagicGap.vertical(tokens.spaceLarge),

                // Four metrics that reflow 4 → 2 → 1 purely on available
                // width. No breakpoint is named here; SmartGrid derives the
                // column count from the space it is actually given, so this
                // behaves correctly inside a narrow browser window too.
                SmartGrid(
                  minItemWidth: 220,
                  spacing: tokens.spaceMedium,
                  runSpacing: tokens.spaceMedium,
                  sizing: SmartGridSizing.intrinsic,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: <Widget>[
                    for (final m in _metrics)
                      MagicStatCard(
                        icon: m.icon,
                        tone: m.tone,
                        label: m.label,
                        value: m.value,
                        delta: m.delta,
                        deltaTone:
                            m.positive ? MagicTone.success : MagicTone.danger,
                        onTap: () {},
                      ),
                  ],
                ),

                MagicGap.vertical(tokens.spaceLarge),

                // Two panels side by side on wide viewports, stacked on
                // narrow ones. SmartFlex drops the flex when it collapses,
                // so the inner content keeps its intrinsic height inside
                // this scroll view.
                SmartFlex(
                  gap: tokens.spaceMedium,
                  children: <Widget>[
                    SmartFlexItem(flex: 2, child: _ActivityPanel(_activity)),
                    const SmartFlexItem(child: _QuickActionsPanel()),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SmartFlex(
      gap: context.magicTokens.spaceMedium,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SmartFlexItem(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const FluidText('Overview', role: FluidTextRole.headlineMedium),
              const MagicGap.vertical(4),
              Text(
                'Performance across your workspace for the last 30 days.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        // Flex 2 rather than 1: at flex 1 the action slot is a quarter of the
        // row, which is narrower than the two buttons and forced them onto
        // separate lines on presets with a wider spacing rhythm.
        SmartFlexItem(
          flex: 2,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Filters'),
                ),
                FilledButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: const Text('Export'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivityPanel extends StatelessWidget {
  const _ActivityPanel(this.items);

  final List<_Activity> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return MagicPanel(
      title: 'Recent activity',
      subtitle: 'Across every workspace you can access',
      actionLabel: 'View all',
      onAction: () {},
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                CircleAvatar(
                  radius: 16,
                  backgroundColor: scheme.surfaceContainerHighest,
                  child: Icon(
                    items[i].icon,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AdaptiveText(
                        items[i].title,
                        maxLines: 1,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      AdaptiveText(
                        items[i].detail,
                        maxLines: 1,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  items[i].when,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickActionsPanel extends StatelessWidget {
  const _QuickActionsPanel();

  static const _actions = <(IconData, String, String)>[
    (Icons.add_circle_outline, 'New workspace', 'Start from a template'),
    (Icons.person_add_alt, 'Invite a member', 'Seats remaining: 4'),
    (Icons.description_outlined, 'Build a report', 'Six presets available'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MagicPanel(
          title: 'Queue',
          trailing: const MagicBadge(
            '2 waiting',
            tone: MagicTone.warning,
            dot: true,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const <Widget>[
              _QueueRow('Northwind import', 'Processing', MagicTone.info),
              Divider(height: 20),
              _QueueRow('Weekly digest', 'Queued', MagicTone.neutral),
            ],
          ),
        ),
        const SizedBox(height: 16),
        MagicPanel(
          title: 'Quick actions',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final (icon, label, hint) in _actions)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(icon, color: scheme.onSurfaceVariant),
                  title: AdaptiveText(label, maxLines: 1),
                  subtitle: AdaptiveText(hint, maxLines: 1),
                  trailing: const Icon(Icons.chevron_right, size: 18),
                  onTap: () {},
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const MagicPanel(
          title: 'Alerts',
          child: MagicEmptyState(
            compact: true,
            icon: Icons.check_circle_outline,
            title: 'Nothing needs attention',
            message: 'You are all caught up.',
          ),
        ),
      ],
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow(this.title, this.status, this.tone);

  final String title;
  final String status;
  final MagicTone tone;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: AdaptiveText(
            title,
            maxLines: 1,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        const SizedBox(width: 8),
        MagicBadge(status, tone: tone),
      ],
    );
  }
}

@immutable
class _Metric {
  const _Metric(
    this.label,
    this.value,
    this.delta,
    this.positive,
    this.icon,
    this.tone,
  );
  final String label;
  final String value;
  final String delta;
  final bool positive;
  final IconData icon;
  final MagicTone tone;
}

@immutable
class _Activity {
  const _Activity(this.title, this.detail, this.when, this.icon);
  final String title;
  final String detail;
  final String when;
  final IconData icon;
}
