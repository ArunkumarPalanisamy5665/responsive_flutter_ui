import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Interactive gallery showcasing every component in `magic_adaptive_ui`
/// with live controls, variants, and usage snippets.
class MagicComponentGallery extends StatefulWidget {
  const MagicComponentGallery({super.key});

  @override
  State<MagicComponentGallery> createState() => _MagicComponentGalleryState();
}

class _MagicComponentGalleryState extends State<MagicComponentGallery> {
  String _segment = 'day';
  int _tabIndex = 0;
  int _page = 2;
  int _qty = 2;
  double _slider = 65;
  bool _notifications = true;
  String? _role = 'architect';
  DateTime? _date = DateTime(2026, 11, 25);
  double _knobRadius = 16;
  bool _knobOutlined = true;
  String _deviceFrame = 'phone';

  @override
  Widget build(BuildContext context) {
    final tokens = context.magicTokens;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(vertical: tokens.spaceMedium),
      child: AdaptiveContainer(
        maxContentWidth: 1120,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const MagicSectionHeader(
              title: 'Interactive Knobs & Device Preview',
            ),
            const MagicGap(10),
            AdaptiveCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  MagicSegmentedControl<String>(
                    selected: _deviceFrame,
                    onChanged: (v) => setState(() => _deviceFrame = v),
                    segments: const <MagicSegment<String>>[
                      MagicSegment<String>(value: 'phone', label: 'Phone'),
                      MagicSegment<String>(value: 'tablet', label: 'Tablet'),
                      MagicSegment<String>(value: 'desktop', label: 'Desktop'),
                    ],
                  ),
                  const MagicGap(12),
                  MagicSlider(
                    label: 'Card Radius Knob',
                    value: _knobRadius,
                    min: 4,
                    max: 28,
                    onChanged: (v) => setState(() => _knobRadius = v),
                    valueFormatter: (v) => '${v.round()}dp',
                  ),
                  MagicSwitchTile(
                    title: 'Outlined Surface Knob',
                    value: _knobOutlined,
                    onChanged: (v) => setState(() => _knobOutlined = v),
                  ),
                  const MagicGap(10),
                  AdaptiveCard(
                    outlined: _knobOutlined,
                    borderRadius: BorderRadius.circular(_knobRadius),
                    child: Text(
                      'Live Preview ($_deviceFrame • radius ${_knobRadius.round()}dp)',
                    ),
                  ),
                ],
              ),
            ),
            const MagicGap(20),
            const MagicSectionHeader(title: 'Buttons & Segmented Controls'),
            const MagicGap(10),
            AdaptiveCard(
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  AdaptiveButton(
                    variant: MagicButtonVariant.primary,
                    onPressed: () => MagicToast.show(
                      context,
                      message: 'Primary action confirmed',
                      tone: MagicTone.success,
                    ),
                    child: const Text('Primary'),
                  ),
                  AdaptiveButton(
                    variant: MagicButtonVariant.secondary,
                    onPressed: () {},
                    child: const Text('Secondary'),
                  ),
                  AdaptiveButton(
                    variant: MagicButtonVariant.outline,
                    onPressed: () {},
                    child: const Text('Outline'),
                  ),
                  AdaptiveButton(
                    variant: MagicButtonVariant.destructive,
                    onPressed: () {},
                    child: const Text('Destructive'),
                  ),
                  MagicIconButton(
                    icon: Icons.notifications_none_rounded,
                    variant: MagicIconButtonVariant.filled,
                    showDot: true,
                    tooltip: 'Notifications',
                    onPressed: () {},
                  ),
                  MagicIconButton(
                    icon: Icons.favorite_border_rounded,
                    variant: MagicIconButtonVariant.tonal,
                    circular: true,
                    tooltip: 'Favorite',
                    onPressed: () {},
                  ),
                  MagicIconButton(
                    icon: Icons.tune_rounded,
                    variant: MagicIconButtonVariant.outlined,
                    tooltip: 'Filter',
                    onPressed: () {},
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MagicSegmentedControl<String>(
                      selected: _segment,
                      onChanged: (v) => setState(() => _segment = v),
                      segments: const <MagicSegment<String>>[
                        MagicSegment<String>(value: 'day', label: 'Day'),
                        MagicSegment<String>(value: 'week', label: 'Week'),
                        MagicSegment<String>(value: 'month', label: 'Month'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const MagicGap(20),
            const MagicSectionHeader(title: 'Inputs, Pickers & Form Controls'),
            const MagicGap(10),
            AdaptiveCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  MagicSearchBar(
                    hintText: 'Search components...',
                    onFilterTap: () => showMagicBottomSheet<void>(
                      context,
                      title: 'Filter Options',
                      builder: (_) => const Text(
                        'Adaptive sheet: bottom sheet on mobile, centered dialog on desktop.',
                      ),
                    ),
                  ),
                  const MagicGap(14),
                  SmartGrid(
                    minItemWidth: 240,
                    spacing: 14,
                    runSpacing: 14,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: <Widget>[
                      const MagicTextField(
                        label: 'Workspace Name',
                        hintText: 'Magic Studio',
                        prefixIcon: Icons.workspaces_outlined,
                        clearable: true,
                      ),
                      MagicDropdown<String>(
                        label: 'Role',
                        value: _role,
                        onChanged: (v) => setState(() => _role = v),
                        items: const <MagicDropdownItem<String>>[
                          MagicDropdownItem<String>(
                            value: 'architect',
                            label: 'UI Architect',
                            icon: Icons.architecture_rounded,
                          ),
                          MagicDropdownItem<String>(
                            value: 'developer',
                            label: 'Flutter Developer',
                            icon: Icons.code_rounded,
                          ),
                        ],
                      ),
                      MagicDatePickerField(
                        label: 'Release Date',
                        value: _date,
                        onChanged: (d) => setState(() => _date = d),
                      ),
                      MagicSlider(
                        label: 'Fluid Scale Range',
                        value: _slider,
                        onChanged: (v) => setState(() => _slider = v),
                        valueFormatter: (v) => '${v.round()}%',
                      ),
                    ],
                  ),
                  const MagicGap(14),
                  const MagicOtpField(length: 4),
                  const MagicGap(14),
                  MagicSwitchTile(
                    icon: Icons.notifications_active_outlined,
                    title: 'Live Breakpoint Alerts',
                    subtitle:
                        'Show HUD notifications when viewport tier changes',
                    value: _notifications,
                    onChanged: (v) => setState(() => _notifications = v),
                  ),
                ],
              ),
            ),
            const MagicGap(20),
            const MagicSectionHeader(title: 'Tabs, Steppers, Avatars & States'),
            const MagicGap(10),
            MagicTabs(
              selectedIndex: _tabIndex,
              onSelected: (i) => setState(() => _tabIndex = i),
              tabs: const <MagicTabItem>[
                MagicTabItem(label: 'Overview', icon: Icons.dashboard_outlined),
                MagicTabItem(label: 'Orders', badge: '12'),
                MagicTabItem(label: 'Alerts', badge: '3'),
              ],
            ),
            const MagicGap(12),
            SmartGrid(
              minItemWidth: 260,
              spacing: 14,
              runSpacing: 14,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: <Widget>[
                AdaptiveCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const MagicAvatar(
                            name: 'Alex Morgan',
                            showStatus: true,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: MagicStepper(
                              value: _qty,
                              onChanged: (v) => setState(() => _qty = v),
                            ),
                          ),
                        ],
                      ),
                      const MagicGap(14),
                      MagicSkeleton.text(lines: 2),
                    ],
                  ),
                ),
                MagicStateView(
                  kind: MagicStateKind.success,
                  title: 'Design System Ready',
                  message: 'All adaptive tokens and states are active.',
                  actionLabel: 'Show Toast',
                  onAction: () => MagicToast.show(
                    context,
                    message: 'Toast notification from MagicStateView',
                    tone: MagicTone.info,
                  ),
                ),
              ],
            ),
            const MagicGap(20),
            const MagicSectionHeader(
              title: 'Data Table, Pagination & Accordion',
            ),
            const MagicGap(10),
            MagicDataTable<({String name, String status, String amount})>(
              columns: <MagicTableColumn<
                  ({String name, String status, String amount})>>[
                MagicTableColumn(
                  label: 'Customer',
                  cellBuilder: (r) => Text(r.name),
                ),
                MagicTableColumn(
                  label: 'Status',
                  cellBuilder: (r) => MagicBadge(
                    r.status,
                    tone: r.status == 'Paid'
                        ? MagicTone.success
                        : MagicTone.warning,
                    dot: true,
                  ),
                ),
                MagicTableColumn(
                  label: 'Amount',
                  numeric: true,
                  cellBuilder: (r) => Text(r.amount),
                ),
              ],
              rows: const <({String name, String status, String amount})>[
                (name: 'Elena Vance', status: 'Paid', amount: r'$248.00'),
                (name: 'Marcus Chen', status: 'Pending', amount: r'$96.50'),
              ],
            ),
            const MagicGap(12),
            Center(
              child: MagicPagination(
                currentPage: _page,
                totalPages: 5,
                onPageChanged: (p) => setState(() => _page = p),
              ),
            ),
            const MagicGap(12),
            const MagicAccordion(
              title: 'Usage Code Example',
              subtitle: 'Tap to expand widget setup',
              child: Text(
                'MaterialApp(\n'
                '  theme: MagicThemeFactory.createTheme(preset: MagicPreset.modernFintech, brightness: Brightness.light),\n'
                '  builder: MagicAdaptive.builder(),\n'
                '  home: MyScreen(),\n'
                ')',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
