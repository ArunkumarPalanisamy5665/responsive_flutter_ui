import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// An option item for [MagicDropdown].
@immutable
class MagicDropdownItem<T> {
  const MagicDropdownItem({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// A modern, token-styled dropdown selector with label and validation support.
class MagicDropdown<T> extends StatelessWidget {
  const MagicDropdown({
    super.key,
    required this.items,
    required this.onChanged,
    this.value,
    this.label,
    this.hintText = 'Select an option',
    this.errorText,
    this.enabled = true,
  });

  final List<MagicDropdownItem<T>> items;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String? label;
  final String hintText;
  final String? errorText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Text(
            label!,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: errorText != null ? scheme.error : scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
        ],
        DropdownButtonFormField<T>(
          // ignore: deprecated_member_use
          value: value,
          isExpanded: true,
          onChanged: enabled ? onChanged : null,
          hint: Text(hintText),
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: scheme.onSurfaceVariant,
          ),
          borderRadius: BorderRadius.circular(tokens.radiusMedium),
          decoration: InputDecoration(
            errorText: errorText,
            filled: true,
            fillColor: enabled
                ? scheme.surfaceContainerLowest
                : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(tokens.radiusMedium),
              borderSide: BorderSide(color: scheme.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(tokens.radiusMedium),
              borderSide: BorderSide(color: scheme.outlineVariant),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(tokens.radiusMedium),
              borderSide: BorderSide(
                color: scheme.primary,
                width: tokens.focusRingWidth,
              ),
            ),
          ),
          items: <DropdownMenuItem<T>>[
            for (final item in items)
              DropdownMenuItem<T>(
                value: item.value,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (item.icon != null) ...<Widget>[
                      Icon(item.icon, size: 18, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
