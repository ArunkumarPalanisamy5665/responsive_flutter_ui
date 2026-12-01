import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../extensions/context_extensions.dart';

/// One tab entry for [MagicTabs].
@immutable
class MagicTabItem {
  const MagicTabItem({
    required this.label,
    this.icon,
    this.badge,
  });

  final String label;
  final IconData? icon;
  final String? badge;
}

/// A scrollable pill tab bar with animated selection, auto-scroll into view,
/// subtle edge fade, and optional count badges.
class MagicTabs extends StatefulWidget {
  const MagicTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.fadeEdges = true,
  });

  final List<MagicTabItem> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Whether to softly fade the trailing edge to hint horizontal scrollability.
  final bool fadeEdges;

  @override
  State<MagicTabs> createState() => _MagicTabsState();
}

class _MagicTabsState extends State<MagicTabs> {
  late List<GlobalKey> _tabKeys;

  @override
  void initState() {
    super.initState();
    _tabKeys = List<GlobalKey>.generate(
      widget.tabs.length,
      (_) => GlobalKey(),
    );
  }

  @override
  void didUpdateWidget(MagicTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabs.length != widget.tabs.length) {
      _tabKeys = List<GlobalKey>.generate(
        widget.tabs.length,
        (_) => GlobalKey(),
      );
    }
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _ensureTabVisible(widget.selectedIndex);
    }
  }

  void _ensureTabVisible(int index) {
    if (index < 0 || index >= _tabKeys.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _tabKeys[index].currentContext;
      if (ctx == null || !ctx.mounted) return;
      Scrollable.ensureVisible(
        ctx,
        duration: context.magicTokens.normalDuration,
        curve: context.magicTokens.defaultCurve,
        alignment: 0.5,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;

    final Widget list = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (var i = 0; i < widget.tabs.length; i++) ...<Widget>[
            _buildTab(
              context,
              theme,
              scheme,
              tokens,
              i,
              widget.tabs[i],
              _tabKeys[i],
            ),
            if (i < widget.tabs.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );

    if (!widget.fadeEdges) return list;

    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          Colors.white,
          Colors.white,
          Colors.transparent,
        ],
        stops: <double>[0.0, 0.94, 1.0],
      ).createShader(rect),
      blendMode: BlendMode.dstIn,
      child: list,
    );
  }

  Widget _buildTab(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    MagicDesignTokensAccess tokens,
    int index,
    MagicTabItem tab,
    GlobalKey key,
  ) {
    final active = index == widget.selectedIndex;
    final bg = active ? scheme.primary : scheme.surfaceContainerLowest;
    final fg = active ? scheme.onPrimary : scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(tokens.radiusMedium);

    return KeyedSubtree(
      key: key,
      child: Semantics(
        selected: active,
        button: true,
        label: tab.label,
        child: AnimatedContainer(
          duration: tokens.fastDuration,
          curve: tokens.defaultCurve,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            border: active
                ? Border.all(
                    color: Color.lerp(scheme.primary, Colors.black, 0.14) ??
                        scheme.primary,
                    width: tokens.borderWidth,
                  )
                : Border.all(
                    color: scheme.outlineVariant,
                    width: tokens.borderWidth,
                  ),
            boxShadow: active
                ? <BoxShadow>[
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : tokens.subtleShadow(scheme.shadow),
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: radius,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onSelected(index);
                _ensureTabVisible(index);
              },
              borderRadius: radius,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (tab.icon != null) ...<Widget>[
                      Icon(tab.icon, size: 16, color: fg),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      tab.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: fg,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    if (tab.badge != null) ...<Widget>[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? scheme.onPrimary.withValues(alpha: 0.2)
                              : scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          tab.badge!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
