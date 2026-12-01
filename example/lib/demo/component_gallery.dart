import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  double _knobRadius = 12;
  bool _knobOutlined = true;
  String _deviceFrame = 'phone';
  double _previewWidth = 390;
  double _textScale = 1.0;
  bool _isRtl = false;
  bool _isDark = false;
  MagicPreset _preset = MagicPreset.modern;
  String _selectedCategory = 'All';
  String _searchQuery = '';
  String _playgroundComponent = 'MGButton';
  MagicButtonVariant _buttonVariant = MagicButtonVariant.primary;
  String _interactionState = 'normal';
  double _knobPadding = 16;
  Color? _accentColor;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetPlayground() {
    setState(() {
      _knobRadius = 12;
      _knobOutlined = true;
      _deviceFrame = 'phone';
      _previewWidth = 390;
      _textScale = 1.0;
      _isRtl = false;
      _isDark = false;
      _preset = MagicPreset.modern;
      _playgroundComponent = 'MGButton';
      _buttonVariant = MagicButtonVariant.primary;
      _interactionState = 'normal';
      _knobPadding = 16;
      _accentColor = null;
    });
  }

  String _generatedCode() {
    switch (_playgroundComponent) {
      case 'MGButton':
        return "MGButton(\n"
            "  text: 'Action',\n"
            "  variant: $_buttonVariant,\n"
            "  borderRadius: BorderRadius.circular(${_knobRadius.round()}),\n"
            "  isLoading: ${_interactionState == 'loading'},\n"
            "  onPressed: ${_interactionState == 'disabled' ? 'null' : '() {}'},\n"
            ")";
      case 'MGCard':
        return "MGCard(\n"
            "  outlined: $_knobOutlined,\n"
            "  padding: EdgeInsets.all(${_knobPadding.round()}),\n"
            "  borderRadius: BorderRadius.circular(${_knobRadius.round()}),\n"
            "  child: const MGText('Card content'),\n"
            ")";
      case 'MGTextField':
        return "MGTextField(\n"
            "  label: 'Email',\n"
            "  hintText: 'alex@company.com',\n"
            "  enabled: ${_interactionState != 'disabled'},\n"
            "  errorText: ${_interactionState == 'error' ? "'Invalid email'" : 'null'},\n"
            ")";
      default:
        return "MGOtpField(\n"
            "  length: 6,\n"
            "  enabled: ${_interactionState != 'disabled'},\n"
            "  borderRadius: ${_knobRadius.round()},\n"
            "  errorText: ${_interactionState == 'error' ? "'Invalid code'" : 'null'},\n"
            ")";
    }
  }

  Widget _buildPlaygroundPreview(ThemeData previewTheme) {
    final disabled = _interactionState == 'disabled';
    final loading = _interactionState == 'loading';
    final hasError = _interactionState == 'error';
    switch (_playgroundComponent) {
      case 'MGButton':
        return MGButton(
          text: 'Action',
          variant: _buttonVariant,
          backgroundColor: _accentColor,
          borderRadius: BorderRadius.circular(_knobRadius),
          isLoading: loading,
          onPressed: disabled ? null : () {},
        );
      case 'MGCard':
        return MGCard(
          outlined: _knobOutlined,
          padding: EdgeInsets.all(_knobPadding),
          borderRadius: BorderRadius.circular(_knobRadius),
          accentEdgeColor: _accentColor ?? previewTheme.colorScheme.primary,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              MGText('Preview Card', fontWeight: FontWeight.w600),
              SizedBox(height: 4),
              MGText('Live token, radius, and padding preview.'),
            ],
          ),
        );
      case 'MGTextField':
        return MGTextField(
          label: 'Email',
          hintText: 'alex@company.com',
          enabled: !disabled,
          errorText: hasError ? 'Invalid email' : null,
        );
      default:
        return MGOtpField(
          length: 6,
          enabled: !disabled,
          borderRadius: _knobRadius,
          errorText: hasError ? 'Invalid code' : null,
        );
    }
  }

  bool _matchesCategory(String category, String keywords) {
    final catOk = _selectedCategory == 'All' || _selectedCategory == category;
    if (!catOk) return false;
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    return keywords.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q);
  }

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
            MagicSearchBar(
              controller: _searchController,
              hintText: 'Search components...',
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
            const MagicGap(10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <String>[
                  'All',
                  'Core',
                  'Inputs',
                  'Layout',
                  'Feedback',
                ]
                    .map(
                      (cat) => Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: MagicChip(
                          label: cat,
                          selected: _selectedCategory == cat,
                          onTap: () => setState(() => _selectedCategory = cat),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const MagicGap(16),
            const MagicSectionHeader(
              title: 'Interactive Playground & Live Code',
            ),
            const MagicGap(10),
            AdaptiveCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <String>[
                      'MGButton',
                      'MGCard',
                      'MGTextField',
                      'MGOtpField',
                    ]
                        .map(
                          (name) => MagicChip(
                            label: name,
                            selected: _playgroundComponent == name,
                            onTap: () =>
                                setState(() => _playgroundComponent = name),
                          ),
                        )
                        .toList(),
                  ),
                  const MagicGap(12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MagicSegmentedControl<String>(
                      selected: _deviceFrame,
                      onChanged: (v) => setState(() {
                        _deviceFrame = v;
                        _previewWidth = switch (v) {
                          'phone' => 390,
                          'tablet' => 768,
                          _ => 1120,
                        };
                      }),
                      segments: const <MagicSegment<String>>[
                        MagicSegment<String>(value: 'phone', label: 'Phone'),
                        MagicSegment<String>(value: 'tablet', label: 'Tablet'),
                        MagicSegment<String>(
                            value: 'desktop', label: 'Desktop'),
                      ],
                    ),
                  ),
                  const MagicGap(12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      SizedBox(
                        width: 210,
                        child: MagicDropdown<MagicPreset>(
                          label: 'Preset',
                          value: _preset,
                          items: MagicPreset.values
                              .map(
                                (p) => MagicDropdownItem<MagicPreset>(
                                  value: p,
                                  label: p.name,
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _preset = v);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 210,
                        child: MagicDropdown<String>(
                          label: 'State',
                          value: _interactionState,
                          items: const <MagicDropdownItem<String>>[
                            MagicDropdownItem(value: 'normal', label: 'Normal'),
                            MagicDropdownItem(
                              value: 'disabled',
                              label: 'Disabled',
                            ),
                            MagicDropdownItem(
                                value: 'loading', label: 'Loading'),
                            MagicDropdownItem(value: 'error', label: 'Error'),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _interactionState = v);
                            }
                          },
                        ),
                      ),
                      if (_playgroundComponent == 'MGButton')
                        SizedBox(
                          width: 210,
                          child: MagicDropdown<MagicButtonVariant>(
                            label: 'Variant',
                            value: _buttonVariant,
                            items: MagicButtonVariant.values
                                .map(
                                  (v) => MagicDropdownItem<MagicButtonVariant>(
                                    value: v,
                                    label: v.name,
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _buttonVariant = v);
                            },
                          ),
                        ),
                    ],
                  ),
                  const MagicGap(8),
                  MagicSlider(
                    label: 'Viewport Width',
                    value: _previewWidth,
                    min: 320,
                    max: 1120,
                    onChanged: (v) => setState(() => _previewWidth = v),
                    valueFormatter: (v) => '${v.round()}dp',
                  ),
                  MagicSlider(
                    label: 'Text Scale',
                    value: _textScale,
                    min: 1.0,
                    max: 2.0,
                    onChanged: (v) => setState(() => _textScale = v),
                    valueFormatter: (v) => '${v.toStringAsFixed(1)}x',
                  ),
                  MagicSlider(
                    label: 'Radius & Padding',
                    value: _knobRadius,
                    min: 4,
                    max: 28,
                    onChanged: (v) => setState(() {
                      _knobRadius = v;
                      _knobPadding = 8 + (v * 0.5);
                    }),
                    valueFormatter: (v) => '${v.round()}dp',
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      FilterChip(
                        label: const Text('Dark Mode'),
                        selected: _isDark,
                        onSelected: (v) => setState(() => _isDark = v),
                      ),
                      FilterChip(
                        label: const Text('RTL'),
                        selected: _isRtl,
                        onSelected: (v) => setState(() => _isRtl = v),
                      ),
                      FilterChip(
                        label: const Text('Outlined'),
                        selected: _knobOutlined,
                        onSelected: (v) => setState(() => _knobOutlined = v),
                      ),
                      ActionChip(
                        label: const Text('Indigo Seed'),
                        onPressed: () => setState(
                          () => _accentColor = const Color(0xFF4F46E5),
                        ),
                      ),
                      ActionChip(
                        label: const Text('Reset'),
                        onPressed: _resetPlayground,
                      ),
                    ],
                  ),
                  const MagicGap(12),
                  Builder(
                    builder: (context) {
                      final previewTheme = MagicThemeFactory.createTheme(
                        preset: _preset,
                        brightness:
                            _isDark ? Brightness.dark : Brightness.light,
                        seedColor: _accentColor,
                      );
                      final mq = MediaQuery.of(context);
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: _previewWidth,
                          child: MediaQuery(
                            data: mq.copyWith(
                              size: Size(_previewWidth, mq.size.height),
                              textScaler: TextScaler.linear(_textScale),
                            ),
                            child: Directionality(
                              textDirection: _isRtl
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              child: Theme(
                                data: previewTheme,
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: previewTheme.scaffoldBackgroundColor,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: previewTheme
                                          .colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: _buildPlaygroundPreview(previewTheme),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const MagicGap(12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Generated Code',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _generatedCode()),
                                );
                                MagicToast.show(
                                  context,
                                  message: 'Code copied to clipboard',
                                  tone: MagicTone.success,
                                );
                              },
                              icon: const Icon(Icons.copy_rounded, size: 16),
                              label: const Text('Copy Code'),
                            ),
                          ],
                        ),
                        SelectableText(
                          _generatedCode(),
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_matchesCategory(
                'Core', 'buttons segmented controls')) ...<Widget>[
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
            ],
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
