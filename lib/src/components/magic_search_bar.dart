import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// A modern, single-surface search bar with hairline border, focus ring,
/// and an optional trailing filter button.
class MagicSearchBar extends StatefulWidget {
  const MagicSearchBar({
    super.key,
    this.controller,
    this.hintText = 'Search...',
    this.onChanged,
    this.onSubmitted,
    this.onFilterTap,
    this.filterIcon = Icons.tune_rounded,
    this.filterTooltip = 'Filter',
    this.backgroundColor,
    this.borderRadius,
  });

  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onFilterTap;
  final IconData filterIcon;

  /// Tooltip for the optional filter button.
  final String filterTooltip;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;

  @override
  State<MagicSearchBar> createState() => _MagicSearchBarState();
}

class _MagicSearchBarState extends State<MagicSearchBar> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.magicTokens;
    final radius =
        widget.borderRadius ?? BorderRadius.circular(tokens.radiusMedium);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: tokens.fastDuration,
        curve: tokens.defaultCurve,
        decoration: BoxDecoration(
          color: widget.backgroundColor ?? scheme.surfaceContainerLowest,
          borderRadius: radius,
          border: Border.all(
            color: _focused
                ? scheme.primary
                : (_hovered ? scheme.outline : scheme.outlineVariant),
            width: _focused ? tokens.borderWidth + 0.5 : tokens.borderWidth,
          ),
          boxShadow: _focused
              ? tokens.focusRingShadow(scheme.primary, alpha: 0.16)
              : tokens.subtleShadow(scheme.shadow),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        child: Focus(
          onFocusChange: (f) => setState(() => _focused = f),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.search_rounded,
                color: _focused ? scheme.primary : scheme.onSurfaceVariant,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: widget.hintText,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 9),
                  ),
                ),
              ),
              if (widget.onFilterTap != null)
                IconButton(
                  onPressed: widget.onFilterTap,
                  icon: Icon(widget.filterIcon,
                      color: scheme.onSurfaceVariant, size: 19),
                  tooltip: widget.filterTooltip,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
