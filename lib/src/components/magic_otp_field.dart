import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../extensions/context_extensions.dart';

/// An accessible multi-digit OTP / PIN input field with auto-advance and
/// error state styling.
class MagicOtpField extends StatefulWidget {
  const MagicOtpField({
    super.key,
    this.length = 4,
    this.onChanged,
    this.onCompleted,
    this.errorText,
    this.obscureText = false,
    this.autofocus = false,
  }) : assert(
            length >= 4 && length <= 8, 'OTP length must be between 4 and 8.');

  final int length;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final String? errorText;
  final bool obscureText;

  /// Whether the first digit field automatically requests focus on mount.
  final bool autofocus;

  @override
  State<MagicOtpField> createState() => _MagicOtpFieldState();
}

class _MagicOtpFieldState extends State<MagicOtpField> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _nodes;
  int _focusedIndex = -1;

  @override
  void initState() {
    super.initState();
    _controllers = List<TextEditingController>.generate(
      widget.length,
      (_) => TextEditingController(),
    );
    _nodes = List<FocusNode>.generate(widget.length, (i) {
      final node = FocusNode();
      node.addListener(() {
        if (!mounted) return;
        setState(() {
          if (node.hasFocus) {
            _focusedIndex = i;
          } else if (_focusedIndex == i) {
            _focusedIndex = -1;
          }
        });
      });
      return node;
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  void _handleInput(int index, String value) {
    if (value.length > 1) {
      // Handle paste across boxes.
      final digits = value.replaceAll(RegExp(r'\D'), '');
      for (var i = 0; i < widget.length && i < digits.length; i++) {
        _controllers[i].text = digits[i];
      }
      final next = digits.length.clamp(0, widget.length - 1);
      _nodes[next].requestFocus();
    } else if (value.isNotEmpty && index < widget.length - 1) {
      _nodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _nodes[index - 1].requestFocus();
    }

    final code = _code;
    widget.onChanged?.call(code);
    if (code.length == widget.length) {
      widget.onCompleted?.call(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;
    final hasError = widget.errorText != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            for (var i = 0; i < widget.length; i++) ...<Widget>[
              AnimatedContainer(
                duration: tokens.fastDuration,
                curve: tokens.defaultCurve,
                width: 48,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(tokens.radiusMedium),
                  boxShadow: _focusedIndex == i
                      ? tokens.focusRingShadow(
                          hasError ? scheme.error : scheme.primary,
                          alpha: 0.18,
                        )
                      : null,
                ),
                child: TextField(
                  controller: _controllers[i],
                  focusNode: _nodes[i],
                  autofocus: widget.autofocus && i == 0,
                  obscureText: widget.obscureText,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  maxLength: 1,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  onChanged: (v) => _handleInput(i, v),
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    fillColor: scheme.surfaceContainerLowest,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusMedium),
                      borderSide: BorderSide(
                        color: hasError ? scheme.error : scheme.outlineVariant,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusMedium),
                      borderSide: BorderSide(
                        color: hasError ? scheme.error : scheme.outlineVariant,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusMedium),
                      borderSide: BorderSide(
                        color: hasError ? scheme.error : scheme.primary,
                        width: tokens.focusRingWidth,
                      ),
                    ),
                  ),
                ),
              ),
              if (i < widget.length - 1) const SizedBox(width: 10),
            ],
          ],
        ),
        if (hasError) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            widget.errorText!,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],
      ],
    );
  }
}
