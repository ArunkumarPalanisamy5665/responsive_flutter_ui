import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// Shows an adaptive modal surface: a draggable bottom sheet on compact mobile,
/// and a centered, width-clamped modal dialog on tablet and desktop.
Future<T?> showMagicBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
  double maxWidth = 540,
}) {
  final tokens = context.magicTokens;
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;

  Widget header(BuildContext ctx) {
    if (title == null) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(ctx).maybePop(),
                icon: const Icon(Icons.close_rounded, size: 20),
                tooltip: 'Close',
              ),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }

  if (context.isCompact) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.radiusLarge),
        ),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              header(ctx),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: builder(ctx),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  return showDialog<T>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radiusLarge),
        side: BorderSide(
          color: scheme.outlineVariant,
          width: tokens.borderWidth,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            header(ctx),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: builder(ctx),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
