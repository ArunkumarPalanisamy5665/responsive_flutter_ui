import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';
import 'magic_icon_button.dart';

/// A responsive carousel with dot indicators and optional desktop/tablet
/// previous/next arrow controls.
class MagicCarousel extends StatefulWidget {
  const MagicCarousel({
    super.key,
    required this.items,
    this.height = 200,
    this.viewportFraction,
  });

  final List<Widget> items;
  final double height;
  final double? viewportFraction;

  @override
  State<MagicCarousel> createState() => _MagicCarouselState();
}

class _MagicCarouselState extends State<MagicCarousel> {
  PageController? _controller;
  int _page = 0;

  double _fractionFor(BuildContext context) {
    if (widget.viewportFraction != null) return widget.viewportFraction!;
    return context.responsive<double>(
      compact: 0.9,
      medium: 0.6,
      expanded: 0.45,
    );
  }

  void _syncController() {
    final fraction = _fractionFor(context);
    if (_controller == null || _controller!.viewportFraction != fraction) {
      _controller?.dispose();
      _controller = PageController(
        initialPage: _page,
        viewportFraction: fraction,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant MagicCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final maxPage = widget.items.isEmpty ? 0 : widget.items.length - 1;
    if (_page > maxPage) {
      _page = maxPage;
    }
    _syncController();
    if (_controller != null &&
        _controller!.hasClients &&
        widget.items.isNotEmpty) {
      final current = _controller!.page?.round() ?? _page;
      if (current != _page) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _controller == null || !_controller!.hasClients) {
            return;
          }
          _controller!.jumpToPage(_page);
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    final target = index.clamp(0, widget.items.length - 1);
    _controller?.animateToPage(
      target,
      duration: context.magicTokens.normalDuration,
      curve: context.magicTokens.defaultCurve,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.magicTokens;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: widget.height,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              PageView.builder(
                controller: _controller,
                itemCount: widget.items.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: widget.items[index],
                ),
              ),
              if (!context.isCompact && widget.items.length > 1) ...<Widget>[
                PositionedDirectional(
                  start: 8,
                  child: MagicIconButton(
                    icon: Icons.chevron_left_rounded,
                    circular: true,
                    variant: MagicIconButtonVariant.outlined,
                    size: MagicIconButtonSize.sm,
                    onPressed: _page > 0 ? () => _goTo(_page - 1) : null,
                  ),
                ),
                PositionedDirectional(
                  end: 8,
                  child: MagicIconButton(
                    icon: Icons.chevron_right_rounded,
                    circular: true,
                    variant: MagicIconButtonVariant.outlined,
                    size: MagicIconButtonSize.sm,
                    onPressed: _page < widget.items.length - 1
                        ? () => _goTo(_page + 1)
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (widget.items.length > 1) ...<Widget>[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (var i = 0; i < widget.items.length; i++)
                AnimatedContainer(
                  duration: tokens.fastDuration,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page ? scheme.primary : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
