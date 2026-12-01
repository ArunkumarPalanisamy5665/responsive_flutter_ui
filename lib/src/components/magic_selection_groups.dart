import 'package:flutter/material.dart';
import 'adaptive_card.dart';

/// Option item for [MagicCheckboxGroup] and [MagicRadioGroup].
@immutable
class MagicChoiceOption<T> {
  const MagicChoiceOption({
    required this.value,
    required this.label,
    this.subtitle,
  });

  final T value;
  final String label;
  final String? subtitle;
}

/// A multi-select checkbox list styled inside an [AdaptiveCard].
class MagicCheckboxGroup<T> extends StatelessWidget {
  const MagicCheckboxGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.label,
  });

  final List<MagicChoiceOption<T>> options;
  final Set<T> selected;
  final ValueChanged<Set<T>> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Text(
            label!,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
        ],
        AdaptiveCard(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < options.length; i++) ...<Widget>[
                _SelectionRow(
                  label: options[i].label,
                  subtitle: options[i].subtitle,
                  selected: selected.contains(options[i].value),
                  isRadio: false,
                  onTap: () {
                    final next = Set<T>.of(selected);
                    if (next.contains(options[i].value)) {
                      next.remove(options[i].value);
                    } else {
                      next.add(options[i].value);
                    }
                    onChanged(next);
                  },
                ),
                if (i < options.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A single-select radio list styled inside an [AdaptiveCard].
class MagicRadioGroup<T> extends StatelessWidget {
  const MagicRadioGroup({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label,
  });

  final List<MagicChoiceOption<T>> options;
  final T value;
  final ValueChanged<T?> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Text(
            label!,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
        ],
        AdaptiveCard(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < options.length; i++) ...<Widget>[
                _SelectionRow(
                  label: options[i].label,
                  subtitle: options[i].subtitle,
                  selected: options[i].value == value,
                  isRadio: true,
                  onTap: () => onChanged(options[i].value),
                ),
                if (i < options.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SelectionRow extends StatelessWidget {
  const _SelectionRow({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.isRadio,
    required this.onTap,
  });

  final String label;
  final String? subtitle;
  final bool selected;
  final bool isRadio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        color: selected
            ? scheme.primary.withValues(alpha: 0.06)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: selected
                    ? (isRadio ? Colors.transparent : scheme.primary)
                    : Colors.transparent,
                shape: isRadio ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: isRadio ? null : BorderRadius.circular(5),
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outline,
                  width: selected && isRadio ? 5 : 1.5,
                ),
              ),
              child: !isRadio && selected
                  ? Icon(Icons.check_rounded, size: 13, color: scheme.onPrimary)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
