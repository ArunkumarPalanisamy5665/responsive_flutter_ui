import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'showcase_dashboard.dart';

void main() {
  runApp(const ShowcaseApp());
}

class ShowcaseApp extends StatefulWidget {
  const ShowcaseApp({super.key});

  @override
  State<ShowcaseApp> createState() => _ShowcaseAppState();
}

class _ShowcaseAppState extends State<ShowcaseApp> {
  MagicPreset _currentPreset = MagicPreset.modern;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Magic Adaptive UI Showcase',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: MagicThemeFactory.createTheme(
        preset: _currentPreset,
        brightness: Brightness.light,
      ),
      darkTheme: MagicThemeFactory.createTheme(
        preset: _currentPreset,
        brightness: Brightness.dark,
      ),
      // Installing the engine here puts it below MaterialApp's Theme and
      // MediaQuery, which is what lets fluid typography adapt the text theme.
      builder: MagicAdaptive.builder(
        config: const MagicAdaptiveConfig(
          designSize: Size(390, 844),
          debugMode: MagicDebugMode.auto,
        ),
      ),
      home: HomeScreen(
        currentPreset: _currentPreset,
        themeMode: _themeMode,
        onPresetChanged: (preset) => setState(() => _currentPreset = preset),
        onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.currentPreset,
    required this.themeMode,
    required this.onPresetChanged,
    required this.onThemeModeChanged,
  });

  final MagicPreset currentPreset;
  final ThemeMode themeMode;
  final ValueChanged<MagicPreset> onPresetChanged;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIndex = 0;

  @override
  Widget build(BuildContext context) {
    return AdaptiveScaffold(
      selectedIndex: _navIndex,
      onSelectedIndexChange: (index) => setState(() => _navIndex = index),
      drawerHeader: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            Icon(
              Icons.auto_awesome,
              color: Theme.of(context).colorScheme.primary,
            ),
            const MagicGap.horizontal(8),
            // Flexible so a long title ellipsises instead of overflowing, and
            // the size comes from the fluid type scale rather than a literal.
            const Flexible(
              child: FluidText(
                'Magic Adaptive',
                role: FluidTextRole.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
      destinations: const [
        AdaptiveNavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: 'Overview',
          section: 'Workspace',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.grid_view_outlined),
          selectedIcon: Icon(Icons.grid_view),
          label: 'Catalog',
          section: 'Workspace',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.insights_outlined),
          selectedIcon: Icon(Icons.insights),
          label: 'Reports',
          section: 'Analyze',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.inbox_outlined),
          selectedIcon: Icon(Icons.inbox),
          label: 'Inbox',
          section: 'Analyze',
          trailing: MagicBadge('4', tone: MagicTone.info),
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.palette_outlined),
          selectedIcon: Icon(Icons.palette),
          label: 'Design',
          section: 'Settings',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.group_outlined),
          selectedIcon: Icon(Icons.group),
          label: 'Members',
          section: 'Settings',
        ),
      ],
      body: IndexedStack(
        index: _navIndex,
        children: [
          _buildDashboardTab(context),
          _buildGridTab(context),
          const _PlaceholderTab(
            icon: Icons.insights_outlined,
            title: 'No reports yet',
            message: 'Build a report from the Overview tab to see it here.',
          ),
          const _PlaceholderTab(
            icon: Icons.inbox_outlined,
            title: 'Inbox is empty',
            message: 'Messages and approvals will collect here.',
          ),
          _buildSettingsTab(context),
          const _PlaceholderTab(
            icon: Icons.group_outlined,
            title: 'Invite your team',
            message: 'Members you add will appear in this list.',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardTab(BuildContext context) {
    return const ShowcaseDashboard();
  }

  // ignore: unused_element
  Widget _buildLegacyDashboardTab(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Responsive Dashboard')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: AdaptiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FluidText(
                'Welcome to Magic Adaptive UI',
                role: FluidTextRole.headlineMedium,
              ),
              const MagicGap.vertical(8),
              Text(
                'Current Breakpoint: ${context.breakpoint.name.toUpperCase()} '
                '(${context.screenWidth.toStringAsFixed(0)} × ${context.screenHeight.toStringAsFixed(0)} dp)',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.secondary,
                ),
              ),
              const MagicGap.vertical(24),
              SmartFlex(
                children: [
                  SmartFlexItem(
                    child: AdaptiveCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.devices, size: 32),
                          const MagicGap.vertical(12),
                          const FluidText(
                            'Zero Dependencies',
                            role: FluidTextRole.titleMedium,
                          ),
                          const MagicGap.vertical(4),
                          Text(
                            'Pure Flutter SDK primitives with LayoutBuilder, MediaQuery, and TextScaler.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SmartFlexItem(
                    child: AdaptiveCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.speed, size: 32),
                          const MagicGap.vertical(12),
                          const FluidText(
                            'Bounded Scaling',
                            role: FluidTextRole.titleMedium,
                          ),
                          const MagicGap.vertical(4),
                          Text(
                            'Prevents uncontrolled ballooning on 4K desktop or micro-shrinking on mobile.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const MagicGap.vertical(24),
              AdaptiveButton(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    builder: (ctx) => AdaptiveDialog(
                      title: const Text('Adaptive Dialog Demo'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                      ],
                      child: const Text(
                        'This dialog automatically clamps its max width on tablets and desktop, '
                        'while expanding to a comfortable 92% width on compact mobile phones.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.open_in_new),
                child: const Text('Show Adaptive Dialog'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridTab(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Smart Grid')),
      // Intrinsic sizing lets each row be as tall as its content, so these
      // cards cannot overflow even at large accessibility text scales.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SmartGrid(
          minItemWidth: 220,
          maxItemWidth: 360,
          sizing: SmartGridSizing.intrinsic,
          children: [
            for (var index = 0; index < 12; index++)
              AdaptiveCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 36,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const MagicGap.vertical(8),
                    FluidText(
                      'Catalog Item #${index + 1}',
                      role: FluidTextRole.titleSmall,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    FluidText(
                      '\$${(index + 1) * 24}.99',
                      role: FluidTextRole.bodySmall,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Design Presets & Theme')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: AdaptiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FluidText(
                'Material 3 Preset',
                role: FluidTextRole.titleLarge,
              ),
              const MagicGap.vertical(12),
              SegmentedButton<MagicPreset>(
                segments: const [
                  ButtonSegment(
                    value: MagicPreset.modern,
                    label: Text('Modern'),
                  ),
                  ButtonSegment(
                    value: MagicPreset.premium,
                    label: Text('Premium'),
                  ),
                  ButtonSegment(
                    value: MagicPreset.minimal,
                    label: Text('Minimal'),
                  ),
                  ButtonSegment(
                    value: MagicPreset.enterprise,
                    label: Text('Enterprise'),
                  ),
                ],
                selected: {widget.currentPreset},
                onSelectionChanged: (set) => widget.onPresetChanged(set.first),
              ),
              const MagicGap.vertical(24),
              const FluidText(
                'Brightness Mode',
                role: FluidTextRole.titleLarge,
              ),
              const MagicGap.vertical(12),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('System')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                ],
                selected: {widget.themeMode},
                onSelectionChanged: (set) =>
                    widget.onThemeModeChanged(set.first),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A simple tab that shows the package's styled empty state.
class _PlaceholderTab extends StatelessWidget {
  const _PlaceholderTab({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: MagicEmptyState(
          icon: icon,
          title: title,
          message: message,
          action: FilledButton(
            onPressed: () {},
            child: const Text('Get started'),
          ),
        ),
      ),
    );
  }
}
