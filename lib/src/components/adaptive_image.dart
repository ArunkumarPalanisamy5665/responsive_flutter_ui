import 'package:flutter/widgets.dart';
import '../extensions/context_extensions.dart';

/// An image container preserving aspect ratio while adapting to parent constraints.
class AdaptiveImage extends StatelessWidget {
  const AdaptiveImage({
    super.key,
    required this.image,
    this.aspectRatio = 16 / 9,
    this.maxWidth = 800.0,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.semanticLabel,
  });

  final ImageProvider image;
  final double aspectRatio;
  final double maxWidth;
  final BoxFit fit;

  /// Corner rounding. Defaults to the active preset's `radiusMedium`, so the
  /// image matches the cards and buttons around it instead of pinning its own
  /// value and standing out under a tight- or soft-cornered preset.
  final BorderRadius? borderRadius;

  /// Describes the image for screen readers. Supply this for images that carry
  /// meaning; leave it null for purely decorative ones.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final radius =
        borderRadius ?? BorderRadius.circular(context.magicTokens.radiusMedium);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ClipRRect(
          borderRadius: radius,
          child: Image(
            image: image,
            fit: fit,
            semanticLabel: semanticLabel,
            excludeFromSemantics: semanticLabel == null,
          ),
        ),
      ),
    );
  }
}
