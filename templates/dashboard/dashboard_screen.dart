import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/mg.dart';

/// Metric item for [DashboardTemplateScreen].
@immutable
class DashboardMetric {
  const DashboardMetric({
    required this.label,
    required this.value,
    required this.icon,
    this.delta,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? delta;
}

/// Copy-and-edit responsive dashboard screen.
class DashboardTemplateScreen extends StatelessWidget {
  const DashboardTemplateScreen({
    super.key,
    this.title = 'Dashboard',
    this.metrics = const <DashboardMetric>[],
    this.isLoading = false,
    this.errorText,
    this.emptyTitle = 'No metrics yet',
    this.onRetry,
    this.destinations = const <AdaptiveNavigationDestination>[
      AdaptiveNavigationDestination(icon: Icon(Icons.dashboard), label: 'Home'),
      AdaptiveNavigationDestination(
          icon: Icon(Icons.settings), label: 'Settings'),
    ],
    this.selectedIndex = 0,
    this.onDestinationSelected,
  });

  final String title;
  final List<DashboardMetric> metrics;
  final bool isLoading;
  final String? errorText;
  final String emptyTitle;
  final VoidCallback? onRetry;
  final List<AdaptiveNavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int>? onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return MGScaffold(
      appBar: AppBar(title: Text(title)),
      destinations: destinations,
      selectedIndex: selectedIndex,
      onSelectedIndexChange: onDestinationSelected ?? (_) {},
      body: MGGridView.builder(
        itemCount: metrics.length,
        minItemWidth: 180,
        maxItemWidth: 320,
        mainAxisExtent: 120,
        isLoading: isLoading,
        errorText: errorText,
        emptyTitle: emptyTitle,
        onRetry: onRetry,
        itemBuilder: (_, index) {
          final m = metrics[index];
          return MGStatCard(
            label: m.label,
            value: m.value,
            icon: m.icon,
            delta: m.delta,
          );
        },
      ),
    );
  }
}
