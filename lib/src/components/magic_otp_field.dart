import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../extensions/context_extensions.dart';

/// An accessible multi-digit OTP / PIN input field backed by a single text
/// input with responsive visual digit boxes.
class MagicOtpField extends StatefulWidget {
  /// Creates a [MagicOtpField].
  ///
  /// [length] must be between 4 and 8 inclusive.
  const MagicOtpField({
    super.key,
    this.length = 4,
    this.onChanged,
    this.onCompleted,
    this.errorText,
    this.obscureText = false,
    this.autofocus = false,
    this.enabled = true,
    this.controller,
    this.focusNode,
    this.title,
    this.subtitle,
    this.resendLabel,
    this.onResend,
    this.helpLabel,
    this.onHelp,
    this.boxSize,
    this.gap,
    this.borderRadius,
  }) : assert(
            length >= 4 && length <= 8, 'OTP length must be between 4 and 8.');

  /// Number of digit boxes to display (between 4 and 8).
  final int length;

  /// Called whenever the entered OTP digits change.
  final ValueChanged<String>? onChanged;

  /// Called once when the entered code reaches [length] digits.
  final ValueChanged<String>? onCompleted;

  /// Optional error message displayed below the digit boxes.
  final String? errorText;

  /// Whether entered digits are masked visually and for accessibility.
  final bool obscureText;

  /// Whether the input automatically requests focus on mount.
  final bool autofocus;

  /// Whether the OTP field accepts input.
  final bool enabled;

  /// Optional external controller for reading or updating the OTP value.
  final TextEditingController? controller;

  /// Optional external focus node for managing input focus.
  final FocusNode? focusNode;

  /// Optional centered title displayed above the digit boxes.
  final String? title;

  /// Optional centered subtitle displayed below [title].
  final String? subtitle;

  /// Optional label for the left-aligned resend action below the boxes.
  final String? resendLabel;

  /// Callback invoked when the resend action is tapped.
  final VoidCallback? onResend;

  /// Optional label for a secondary left-aligned help action below the boxes.
  final String? helpLabel;

  /// Callback invoked when the help action is tapped.
  final VoidCallback? onHelp;

  /// Optional target box width/height (defaults to `48.0`, or `56.0` for 6-digit).
  final double? boxSize;

  /// Optional target gap between boxes (defaults to `10.0`, or `20.0` for 6-digit).
  final double? gap;

  /// Optional corner radius for each digit box (defaults to `12.0` or token radius).
  final double? borderRadius;

  @override
  State<MagicOtpField> createState() => _MagicOtpFieldState();
}

class _MagicOtpFieldState extends State<MagicOtpField> {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  String _lastCode = '';
  String? _lastCompletedCode;

  TextEditingController get _controller =>
      widget.controller ?? (_internalController ??= TextEditingController());

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  String _sanitize(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= widget.length) return digits;
    return digits.substring(0, widget.length);
  }

  @override
  void initState() {
    super.initState();
    final initial = _sanitize(_controller.text);
    if (initial != _controller.text) {
      _controller.value = TextEditingValue(
        text: initial,
        selection: TextSelection.collapsed(offset: initial.length),
      );
    }
    _lastCode = initial;
    if (initial.length == widget.length) {
      _lastCompletedCode = initial;
    }
    _controller.addListener(_handleControllerChanged);
    _focusNode.addListener(_handleFocusChanged);
  }

  @override
  void didUpdateWidget(covariant MagicOtpField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      final oldCtrl = oldWidget.controller ?? _internalController;
      oldCtrl?.removeListener(_handleControllerChanged);
      if (widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      }
      _controller.addListener(_handleControllerChanged);
    }

    if (oldWidget.focusNode != widget.focusNode) {
      final oldNode = oldWidget.focusNode ?? _internalFocusNode;
      oldNode?.removeListener(_handleFocusChanged);
      if (widget.focusNode != null) {
        _internalFocusNode?.dispose();
        _internalFocusNode = null;
      }
      _focusNode.addListener(_handleFocusChanged);
    }

    if (oldWidget.length != widget.length) {
      final sanitized = _sanitize(_controller.text);
      if (sanitized != _controller.text) {
        _controller.value = TextEditingValue(
          text: sanitized,
          selection: TextSelection.collapsed(offset: sanitized.length),
        );
      } else if (_lastCompletedCode != null &&
          sanitized.length < widget.length) {
        _lastCompletedCode = null;
      }
    }
  }

  @override
  void dispose() {
    (widget.controller ?? _internalController)
        ?.removeListener(_handleControllerChanged);
    (widget.focusNode ?? _internalFocusNode)
        ?.removeListener(_handleFocusChanged);
    _internalController?.dispose();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _handleControllerChanged() {
    final sanitized = _sanitize(_controller.text);
    if (sanitized != _controller.text) {
      _controller.value = TextEditingValue(
        text: sanitized,
        selection: TextSelection.collapsed(offset: sanitized.length),
      );
      return;
    }

    if (mounted) {
      setState(() {});
    }

    if (sanitized == _lastCode) return;
    _lastCode = sanitized;
    widget.onChanged?.call(sanitized);

    if (sanitized.length == widget.length) {
      if (sanitized != _lastCompletedCode) {
        _lastCompletedCode = sanitized;
        widget.onCompleted?.call(sanitized);
      }
    } else {
      _lastCompletedCode = null;
    }
  }

  static double _luminance(Color c) {
    double channel(double v) => v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * channel(c.r) +
        0.7152 * channel(c.g) +
        0.0722 * channel(c.b);
  }

  static double _contrastRatio(Color a, Color b) {
    final l1 = _luminance(a);
    final l2 = _luminance(b);
    return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
  }

  static Color _unfocusedBorderColor(ColorScheme scheme, Color fill) {
    if (_contrastRatio(scheme.outline, fill) >= 3.0) {
      return scheme.outline;
    }
    return scheme.onSurfaceVariant;
  }

  Future<void> _showPasteMenu(
      BuildContext context, Offset globalPosition) async {
    _focusNode.requestFocus();
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;
    final label = MaterialLocalizations.of(context).pasteButtonLabel;
    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'paste',
          child: Text(label),
        ),
      ],
    );
    if (selected != 'paste' || !mounted) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text;
    if (raw == null || raw.isEmpty) return;
    final digits = _sanitize(raw);
    if (digits.isEmpty) return;
    _controller.value = TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;
    final hasError = widget.errorText != null;
    final code = _sanitize(_controller.text);
    final hasFocus = _focusNode.hasFocus;
    final activeIndex = hasFocus ? code.length.clamp(0, widget.length - 1) : -1;

    final scaledTextHeight = MediaQuery.textScalerOf(context).scale(22.0);
    final digitBaseStyle = theme.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w700,
    );
    final digitFontSize = digitBaseStyle?.fontSize ?? 22.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.title != null) ...<Widget>[
          Text(
            widget.title!,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
        ],
        if (widget.subtitle != null) ...<Widget>[
          Text(
            widget.subtitle!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
        ],
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final availableWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            final idealBoxWidth =
                widget.boxSize ?? (widget.length == 6 ? 56.0 : 48.0);
            final idealGap = widget.gap ?? (widget.length == 6 ? 20.0 : 10.0);
            final idealTotalWidth =
                widget.length * idealBoxWidth + (widget.length - 1) * idealGap;

            final double gap;
            final double boxWidth;
            if (availableWidth >= idealTotalWidth) {
              gap = idealGap;
              boxWidth = idealBoxWidth;
            } else {
              gap = (availableWidth * 0.025).clamp(4.0, idealGap);
              boxWidth =
                  ((availableWidth - gap * (widget.length - 1)) / widget.length)
                      .clamp(24.0, idealBoxWidth);
            }

            final boxRadius = widget.borderRadius ?? 12.0;
            final baseBoxHeight = (boxWidth * 1.125).clamp(38.0, idealBoxWidth);
            final boxHeight = boxWidth < 40.0
                ? baseBoxHeight
                : math.max(
                    widget.boxSize ?? baseBoxHeight,
                    scaledTextHeight + 18.0,
                  );
            final touchHeight = math.max(48.0, boxHeight);
            final totalWidth =
                widget.length * boxWidth + (widget.length - 1) * gap;

            return SizedBox(
              width: totalWidth,
              height: touchHeight,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  ExcludeSemantics(
                    child: IgnorePointer(
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            for (var i = 0; i < widget.length; i++) ...<Widget>[
                              SizedBox(
                                width: boxWidth,
                                height: boxHeight,
                                child: AnimatedContainer(
                                  duration: tokens.fastDuration,
                                  curve: tokens.defaultCurve,
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerLowest,
                                    borderRadius: BorderRadius.circular(
                                      boxRadius,
                                    ),
                                    border: Border.all(
                                      color: hasError
                                          ? scheme.error
                                          : activeIndex == i
                                              ? scheme.primary
                                              : _unfocusedBorderColor(
                                                  scheme,
                                                  scheme.surfaceContainerLowest,
                                                ),
                                      width: activeIndex == i
                                          ? tokens.focusRingWidth
                                          : 1.0,
                                    ),
                                    boxShadow: activeIndex == i
                                        ? tokens.focusRingShadow(
                                            hasError
                                                ? scheme.error
                                                : scheme.primary,
                                            alpha: 0.18,
                                          )
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      i < code.length
                                          ? (widget.obscureText ? '•' : code[i])
                                          : '',
                                      style: digitBaseStyle?.copyWith(
                                        fontSize: widget.obscureText
                                            ? digitFontSize * 1.4
                                            : digitFontSize,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (i < widget.length - 1) SizedBox(width: gap),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: widget.enabled,
                      autofocus: widget.autofocus,
                      obscureText: widget.obscureText,
                      keyboardType: TextInputType.number,
                      autofillHints: const <String>[AutofillHints.oneTimeCode],
                      textDirection: TextDirection.ltr,
                      showCursor: false,
                      cursorWidth: 0,
                      enableInteractiveSelection: false,
                      selectionControls: _NoHandleSelectionControls(),
                      enableSuggestions: false,
                      autocorrect: false,
                      cursorColor: Colors.transparent,
                      style: const TextStyle(
                        color: Colors.transparent,
                        fontSize: 1,
                      ),
                      inputFormatters: <TextInputFormatter>[
                        TextInputFormatter.withFunction((oldValue, newValue) {
                          final digits = _sanitize(newValue.text);
                          return TextEditingValue(
                            text: digits,
                            selection:
                                TextSelection.collapsed(offset: digits.length),
                          );
                        }),
                      ],
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        counterText: '',
                        filled: false,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.enabled
                          ? () => _focusNode.requestFocus()
                          : null,
                      onLongPressStart: widget.enabled
                          ? (LongPressStartDetails details) =>
                              _showPasteMenu(context, details.globalPosition)
                          : null,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        if (hasError) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            widget.errorText!,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],
        if (widget.resendLabel != null || widget.helpLabel != null) ...<Widget>[
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              children: <Widget>[
                if (widget.resendLabel != null)
                  TextButton(
                    onPressed: widget.enabled ? widget.onResend : null,
                    child: Text(widget.resendLabel!),
                  ),
                if (widget.helpLabel != null)
                  TextButton(
                    onPressed: widget.enabled ? widget.onHelp : null,
                    child: Text(widget.helpLabel!),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _NoHandleSelectionControls extends MaterialTextSelectionControls {
  _NoHandleSelectionControls();

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textLineHeight, [
    VoidCallback? onTap,
  ]) {
    return const SizedBox.shrink();
  }
}
