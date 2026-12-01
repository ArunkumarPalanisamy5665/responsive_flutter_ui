import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// Navigation destination item for [AdaptiveScaffold].
@immutable
class AdaptiveNavigationDestination {
  const AdaptiveNavigationDestination({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.tooltip,
    this.section,
    this.trailing,
  });

  final Widget icon;
  final Widget? selectedIcon;
  final String label;
  final String? tooltip;

  /// Optional group heading this destination belongs to.
  ///
  /// Consecutive destinations sharing a section are rendered under a single
  /// muted heading in the drawer and the permanent side navigation, which is
  /// how a sidebar with more than a handful of entries stays scannable.
  /// Ignored by the bottom bar and the rail, which have no room for headings.
  final String? section;

  /// Optional trailing widget for drawer rows, such as a count badge.
  final Widget? trailing;
}

/// An adaptive scaffold that moves navigation between a bottom bar, a
/// navigation rail and a permanent side drawer as the viewport widens.
///
/// | Breakpoint | Navigation |
/// |---|---|
/// | compact  | bottom `NavigationBar` (plus an optional overflow `Drawer`) |
/// | medium   | `NavigationRail` |
/// | expanded | extended `NavigationRail` |
/// | large    | permanent side drawer |
///
/// The [body] keeps its state across those transitions, because the same
/// widget subtree is reparented rather than rebuilt.
class AdaptiveScaffold extends StatefulWidget {
  const AdaptiveScaffold({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelectedIndexChange,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.drawerHeader,
    this.drawerFooter,
    this.railLeading,
    this.railLabelType,
    this.sideNavigationWidth = 260.0,
    this.sideNavigationColor,
    this.sideNavigationSelectedColor,
    this.sideNavigationForegroundColor,
    this.sideNavigationSelectedForegroundColor,
    this.collapsibleSidebar = false,
    this.initialSidebarCollapsed = false,
    this.maxBottomBarDestinations = 5,
    this.moreLabel = 'More',
    this.moreTooltip = 'More destinations',
    this.expandSidebarTooltip = 'Expand sidebar',
    this.collapseSidebarTooltip = 'Collapse sidebar',
    this.useSafeArea = true,
    this.backgroundColor,
  })  : assert(
          destinations.length >= 2,
          'AdaptiveScaffold requires at least 2 destinations.',
        ),
        assert(
          maxBottomBarDestinations >= 2,
          'maxBottomBarDestinations must be at least 2.',
        );

  final List<AdaptiveNavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelectedIndexChange;
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;

  /// Optional branding shown above the destinations.
  ///
  /// Rendered in the extended rail and the permanent/overflow drawers. It is
  /// omitted from the collapsed rail, which is roughly 72dp wide and offers no
  /// room — or bounded width — for arbitrary header content.
  final Widget? drawerHeader;

  /// Optional content pinned below the destinations in drawer mode.
  final Widget? drawerFooter;

  /// Optional compact brand mark shown at the top of the collapsed tablet rail.
  final Widget? railLeading;

  /// Optional label visibility override for the collapsed tablet rail.
  final NavigationRailLabelType? railLabelType;

  /// Width of the permanent side drawer at the large breakpoint.
  final double sideNavigationWidth;

  /// Optional background colour for the tablet rail and desktop side drawer.
  /// Defaults to `colorScheme.surfaceContainerLowest`.
  final Color? sideNavigationColor;

  /// Optional selected item fill color for the permanent desktop sidebar.
  final Color? sideNavigationSelectedColor;

  /// Optional unselected icon/text color for the permanent desktop sidebar.
  final Color? sideNavigationForegroundColor;

  /// Optional selected icon/text color for the permanent desktop sidebar.
  final Color? sideNavigationSelectedForegroundColor;

  /// When true, renders a collapse/expand toggle in the desktop sidebar so
  /// users can switch between full-width and icon-only rail mode.
  final bool collapsibleSidebar;

  /// Initial collapsed state when [collapsibleSidebar] is true.
  final bool initialSidebarCollapsed;

  /// How many destinations a bottom `NavigationBar` may show before the
  /// remainder moves into a `Drawer`.
  ///
  /// Material 3 specifies three to five destinations for a bottom bar; beyond
  /// that, labels crowd and touch targets shrink.
  final int maxBottomBarDestinations;

  /// Label for the overflow "More" destination on compact bottom navigation.
  final String moreLabel;

  /// Tooltip for the overflow "More" destination on compact bottom navigation.
  final String moreTooltip;

  /// Tooltip for expanding a collapsed desktop sidebar.
  final String expandSidebarTooltip;

  /// Tooltip for collapsing an expanded desktop sidebar.
  final String collapseSidebarTooltip;

  /// Whether to inset the body and side navigation for system intrusions
  /// (notches, status bars, rounded corners).
  final bool useSafeArea;

  final Color? backgroundColor;

  bool get _hasOverflowDestinations =>
      destinations.length > maxBottomBarDestinations;

  @override
  State<AdaptiveScaffold> createState() => _AdaptiveScaffoldState();
}

class _AdaptiveScaffoldState extends State<AdaptiveScaffold> {
  late bool _sidebarCollapsed = widget.initialSidebarCollapsed;

  @override
  Widget build(BuildContext context) {
    final adaptive = context.magicConfig.allowsStructuralAdaptation;

    // When structural adaptation is disabled, always present the compact form.
    final breakpoint = adaptive ? context.breakpoint : null;
    final isCompact = breakpoint == null || context.isCompact;
    final isMedium = breakpoint != null && context.isMedium;
    final isExpanded = breakpoint != null && context.isExpanded;
    final isLarge = breakpoint != null && context.isLarge;

    Widget? sideNavigation;
    if (isMedium || isExpanded) {
      sideNavigation = _buildRail(context, extended: isExpanded);
    } else if (isLarge) {
      sideNavigation = _buildPermanentDrawer(context);
    }

    Widget content = widget.body;
    if (widget.useSafeArea) {
      // The side navigation handles its own left inset, so only guard the
      // remaining edges for the body when navigation is present.
      content = SafeArea(
        left: sideNavigation == null,
        top: widget.appBar == null,
        child: content,
      );
    }

    return Scaffold(
      appBar: widget.appBar,
      backgroundColor: widget.backgroundColor,
      floatingActionButton: widget.floatingActionButton,
      drawer: isCompact && widget._hasOverflowDestinations
          ? _buildOverflowDrawer(context)
          : null,
      bottomNavigationBar: isCompact ? _buildBottomBar(context) : null,
      body: Row(
        children: <Widget>[
          if (sideNavigation != null) ...<Widget>[
            sideNavigation,
            VerticalDivider(
              thickness: 1,
              width: 1,
              color: Theme.of(context)
                  .colorScheme
                  .outlineVariant
                  .withValues(alpha: 0.4),
            ),
          ],
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final borderColor = Theme.of(context).colorScheme.outlineVariant;
    Widget wrapBorder(Widget bar) => DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: borderColor, width: 1)),
          ),
          position: DecorationPosition.foreground,
          child: bar,
        );

    if (!widget._hasOverflowDestinations) {
      final clamped = widget.selectedIndex < widget.destinations.length
          ? widget.selectedIndex
          : 0;
      return wrapBorder(
        NavigationBar(
          selectedIndex: clamped,
          onDestinationSelected: widget.onSelectedIndexChange,
          destinations: <Widget>[
            for (final d in widget.destinations)
              NavigationDestination(
                icon: d.icon,
                selectedIcon: d.selectedIcon,
                label: d.label,
                tooltip: d.tooltip,
              ),
          ],
        ),
      );
    }

    // Reserve the final slot for "More" so overflow destinations are always
    // reachable (even without an AppBar) and visibly highlighted when active.
    final visibleCount = widget.maxBottomBarDestinations - 1;
    final visible = widget.destinations.take(visibleCount).toList();
    final isOverflowSelected = widget.selectedIndex >= visibleCount;
    final effectiveSelected =
        isOverflowSelected ? visibleCount : widget.selectedIndex;

    return Builder(
      builder: (barContext) => NavigationBar(
        selectedIndex: effectiveSelected,
        onDestinationSelected: (index) {
          if (index == visibleCount) {
            Scaffold.maybeOf(barContext)?.openDrawer();
            return;
          }
          widget.onSelectedIndexChange(index);
        },
        destinations: <Widget>[
          for (final d in visible)
            NavigationDestination(
              icon: d.icon,
              selectedIcon: d.selectedIcon,
              label: d.label,
              tooltip: d.tooltip,
            ),
          NavigationDestination(
            icon: const Icon(Icons.more_horiz_rounded),
            label: widget.moreLabel,
            tooltip: widget.moreTooltip,
          ),
        ],
      ),
    );
  }

  Widget _buildRail(BuildContext context, {required bool extended}) {
    final scheme = Theme.of(context).colorScheme;
    final bg = widget.sideNavigationColor ?? scheme.surfaceContainerLowest;
    final rail = NavigationRail(
      backgroundColor: bg,
      minWidth: 80,
      selectedIndex: widget.selectedIndex,
      onDestinationSelected: widget.onSelectedIndexChange,
      extended: extended,
      labelType: extended
          ? null
          : (widget.railLabelType ??
              (widget.destinations.length <= 5
                  ? NavigationRailLabelType.all
                  : NavigationRailLabelType.selected)),
      // Only an extended rail gets the full drawerHeader; collapsed rail uses
      // railLeading (if provided) plus comfortable top breathing room.
      leading: extended
          ? widget.drawerHeader
          : (widget.railLeading ?? const SizedBox(height: 8)),
      destinations: <NavigationRailDestination>[
        for (final d in widget.destinations)
          NavigationRailDestination(
            icon: d.icon,
            selectedIcon: d.selectedIcon ?? d.icon,
            label: Text(d.label),
          ),
      ],
    );

    final hasLeading =
        extended ? widget.drawerHeader != null : widget.railLeading != null;
    final estimatedMinHeight =
        widget.destinations.length * 72.0 + (hasLeading ? 120.0 : 24.0);

    final scrollableRail = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final railHeight = math.max(constraints.maxHeight, estimatedMinHeight);
        return SingleChildScrollView(
          child: SizedBox(
            height: railHeight,
            child: rail,
          ),
        );
      },
    );

    // A rail is a vertical scroll target; give it the top and bottom insets.
    return widget.useSafeArea
        ? Material(
            color: bg,
            child: SafeArea(left: false, right: false, child: scrollableRail),
          )
        : Material(
            color: bg,
            child: scrollableRail,
          );
  }

  Widget _buildPermanentDrawer(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.magicTokens;
    final bg = widget.sideNavigationColor ?? colorScheme.surfaceContainerLowest;
    final fg =
        widget.sideNavigationForegroundColor ?? colorScheme.onSurfaceVariant;
    final collapsed = widget.collapsibleSidebar && _sidebarCollapsed;
    final targetWidth = collapsed ? 76.0 : widget.sideNavigationWidth;

    Widget drawer = AnimatedContainer(
      duration: tokens.normalDuration,
      curve: tokens.defaultCurve,
      width: targetWidth,
      child: Material(
        color: bg,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: <Widget>[
              if (!collapsed && widget.drawerHeader != null)
                widget.drawerHeader!
              else if (collapsed && widget.railLeading != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: widget.railLeading!,
                ),
              Expanded(
                child: _buildDestinationList(
                  context,
                  collapsed: collapsed,
                ),
              ),
              if (!collapsed && widget.drawerFooter != null)
                widget.drawerFooter!,
              if (widget.collapsibleSidebar)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: IconButton(
                    tooltip: collapsed
                        ? widget.expandSidebarTooltip
                        : widget.collapseSidebarTooltip,
                    onPressed: () =>
                        setState(() => _sidebarCollapsed = !_sidebarCollapsed),
                    icon: Icon(
                      collapsed
                          ? Icons.chevron_right_rounded
                          : Icons.chevron_left_rounded,
                      color: fg,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (widget.useSafeArea) {
      drawer = Material(
        color: bg,
        child: SafeArea(left: false, right: false, child: drawer),
      );
    }
    return drawer;
  }

  Widget _buildOverflowDrawer(BuildContext context) {
    return Drawer(
      child: Column(
        children: <Widget>[
          if (widget.drawerHeader != null)
            SafeArea(bottom: false, child: widget.drawerHeader!)
          else
            const SafeArea(bottom: false, child: SizedBox.shrink()),
          Expanded(
            child: _buildDestinationList(
              context,
              onTap: (index) {
                Navigator.of(context).maybePop();
                widget.onSelectedIndexChange(index);
              },
            ),
          ),
          if (widget.drawerFooter != null) widget.drawerFooter!,
        ],
      ),
    );
  }

  Widget _buildDestinationList(
    BuildContext context, {
    ValueChanged<int>? onTap,
    bool collapsed = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final radius = context.magicTokens.radiusMedium;
    final selectedBg = widget.sideNavigationSelectedColor ??
        Color.lerp(
          colorScheme.surfaceContainerLowest,
          colorScheme.primary,
          isDark ? 0.22 : 0.10,
        ) ??
        colorScheme.primaryContainer;
    final unselectedFg =
        widget.sideNavigationForegroundColor ?? colorScheme.onSurfaceVariant;
    final selectedFg =
        widget.sideNavigationSelectedForegroundColor ?? colorScheme.primary;

    final textTheme = Theme.of(context).textTheme;

    return ListView.builder(
      itemCount: widget.destinations.length,
      itemBuilder: (context, index) {
        final dest = widget.destinations[index];
        final isSelected = index == widget.selectedIndex;

        // A heading is emitted when this destination opens a new section,
        // which is true for the first entry of any named group.
        final previousSection =
            index == 0 ? null : widget.destinations[index - 1].section;
        final showSection = !collapsed &&
            dest.section != null &&
            dest.section != previousSection;

        if (collapsed) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            child: Tooltip(
              message: dest.tooltip ?? dest.label,
              child: InkWell(
                borderRadius: BorderRadius.circular(radius),
                onTap: () => (onTap ?? widget.onSelectedIndexChange)(index),
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: isSelected ? selectedBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(radius),
                  ),
                  child: IconTheme(
                    data: IconThemeData(
                      color: isSelected ? selectedFg : unselectedFg,
                    ),
                    child: Center(
                      child: isSelected
                          ? (dest.selectedIcon ?? dest.icon)
                          : dest.icon,
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (showSection)
              Padding(
                padding: EdgeInsets.fromLTRB(24, index == 0 ? 8 : 20, 24, 8),
                child: Text(
                  dest.section!.toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    color: unselectedFg,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: ListTile(
                leading:
                    isSelected ? (dest.selectedIcon ?? dest.icon) : dest.icon,
                title: Text(
                  dest.label,
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? selectedFg : unselectedFg,
                  ),
                ),
                trailing: dest.trailing,
                selected: isSelected,
                dense: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radius),
                ),
                selectedTileColor: selectedBg,
                selectedColor: selectedFg,
                iconColor: unselectedFg,
                onTap: () => (onTap ?? widget.onSelectedIndexChange)(index),
              ),
            ),
          ],
        );
      },
    );
  }
}
