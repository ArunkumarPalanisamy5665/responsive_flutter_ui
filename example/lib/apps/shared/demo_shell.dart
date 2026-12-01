import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// One destination in a demo app's own navigation.
@immutable
class DemoDestination {
  const DemoDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.builder,
    this.section,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final WidgetBuilder builder;
  final String? section;
}

/// The shell every demo app sits in.
///
/// Each app owns its own `Navigator`, so pushing a detail screen inside one
/// app cannot escape into the gallery that is hosting it, and the gallery's
/// own back button still works. The navigation itself is
/// `AdaptiveScaffold`'s: a bottom bar on a phone, a rail on a tablet and a
/// permanent drawer on a desktop, with no per-app branching.
class DemoAppShell extends StatefulWidget {
  const DemoAppShell({
    super.key,
    required this.title,
    required this.destinations,
    this.initialIndex = 0,
    this.actions,
  });

  final String title;
  final List<DemoDestination> destinations;
  final int initialIndex;
  final List<Widget>? actions;

  @override
  State<DemoAppShell> createState() => _DemoAppShellState();
}

class _DemoAppShellState extends State<DemoAppShell> {
  late int _index = widget.initialIndex;

  /// One navigator key per tab, so each tab keeps its own history and
  /// switching tabs does not reset the one you were in.
  late final List<GlobalKey<NavigatorState>> _keys = List.generate(
    widget.destinations.length,
    (_) => GlobalKey<NavigatorState>(),
  );

  Future<bool> _popCurrent() async {
    final navigator = _keys[_index].currentState;
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldLeave = await _popCurrent();
        if (shouldLeave && context.mounted) Navigator.of(context).maybePop();
      },
      child: AdaptiveScaffold(
        selectedIndex: _index,
        onSelectedIndexChange: (i) {
          // Tapping the tab you are already on pops it to its root, which
          // is what every platform's tab bar does.
          if (i == _index) {
            _keys[i].currentState?.popUntil((r) => r.isFirst);
          }
          setState(() => _index = i);
        },
        destinations: <AdaptiveNavigationDestination>[
          for (final d in widget.destinations)
            AdaptiveNavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
              section: d.section,
            ),
        ],
        body: IndexedStack(
          index: _index,
          children: <Widget>[
            for (var i = 0; i < widget.destinations.length; i++)
              Navigator(
                key: _keys[i],
                onGenerateRoute: (settings) => MaterialPageRoute<void>(
                  settings: settings,
                  builder: widget.destinations[i].builder,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A screen inside a demo app, with a title and an optional back button.
///
/// Scrolling, padding and the content-width clamp are here rather than
/// repeated in forty-odd screens.
class DemoPage extends StatelessWidget {
  const DemoPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.actions,
    this.floatingActionButton,
    this.bottomBar,
    this.maxContentWidth = 1100,
    this.padding = const EdgeInsets.all(16),
    this.scrollable = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Widget? bottomBar;
  final double maxContentWidth;
  final EdgeInsetsGeometry padding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final body = AdaptiveContainer(
      maxContentWidth: maxContentWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (subtitle != null) ...<Widget>[
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const MagicGapBox(height: 16),
          ],
          ...children,
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: canPop,
        actions: actions,
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomBar,
      body: SafeArea(
        child: scrollable
            ? SingleChildScrollView(padding: padding, child: body)
            : Padding(padding: padding, child: body),
      ),
    );
  }
}

/// Shows a snack bar. Used by demo actions so a tap always does something
/// visible, without implying a real backend did anything.
void demoAction(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
}

/// A labelled section heading with an optional trailing action.
class DemoSection extends StatelessWidget {
  const DemoSection({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}
