import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tone.dart';
import '../extensions/context_extensions.dart';

/// Semantic toast/snackbar helper styled with [MagicTone] and [MagicDesignTokens].
class MagicToast {
  MagicToast._();

  static void show(
    BuildContext context, {
    required String message,
    MagicTone tone = MagicTone.info,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    final scheme = Theme.of(context).colorScheme;
    final colors = tone.resolve(scheme);
    final tokens = context.magicTokens;

    switch (tone) {
      case MagicTone.success:
      case MagicTone.warning:
        HapticFeedback.lightImpact();
      case MagicTone.danger:
        HapticFeedback.mediumImpact();
      case MagicTone.info:
      case MagicTone.neutral:
      case MagicTone.accent:
        break;
    }

    final resolvedIcon = icon ??
        switch (tone) {
          MagicTone.success => Icons.check_circle_outline_rounded,
          MagicTone.warning => Icons.warning_amber_rounded,
          MagicTone.danger => Icons.error_outline_rounded,
          _ => Icons.info_outline_rounded,
        };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          behavior: SnackBarBehavior.floating,
          backgroundColor: colors.background,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusMedium),
            side: BorderSide(
              color: colors.border ?? colors.foreground.withValues(alpha: 0.2),
            ),
          ),
          content: Row(
            children: <Widget>[
              Icon(resolvedIcon, color: colors.foreground, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
          action: actionLabel != null && onAction != null
              ? SnackBarAction(
                  label: actionLabel,
                  textColor: colors.foreground,
                  onPressed: onAction,
                )
              : null,
        ),
      );
  }
}
