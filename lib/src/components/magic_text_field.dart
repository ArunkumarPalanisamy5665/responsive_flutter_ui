import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// A modern labeled text field with prefix/suffix icons, clear action,
/// password visibility toggle, helper/error text, and token-driven styling.
class MagicTextField extends StatefulWidget {
  const MagicTextField({
    super.key,
    this.controller,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.clearable = false,
    this.enabled = true,
    this.readOnly = false,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.showPasswordTooltip = 'Show',
    this.hidePasswordTooltip = 'Hide',
    this.clearTooltip = 'Clear',
  });

  final TextEditingController? controller;
  final String? label;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final bool clearable;
  final bool enabled;
  final bool readOnly;
  final int? maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Tooltip for showing masked text when [obscureText] is true.
  final String showPasswordTooltip;

  /// Tooltip for hiding unmasked text when [obscureText] is true.
  final String hidePasswordTooltip;

  /// Tooltip for the clear button when [clearable] is true.
  final String clearTooltip;
  final FormFieldValidator<String>? validator;

  @override
  State<MagicTextField> createState() => _MagicTextFieldState();
}

class _MagicTextFieldState extends State<MagicTextField> {
  late bool _obscured;
  late TextEditingController _internalController;
  bool _ownsController = false;
  bool _focused = false;

  TextEditingController get _ctrl => widget.controller ?? _internalController;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
    if (widget.controller == null) {
      _internalController = TextEditingController();
      _ownsController = true;
    }
    _ctrl.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(MagicTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText) {
      _obscured = widget.obscureText;
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)
          .removeListener(_onTextChanged);
      if (widget.controller == null && !_ownsController) {
        _internalController = TextEditingController();
        _ownsController = true;
      }
      _ctrl.addListener(_onTextChanged);
    }
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onTextChanged);
    if (_ownsController) _internalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;

    Widget? suffix = widget.suffixIcon;
    if (widget.obscureText) {
      suffix = IconButton(
        tooltip:
            _obscured ? widget.showPasswordTooltip : widget.hidePasswordTooltip,
        icon: Icon(
          _obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 20,
          color: scheme.onSurfaceVariant,
        ),
        onPressed: () => setState(() => _obscured = !_obscured),
      );
    } else if (widget.clearable && _ctrl.text.isNotEmpty && widget.enabled) {
      suffix = IconButton(
        tooltip: widget.clearTooltip,
        icon:
            Icon(Icons.close_rounded, size: 18, color: scheme.onSurfaceVariant),
        onPressed: () {
          _ctrl.clear();
          widget.onChanged?.call('');
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.label != null) ...<Widget>[
          Text(
            widget.label!,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: widget.errorText != null ? scheme.error : scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Focus(
          onFocusChange: (f) => setState(() => _focused = f),
          child: AnimatedContainer(
            duration: tokens.fastDuration,
            curve: tokens.defaultCurve,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(tokens.radiusMedium),
              boxShadow: _focused
                  ? tokens.focusRingShadow(
                      widget.errorText != null ? scheme.error : scheme.primary,
                      alpha: 0.14,
                    )
                  : null,
            ),
            child: TextFormField(
              controller: _ctrl,
              enabled: widget.enabled,
              readOnly: widget.readOnly,
              obscureText: _obscured,
              maxLines: widget.obscureText ? 1 : widget.maxLines,
              maxLength: widget.maxLength,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              onChanged: widget.onChanged,
              onFieldSubmitted: widget.onSubmitted,
              validator: widget.validator,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                hintText: widget.hintText,
                helperText: widget.helperText,
                errorText: widget.errorText,
                prefixIcon: widget.prefixIcon != null
                    ? Icon(
                        widget.prefixIcon,
                        size: 20,
                        color:
                            _focused ? scheme.primary : scheme.onSurfaceVariant,
                      )
                    : null,
                suffixIcon: suffix,
                filled: true,
                fillColor: widget.enabled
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
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.radiusMedium),
                  borderSide: BorderSide(color: scheme.error),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
