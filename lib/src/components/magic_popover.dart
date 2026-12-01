import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// Shows a token-styled anchored popover card above/below [anchorContext].
Future<T?> showMagicPopover<T>(
  BuildContext anchorContext, {
  required WidgetBuilder builder,
  double width = 260,
}) {
  final box = anchorContext.findRenderObject() as RenderBox?;
  final overlay = Navigator.of(anchorContext)
      .overlay
      ?.context
      .findRenderObject() as RenderBox?;
  final offset = (box != null && overlay != null)
      ? box.localToGlobal(Offset(0, box.size.height + 6), ancestor: overlay)
      : const Offset(24, 100);
  final scheme = Theme.of(anchorContext).colorScheme;
  final tokens = anchorContext.magicTokens;

  return showGeneralDialog<T>(
    context: anchorContext,
    barrierDismissible: true,
    barrierLabel: 'Dismiss popover',
    barrierColor: Colors.transparent,
    transitionDuration: tokens.fastDuration,
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final disableMotion = MediaQuery.maybeDisableAnimationsOf(ctx) ?? false;
      if (disableMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: tokens.defaultCurve,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          alignment: Alignment.topLeft,
          child: child,
        ),
      );
    },
    pageBuilder: (ctx, animation, secondaryAnimation) => Stack(
      children: <Widget>[
        Positioned(
          left:
              offset.dx.clamp(12.0, MediaQuery.sizeOf(ctx).width - width - 12),
          top: offset.dy.clamp(12.0, MediaQuery.sizeOf(ctx).height - 160),
          child: Container(
            width: width,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(tokens.radiusMedium),
              border: Border.all(
                color: scheme.outlineVariant,
                width: tokens.borderWidth,
              ),
              boxShadow: tokens.floatingShadow(scheme.shadow),
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(tokens.radiusMedium),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: builder(ctx),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
