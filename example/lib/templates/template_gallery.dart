import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'template_registry.dart';

/// Viewports the gallery can preview a template at.
@immutable
class GalleryViewport {
  const GalleryViewport(this.label, this.size);

  final String label;
  final Size size;
}

const List<GalleryViewport> kGalleryViewports = <GalleryViewport>[
  GalleryViewport('Small phone', Size(320, 568)),
  GalleryViewport('Phone', Size(390, 844)),
  GalleryViewport('Phone landscape', Size(844, 390)),
  GalleryViewport('Tablet', Size(834, 1112)),
  GalleryViewport('Desktop', Size(1440, 900)),
];

/// Browse the six premium templates, preview them at any viewport, and
/// switch theme.
///
/// Every control here does something real. A template that has not been
/// built says so and lists what it is waiting for; it does not render a
/// decorative stand-in that could be mistaken for the finished screen.
class TemplateGallery extends StatefulWidget {
  const TemplateGallery({super.key});

  @override
  State<TemplateGallery> createState() => _TemplateGalleryState();
}

class _TemplateGalleryState extends State<TemplateGallery> {
  final MasterDetailController<String> _selection =
      MasterDetailController<String>(initial: kTemplates.first.id);

  GalleryViewport? _viewport;
  Brightness? _brightnessOverride;
  bool _custom = false;
  final TextEditingController _w = TextEditingController(text: '900');
  final TextEditingController _h = TextEditingController(text: '700');

  /// Framework errors raised while a template was on screen.
  final List<String> _errors = <String>[];

  @override
  void initState() {
    super.initState();
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (mounted) {
        setState(() {
          _errors.insert(0, details.exceptionAsString().split('\n').first);
          if (_errors.length > 20) _errors.removeLast();
        });
      }
      previous?.call(details);
    };
  }

  @override
  void dispose() {
    _selection.dispose();
    _w.dispose();
    _h.dispose();
    super.dispose();
  }

  Size? get _previewSize {
    if (_custom) {
      return Size(
        double.tryParse(_w.text)?.clamp(240, 4000) ?? 900,
        double.tryParse(_h.text)?.clamp(240, 4000) ?? 700,
      );
    }
    return _viewport?.size;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Premium templates'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Toggle light and dark',
            icon: Icon(
              _brightnessOverride == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () => setState(() {
              _brightnessOverride = _brightnessOverride == Brightness.dark
                  ? Brightness.light
                  : Brightness.dark;
            }),
          ),
        ],
      ),
      body: AdaptiveMasterDetail<String>(
        controller: _selection,
        detailTitle: (id) => templateById(id).title,
        master: (context, select) => ListView(
          children: <Widget>[
            for (final t in kTemplates)
              ListTile(
                selected: _selection.selected == t.id,
                leading: Icon(
                  t.isReady ? Icons.check_circle_outline : Icons.image_outlined,
                  color: t.isReady
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline,
                ),
                title: Text(t.title),
                subtitle: Text(t.summary),
                onTap: () => select(t.id),
              ),
          ],
        ),
        placeholder: (context) => const Center(child: Text('Pick a template')),
        detail: (context, id) => _TemplateDetail(
          template: templateById(id),
          viewport: _previewSize,
          brightnessOverride: _brightnessOverride,
          errors: _errors,
          controls: _controls(),
        ),
      ),
    );
  }

  Widget _controls() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        ChoiceChip(
          label: const Text('Fit window'),
          selected: !_custom && _viewport == null,
          onSelected: (_) => setState(() {
            _custom = false;
            _viewport = null;
          }),
        ),
        for (final v in kGalleryViewports)
          ChoiceChip(
            label: Text(v.label),
            selected: !_custom && _viewport == v,
            onSelected: (_) => setState(() {
              _custom = false;
              _viewport = v;
            }),
          ),
        ChoiceChip(
          label: const Text('Custom'),
          selected: _custom,
          onSelected: (_) => setState(() => _custom = true),
        ),
        if (_custom) ...<Widget>[
          SizedBox(
            width: 92,
            child: TextField(
              controller: _w,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Width',
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            width: 92,
            child: TextField(
              controller: _h,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Height',
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ],
    );
  }
}

class _TemplateDetail extends StatelessWidget {
  const _TemplateDetail({
    required this.template,
    required this.viewport,
    required this.brightnessOverride,
    required this.errors,
    required this.controls,
  });

  final MagicTemplate template;
  final Size? viewport;
  final Brightness? brightnessOverride;
  final List<String> errors;
  final Widget controls;

  @override
  Widget build(BuildContext context) {
    final brightness = brightnessOverride ??
        template.preferredBrightness ??
        Theme.of(context).brightness;

    final content = Theme(
      data: MagicThemeFactory.createTheme(
        preset: template.preferredPreset,
        brightness: brightness,
      ),
      child: Builder(
        builder: (themed) => template.isReady
            ? template.builder!(themed)
            : _AwaitingReference(template: template),
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Text(template.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(template.summary, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        controls,
        const SizedBox(height: 16),
        Center(
          child: viewport == null
              ? _frame(context, content, null)
              : _frame(context, content, viewport),
        ),
        if (errors.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          MagicPanel(
            title: 'Rendering errors (${errors.length})',
            subtitle: 'Captured from the framework while the gallery ran',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final e in errors.take(6))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      e,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _frame(BuildContext context, Widget child, Size? size) {
    final framed = Container(
      width: size?.width,
      height: size?.height,
      constraints: size == null ? const BoxConstraints(minHeight: 320) : null,
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: size == null
          ? child
          // Laid out at the chosen size, not scaled to it, so reflow and
          // overflow behave as they would on a device that shape.
          : MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: size,
                padding: EdgeInsets.zero,
                viewInsets: EdgeInsets.zero,
              ),
              child: child,
            ),
    );
    return size != null && size.width > 900
        ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: framed)
        : framed;
  }
}

class _AwaitingReference extends StatelessWidget {
  const _AwaitingReference({required this.template});

  final MagicTemplate template;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.surface,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.image_not_supported_outlined,
            size: 40,
            color: scheme.outline,
          ),
          const SizedBox(height: 14),
          Text(
            'Reference image not supplied',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: scheme.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            'The brief names six reference images as the primary visual '
            'design references for these templates. They were not attached, '
            'so this one has not been built. Nothing is drawn here rather '
            'than a stand-in that could be mistaken for the finished screen.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Text(
            'Waiting to implement:',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          for (final r in template.requirements)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '•  $r',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}
