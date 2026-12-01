import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';

/// A responsive page header that automatically adapts its alignment between
/// compact mobile and wider tablet/desktop viewports.
///
/// - On **compact** viewports: places [leading], [center], and [actions] in a
///   top bar with [headline] below it.
/// - On **tablet & desktop** viewports: aligns [headline] on the left and
///   [center], [actions], and [leading] on the right in a single row.
class MagicPageHeader extends StatelessWidget {
  const MagicPageHeader({
    super.key,
    required this.headline,
    this.leading,
    this.center,
    this.actions = const <Widget>[],
    this.compactSpacing = 14.0,
    this.actionSpacing = 10.0,
  });

  final Widget headline;
  final Widget? leading;
  final Widget? center;
  final List<Widget> actions;
  final double compactSpacing;
  final double actionSpacing;

  @override
  Widget build(BuildContext context) {
    if (context.isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (leading != null ||
              center != null ||
              actions.isNotEmpty) ...<Widget>[
            Row(
              children: <Widget>[
                if (leading != null) leading!,
                const Spacer(),
                if (center != null) center!,
                const Spacer(),
                for (var i = 0; i < actions.length; i++) ...<Widget>[
                  actions[i],
                  if (i < actions.length - 1) SizedBox(width: actionSpacing),
                ],
              ],
            ),
            SizedBox(height: compactSpacing),
          ],
          headline,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(child: headline),
        const SizedBox(width: 16),
        if (center != null) ...<Widget>[
          center!,
          SizedBox(width: actionSpacing),
        ],
        for (var i = 0; i < actions.length; i++) ...<Widget>[
          actions[i],
          if (i < actions.length - 1 || leading != null)
            SizedBox(width: actionSpacing),
        ],
        if (leading != null) leading!,
      ],
    );
  }
}
