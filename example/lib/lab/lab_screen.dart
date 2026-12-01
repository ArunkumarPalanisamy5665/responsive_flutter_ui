import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:magic_adaptive_ui/genui.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'image_compare.dart';
import 'lab_controller.dart';

/// The reference screenshots bundled with the example, used as input for the
/// screenshot workflow. They are the same files the offline benchmark uses.
const List<String> kReferenceShots = <String>[
  '01_mobile_modern_light',
  '02_mobile_modern_dark',
  '03_tablet_modern_light',
  '04_desktop_modern_light',
  '05_desktop_modern_dark',
  '06_desktop_premium_light',
  '07_desktop_minimal_light',
  '08_desktop_enterprise_dark',
  '09_desktop_grid_tab',
  '10_mobile_debug_hud',
  '11_desktop_premium_saas_light',
  '12_mobile_premium_saas_light',
  '13_desktop_premium_saas_dark',
  '14_desktop_luxury_minimal_light',
  '15_desktop_modern_fintech_light',
  '16_tablet_premium_saas_light',
];

/// A viewport the preview can be rendered at.
@immutable
class LabViewport {
  const LabViewport(this.label, this.size);

  final String label;
  final Size size;
}

const List<LabViewport> kViewports = <LabViewport>[
  LabViewport('Phone portrait', Size(390, 844)),
  LabViewport('Phone landscape', Size(844, 390)),
  LabViewport('Tablet', Size(834, 1112)),
  LabViewport('Desktop', Size(1440, 900)),
];

class LabScreen extends StatefulWidget {
  const LabScreen({super.key});

  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> with TickerProviderStateMixin {
  final LabController _c = LabController();
  late final TabController _tabs = TabController(length: 4, vsync: this);

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChange);
    // Real framework errors are captured, not simulated. Overflow and layout
    // assertions land here and are shown on the Debug tab.
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      _c.recordFrameworkError(details.exceptionAsString());
      previous?.call(details);
    };
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    _tabs.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Magic Adaptive UI lab'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabs: const <Widget>[
            Tab(text: 'Screenshot'),
            Tab(text: 'Prompt'),
            Tab(text: 'Preview'),
            Tab(text: 'Debug'),
          ],
        ),
      ),
      body: Column(
        children: <Widget>[
          _ModelBar(controller: _c),
          const Divider(height: 1),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: <Widget>[
                _ScreenshotTab(controller: _c),
                _PromptTab(controller: _c),
                _PreviewTab(controller: _c),
                _DebugTab(controller: _c),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- model bar

class _ModelBar extends StatefulWidget {
  const _ModelBar({required this.controller});

  final LabController controller;

  @override
  State<_ModelBar> createState() => _ModelBarState();
}

class _ModelBarState extends State<_ModelBar> {
  late final TextEditingController _endpoint = TextEditingController(
    text: widget.controller.endpoint,
  );
  late final TextEditingController _model = TextEditingController(
    text: widget.controller.model,
  );

  @override
  void dispose() {
    _endpoint.dispose();
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final a = c.availability;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SmartFlex(
            gap: 12,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SegmentedButton<LabBackend>(
                segments: const <ButtonSegment<LabBackend>>[
                  ButtonSegment<LabBackend>(
                    value: LabBackend.mock,
                    label: Text('Mock'),
                    icon: Icon(Icons.science_outlined),
                  ),
                  ButtonSegment<LabBackend>(
                    value: LabBackend.local,
                    label: Text('Local model'),
                    icon: Icon(Icons.dns_outlined),
                  ),
                ],
                selected: <LabBackend>{c.backend},
                onSelectionChanged: (s) => c.configure(backend: s.first),
              ),
              if (c.backend == LabBackend.local) ...<Widget>[
                SizedBox(
                  width: 260,
                  child: TextField(
                    controller: _endpoint,
                    decoration: const InputDecoration(
                      labelText: 'Endpoint',
                      isDense: true,
                      helperText: 'Ollama: http://localhost:11434/v1',
                    ),
                    onSubmitted: (v) => c.configure(endpoint: v),
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: TextField(
                    controller: _model,
                    decoration: const InputDecoration(
                      labelText: 'Model',
                      isDense: true,
                    ),
                    onSubmitted: (v) => c.configure(model: v),
                  ),
                ),
              ],
              FilledButton.tonalIcon(
                onPressed: c.probing
                    ? null
                    : () {
                        c.configure(
                          endpoint: _endpoint.text,
                          model: _model.text,
                        );
                        c.probe();
                      },
                icon: c.probing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.wifi_tethering),
                label: const Text('Check connection'),
              ),
            ],
          ),
          if (a != null) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Icon(
                  a.usable ? Icons.check_circle : Icons.error_outline,
                  size: 16,
                  color: a.usable ? scheme.primary : scheme.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    a.detail,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- screenshot

class _ScreenshotTab extends StatefulWidget {
  const _ScreenshotTab({required this.controller});

  final LabController controller;

  @override
  State<_ScreenshotTab> createState() => _ScreenshotTabState();
}

class _ScreenshotTabState extends State<_ScreenshotTab> {
  final GlobalKey _renderKey = GlobalKey();
  String _selected = kReferenceShots.last;
  Uint8List? _referenceBytes;
  ui.Image? _referenceImage;
  ImageComparison? _comparison;
  bool _comparing = false;
  String? _compareError;

  @override
  void initState() {
    super.initState();
    _load(_selected);
  }

  @override
  void dispose() {
    _referenceImage?.dispose();
    super.dispose();
  }

  Future<void> _load(String name) async {
    final data = await rootBundle.load('test/screenshots/$name.png');
    final bytes = data.buffer.asUint8List();
    final image = await decodePng(bytes);
    if (!mounted) return;
    setState(() {
      _selected = name;
      _referenceBytes = bytes;
      _referenceImage?.dispose();
      _referenceImage = image;
      _comparison = null;
      _compareError = null;
    });
  }

  /// Captures the rendered preview and compares it with the reference.
  ///
  /// This is a real measurement of the two images on screen; see
  /// `image_compare.dart`.
  Future<void> _compare() async {
    final reference = _referenceImage;
    if (reference == null) return;
    setState(() {
      _comparing = true;
      _compareError = null;
    });
    try {
      final boundary = _renderKey.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary) {
        throw StateError('nothing has been rendered yet');
      }
      final shot = await boundary.toImage(pixelRatio: 1);
      try {
        final result = await compareImages(reference, shot);
        if (mounted) setState(() => _comparison = result);
      } finally {
        shot.dispose();
      }
    } catch (e) {
      if (mounted) setState(() => _compareError = '$e');
    } finally {
      if (mounted) setState(() => _comparing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            DropdownMenu<String>(
              initialSelection: _selected,
              label: const Text('Reference screenshot'),
              onSelected: (v) {
                if (v != null) _load(v);
              },
              dropdownMenuEntries: <DropdownMenuEntry<String>>[
                for (final s in kReferenceShots)
                  DropdownMenuEntry<String>(value: s, label: s),
              ],
            ),
            FilledButton.icon(
              onPressed: c.generating || _referenceBytes == null
                  ? null
                  : () => c.generateFromScreenshot(_referenceBytes!),
              icon: c.generating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: const Text('Generate UI'),
            ),
            if (c.canCancel)
              OutlinedButton.icon(
                onPressed: c.cancel,
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('Cancel'),
              ),
            OutlinedButton.icon(
              onPressed: _comparing || c.document == null ? null : _compare,
              icon: const Icon(Icons.compare),
              label: const Text('Compare with reference'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_compareError != null)
          _Notice(text: 'Comparison failed: $_compareError', error: true),
        if (_comparison != null) _ComparisonCard(result: _comparison!),
        const SizedBox(height: 12),
        SmartFlex(
          gap: 16,
          collapseBreakpoint: 900,
          children: <Widget>[
            Expanded(
              child: _Labelled(
                title: 'Reference',
                child: _referenceBytes == null
                    ? const SizedBox(height: 200)
                    : Image.memory(_referenceBytes!, fit: BoxFit.contain),
              ),
            ),
            Expanded(
              child: _Labelled(
                title: 'Generated',
                child: RepaintBoundary(
                  key: _renderKey,
                  child: _GeneratedPane(controller: c),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _ResultSummary(controller: c),
      ],
    );
  }
}

class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({required this.result});

  final ImageComparison result;

  @override
  Widget build(BuildContext context) {
    return MagicPanel(
      title: 'Measured comparison',
      subtitle: 'Computed from the two images above, at '
          '${result.width}x${result.height} greyscale',
      child: SmartFlex(
        gap: 16,
        children: <Widget>[
          Expanded(
            child: MagicStatCard(
              label: 'SSIM (higher is closer)',
              value: result.ssim.toStringAsFixed(3),
              icon: Icons.compare,
            ),
          ),
          Expanded(
            child: MagicStatCard(
              label: 'Mean abs. error (lower is closer)',
              value: result.meanAbsoluteError.toStringAsFixed(3),
              icon: Icons.show_chart,
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ prompt

class _PromptTab extends StatefulWidget {
  const _PromptTab({required this.controller});

  final LabController controller;

  @override
  State<_PromptTab> createState() => _PromptTabState();
}

class _PromptTabState extends State<_PromptTab> {
  final TextEditingController _prompt = TextEditingController(
    text: 'A modern e-commerce dashboard with a product grid, a search bar, '
        'filters and responsive navigation.',
  );
  final TextEditingController _refine = TextEditingController(
    text: 'Add a conversion rate stat.',
  );

  @override
  void dispose() {
    _prompt.dispose();
    _refine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        TextField(
          controller: _prompt,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'Describe the screen',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilledButton.icon(
              onPressed:
                  c.generating ? null : () => c.generateFromText(_prompt.text),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Generate'),
            ),
            if (c.canCancel)
              OutlinedButton.icon(
                onPressed: c.cancel,
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('Cancel'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _refine,
          decoration: InputDecoration(
            labelText: 'Then change it',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: 'Apply',
              icon: const Icon(Icons.send),
              onPressed: c.generating || c.document == null
                  ? null
                  : () => c.refine(_refine.text),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _ResultSummary(controller: c),
        const SizedBox(height: 12),
        _Labelled(
          title: 'Result',
          child: _GeneratedPane(controller: c),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------- preview

class _PreviewTab extends StatefulWidget {
  const _PreviewTab({required this.controller});

  final LabController controller;

  @override
  State<_PreviewTab> createState() => _PreviewTabState();
}

class _PreviewTabState extends State<_PreviewTab> {
  LabViewport _viewport = kViewports.first;
  final TextEditingController _w = TextEditingController(text: '390');
  final TextEditingController _h = TextEditingController(text: '844');
  bool _custom = false;

  @override
  void dispose() {
    _w.dispose();
    _h.dispose();
    super.dispose();
  }

  Size get _size {
    if (!_custom) return _viewport.size;
    return Size(
      double.tryParse(_w.text)?.clamp(200, 4000) ?? 390,
      double.tryParse(_h.text)?.clamp(200, 4000) ?? 844,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = _size;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            for (final v in kViewports)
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
                width: 90,
                child: TextField(
                  controller: _w,
                  decoration: const InputDecoration(
                    labelText: 'Width',
                    isDense: true,
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              SizedBox(
                width: 90,
                child: TextField(
                  controller: _h,
                  decoration: const InputDecoration(
                    labelText: 'Height',
                    isDense: true,
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${size.width.round()} x ${size.height.round()} logical pixels',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        Center(
          child: Container(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            // The preview really is laid out at this size: the viewport is
            // overridden, not scaled, so reflow and overflow behave as they
            // would on a device of that size.
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: size,
                padding: EdgeInsets.zero,
                viewInsets: EdgeInsets.zero,
              ),
              child: _GeneratedPane(controller: widget.controller),
            ),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------- debug

class _DebugTab extends StatelessWidget {
  const _DebugTab({required this.controller});

  final LabController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final unsupported = c.unsupportedComponents;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        MagicPanel(
          title: 'Model',
          child: Text(
            c.availability?.detail ??
                'Not checked yet. Use "Check connection" above.',
          ),
        ),
        const SizedBox(height: 12),
        if (c.lastError != null)
          _Notice(text: 'Last error: ${c.lastError}', error: true),
        MagicPanel(
          title: 'Unsupported components',
          child: unsupported.isEmpty
              ? const Text('None in the current tree.')
              : Text(unsupported.join(', ')),
        ),
        const SizedBox(height: 12),
        MagicPanel(
          title: 'Renderer issues (${c.renderIssues.length})',
          child: c.renderIssues.isEmpty
              ? const Text('None on the last frame.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final i in c.renderIssues) Text('• $i'),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        MagicPanel(
          title: 'Framework errors (${c.frameworkErrors.length})',
          subtitle: 'Overflow and layout assertions, captured as they happen',
          child: c.frameworkErrors.isEmpty
              ? const Text('None since the lab started.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final e in c.frameworkErrors.take(10))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          e,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        MagicPanel(
          title: 'History (${c.history.length})',
          child: c.history.isEmpty
              ? const Text('Nothing generated yet.')
              : Column(
                  children: <Widget>[
                    for (final h in c.history)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(h.label),
                        subtitle: Text(
                          '${h.elapsed.inMilliseconds} ms · '
                          '${h.attempts} attempt(s) · '
                          '${h.issueCount} issue(s)'
                          '${h.tokens == null ? '' : ' · ${h.tokens} tokens'}',
                        ),
                        trailing: TextButton(
                          onPressed: () => c.restore(h),
                          child: const Text('Restore'),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        MagicPanel(
          title: 'Structure',
          child: SelectableText(
            c.outline.isEmpty ? 'Nothing generated yet.' : c.outline,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        const SizedBox(height: 12),
        MagicPanel(
          title: 'JSON',
          child: SelectableText(
            c.documentJson.isEmpty ? '—' : c.documentJson,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ shared

class _GeneratedPane extends StatelessWidget {
  const _GeneratedPane({required this.controller});

  final LabController controller;

  @override
  Widget build(BuildContext context) {
    final doc = controller.document;
    if (doc == null) {
      return const MagicEmptyState(
        title: 'Nothing generated yet',
        message: 'Pick a screenshot or describe a screen, then generate.',
        icon: Icons.auto_awesome_outlined,
      );
    }
    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: MagicUiView(
          document: doc,
          registry: controller.registry,
          data: controller.data,
          onIssues: controller.reportRenderIssues,
          onEvent: (e) => ScaffoldMessenger.maybeOf(context)
              ?.showSnackBar(SnackBar(content: Text('$e'))),
        ),
      ),
    );
  }
}

class _ResultSummary extends StatelessWidget {
  const _ResultSummary({required this.controller});

  final LabController controller;

  @override
  Widget build(BuildContext context) {
    final r = controller.lastResult;
    if (r == null) return const SizedBox.shrink();
    return MagicPanel(
      title: 'Last generation',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${r.elapsed.inMilliseconds} ms · '
            '${r.attempts.length} attempt(s)'
            '${r.totalTokens == null ? '' : ' · ${r.totalTokens} tokens'}',
          ),
          if (r.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Error: ${r.error}',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (r.issues.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('${r.issues.length} issue(s); see the Debug tab.'),
            ),
        ],
      ),
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(minHeight: 160),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).dividerColor),
            borderRadius: BorderRadius.circular(8),
          ),
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.error = false});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: error ? scheme.errorContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: error ? scheme.onErrorContainer : scheme.onSurface,
        ),
      ),
    );
  }
}
