import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// A dialog container that automatically clamps width and height to prevent
/// unwieldy full-screen stretching on desktop or tablet viewports.
class AdaptiveDialog extends StatelessWidget {
  const AdaptiveDialog({
    super.key,
    required this.child,
    this.title,
    this.actions,
    this.maxWidth = 560.0,
    this.maxHeightRatio = 0.85,
    this.padding = const EdgeInsets.all(24.0),
    this.shape,
  });

  final Widget child;
  final Widget? title;
  final List<Widget>? actions;
  final double maxWidth;
  final double maxHeightRatio;
  final EdgeInsetsGeometry padding;
  final ShapeBorder? shape;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;
    final keyboardHeight = mediaQuery.viewInsets.bottom;
    final safeAreaVertical = mediaQuery.padding.vertical;

    final usableHeight =
        math.max(0.0, screenHeight - keyboardHeight - safeAreaVertical);

    // Mobile: 92% of screen width; Desktop/Tablet: clamped to maxWidth
    final dialogWidth = math.min(screenWidth * 0.92, maxWidth);
    final dialogMaxHeight = usableHeight * maxHeightRatio;

    return Dialog(
      shape: shape ??
          RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(context.magicTokens.radiusLarge),
          ),
      insetPadding:
          const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: dialogWidth,
          maxHeight: dialogMaxHeight,
        ),
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null) ...[
                DefaultTextStyle(
                  style: Theme.of(context).textTheme.titleLarge ??
                      const TextStyle(),
                  child: title!,
                ),
                const SizedBox(height: 16.0),
              ],
              Flexible(
                child: SingleChildScrollView(
                  child: child,
                ),
              ),
              if (actions != null && actions!.isNotEmpty) ...[
                const SizedBox(height: 20.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: actions!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
