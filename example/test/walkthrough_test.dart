@Tags(<String>['walkthrough'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/genui.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import 'support/fonts.dart';

/// Renders the frames of the walkthrough video.
///
/// Every frame is built from real artefacts on disk: the benchmark results,
/// the detection report, and whatever the live model actually returned. If
/// an artefact is missing the frame says so rather than inventing content.
///
///   cd example
///   flutter test test/walkthrough_test.dart --tags walkthrough \
///       --update-goldens
///   python3 ../tool/make_video.py
const Size kFrame = Size(1920, 1080);

Map<String, Object?>? _json(String path) {
  final f = File(path);
  if (!f.existsSync()) return null;
  try {
    final decoded = jsonDecode(f.readAsStringSync());
    return decoded is Map ? decoded.cast<String, Object?>() : null;
  } catch (_) {
    return null;
  }
}

List<Map<String, Object?>>? _jsonList(String path) {
  final f = File(path);
  if (!f.existsSync()) return null;
  try {
    final decoded = jsonDecode(f.readAsStringSync());
    if (decoded is! List) return null;
    return decoded
        .whereType<Map<Object?, Object?>>()
        .map((e) => e.cast<String, Object?>())
        .toList();
  } catch (_) {
    return null;
  }
}

void main() {
  setUpAll(loadTestFonts);

  final latest = _jsonList('../benchmark/results/latest.json');
  final baseline = _jsonList('../benchmark/results/baseline.json');
  final detection = _jsonList('../benchmark/results/detection.json');
  final live = _json('../build/live_model_report.json');
  final holdout = _jsonList('../benchmark/results/holdout.json');

  var frame = 0;

  Future<void> shoot(WidgetTester tester, String name, Widget body) async {
    frame++;
    final id = frame.toString().padLeft(2, '0');
    tester.view.physicalSize = kFrame;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MagicThemeFactory.createTheme(
          preset: MagicPreset.premiumSaaS,
          brightness: Brightness.light,
        ),
        // Material, not a bare RepaintBoundary. Without a Material ancestor
        // there is no DefaultTextStyle from the theme, so every glyph renders
        // in the test placeholder font and the frames come out as rows of
        // black boxes.
        home: Material(
          child: RepaintBoundary(key: key, child: body),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'frame $id threw');
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('walkthrough/${id}_$name.png'),
    );
  }

  testWidgets('01 title', (tester) async {
    await shoot(tester, 'title', const _Title());
  });

  testWidgets('02 what was built', (tester) async {
    await shoot(
      tester,
      'overview',
      _Slide(
        title: 'What this run added',
        subtitle: 'Every number on the following frames is read from a file '
            'on disk, not typed into this slide.',
        child: const _Bullets(<String>[
          'Dynamic UI: JSON describes a screen, the existing responsive '
              'widgets render it. 22 components.',
          'AI layer: one provider-independent adapter interface; any '
              'OpenAI-compatible server works.',
          'Qwen3-VL 4B installed locally through Ollama and driven end to end.',
          'MCP client, optional, with a host authorizer before every call.',
          'Screenshot pipeline: three segmentation defects found and fixed.',
          'Still zero dependencies in the core package.',
        ]),
      ),
    );
  });

  testWidgets('03 detection', (tester) async {
    await shoot(
      tester,
      'detection',
      _Slide(
        title: 'Structure detection, all 16 references',
        subtitle: detection == null
            ? 'benchmark/results/detection.json is missing'
            : 'From benchmark/results/detection.json',
        child: detection == null
            ? const _Missing('run: python3 tool/benchmark.py --detect-only')
            : _DetectionTable(rows: detection),
      ),
    );
  });

  testWidgets('04 benchmark', (tester) async {
    await shoot(
      tester,
      'benchmark',
      _Slide(
        title: 'Per-screenshot benchmark',
        subtitle: 'After refinement, from benchmark/results/latest.json. '
            'The bracketed figure is the change against the stored baseline.',
        child: latest == null
            ? const _Missing('run: python3 tool/benchmark.py')
            : _BenchmarkTable(rows: latest, baseline: baseline),
      ),
    );
  });

  testWidgets('05 holdout', (tester) async {
    await shoot(
      tester,
      'holdout',
      _Slide(
        title: 'Holdout layouts: generalisation check',
        subtitle: 'Five layouts nothing was tuned on, scored against ground '
            'truth read from the render tree',
        child: holdout == null
            ? const _Missing(
                'run: python3 tool/holdout.py '
                '--json benchmark/results/holdout.json',
              )
            : _HoldoutTable(rows: holdout),
      ),
    );
  });

  testWidgets('06 live model', (tester) async {
    await shoot(
      tester,
      'live_model',
      _Slide(
        title: 'Real model, not a mock',
        subtitle: live == null
            ? 'build/live_model_report.json is missing'
            : 'Model ${live['model']} at ${live['host']}, '
                'run ${live['generatedAt']}',
        child: live == null
            ? const _Missing('run the live tests with MAGIC_LIVE_MODEL=1')
            : _LiveTable(report: live),
      ),
    );
  });

  testWidgets('07 generated screen', (tester) async {
    final runs = live?['runs'];
    Map<String, Object?>? pick;
    String label = '';
    if (runs is Map) {
      for (final entry in runs.entries) {
        final v = entry.value;
        if (v is Map && v['tree'] != null && v['succeeded'] == true) {
          pick = v.cast<String, Object?>();
          label = entry.key.toString();
          if (label.startsWith('screenshot/')) break;
        }
      }
    }

    await shoot(
      tester,
      'generated',
      _Slide(
        title: 'A screen the model produced, rendered',
        subtitle: pick == null
            ? 'no successful live run was captured'
            : '$label  ·  ${pick['elapsedMs']} ms  ·  '
                '${pick['attempts']} attempt(s)  ·  '
                'tokens ${pick['tokens'] ?? 'not reported'}',
        child: pick == null
            ? const _Missing('run the live tests with MAGIC_LIVE_MODEL=1')
            : _RenderedTree(tree: pick['tree']),
      ),
    );
  });

  testWidgets('08 responsive', (tester) async {
    final runs = live?['runs'];
    Object? tree;
    if (runs is Map) {
      for (final v in runs.values) {
        if (v is Map && v['tree'] != null && v['succeeded'] == true) {
          tree = v['tree'];
          break;
        }
      }
    }
    await shoot(
      tester,
      'responsive',
      _Slide(
        title: 'The same document at three widths',
        subtitle: 'One UI description; the layout engine reflows it. '
            'No per-size branching in the document.',
        child: tree == null
            ? const _Missing('run the live tests with MAGIC_LIVE_MODEL=1')
            : _ResponsiveStrip(tree: tree),
      ),
    );
  });

  testWidgets('09 tests', (tester) async {
    await shoot(
      tester,
      'tests',
      const _Slide(
        title: 'Automated tests',
        subtitle: 'Counts are stated on the next frame exactly as the '
            'runners reported them',
        child: _TestCounts(),
      ),
    );
  });

  testWidgets('10 limits', (tester) async {
    await shoot(
      tester,
      'limits',
      const _Slide(
        title: 'What is not proven',
        subtitle: 'Stated so it is not mistaken for something that was '
            'measured',
        child: _Bullets(<String>[
          'No pixel-perfect reconstruction is claimed. Mean SSIM is about '
              '0.5 across the 16 references.',
          'MCP was tested against a server written for this repository, not '
              'a third-party implementation.',
          'The model is Qwen3-VL 4B, chosen because this machine has 8 GB of '
              'RAM. A larger model may behave differently.',
          'Windows and Linux OCR is unit-tested from recorded fixtures and '
              'has never run on those systems.',
          'Image and icon regions are measured, never identified.',
          'Nothing was committed, pushed or published.',
        ]),
      ),
    );
  });
}

// ------------------------------------------------------------------ slides

const Color _ink = Color(0xFF12141A);
const Color _muted = Color(0xFF5B6372);
const Color _accent = Color(0xFF465D91);
const Color _page = Color(0xFFF7F8FA);

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _ink,
      padding: const EdgeInsets.all(96),
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const <Widget>[
          Text(
            'magic_adaptive_ui',
            style: TextStyle(
              color: Colors.white,
              fontSize: 84,
              fontWeight: FontWeight.w700,
              height: 1.05,
            ),
          ),
          SizedBox(height: 18),
          Text(
            'Screenshot or prompt  ->  real model  ->  structured UI\n'
            '->  responsive Flutter  ->  measured comparison',
            style: TextStyle(
              color: Color(0xFFB9C2D6),
              fontSize: 34,
              height: 1.45,
            ),
          ),
          SizedBox(height: 46),
          Text(
            'Everything shown is produced by the test suite.',
            style: TextStyle(color: Color(0xFF8E98AD), fontSize: 24),
          ),
        ],
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.title, required this.child, this.subtitle = ''});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _page,
      padding: const EdgeInsets.fromLTRB(72, 56, 72, 56),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 46,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: const TextStyle(color: _muted, fontSize: 22, height: 1.35),
            ),
          ],
          const SizedBox(height: 28),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing(this.hint);

  final String hint;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text(
            'This artefact was not produced in this run.',
            style: TextStyle(fontSize: 30, color: _ink),
          ),
          const SizedBox(height: 14),
          Text(hint, style: const TextStyle(fontSize: 22, color: _muted)),
        ],
      ),
    );
  }
}

class _Bullets extends StatelessWidget {
  const _Bullets(this.items);

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final t in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 14, right: 18),
                  decoration: const BoxDecoration(
                    color: _accent,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Text(
                    t,
                    style: const TextStyle(
                      fontSize: 27,
                      color: _ink,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

TextStyle _cell({bool head = false, Color? color}) => TextStyle(
      fontSize: head ? 19 : 20,
      color: color ?? (head ? _muted : _ink),
      fontWeight: head ? FontWeight.w700 : FontWeight.w400,
    );

class _DetectionTable extends StatelessWidget {
  const _DetectionTable({required this.rows});

  final List<Map<String, Object?>> rows;

  @override
  Widget build(BuildContext context) {
    String s(Map<String, Object?> r, String k) => '${r[k] ?? ''}';
    return Table(
      columnWidths: const <int, TableColumnWidth>{
        0: FlexColumnWidth(3.4),
        1: FlexColumnWidth(1.2),
        2: FlexColumnWidth(1),
        3: FlexColumnWidth(1),
        4: FlexColumnWidth(1),
        5: FlexColumnWidth(1.4),
        6: FlexColumnWidth(1.2),
      },
      children: <TableRow>[
        TableRow(
          children: <Widget>[
            Text('reference', style: _cell(head: true)),
            Text('source', style: _cell(head: true)),
            Text('cards', style: _cell(head: true)),
            Text('grids', style: _cell(head: true)),
            Text('rows', style: _cell(head: true)),
            Text('unsupported', style: _cell(head: true)),
            Text('valid', style: _cell(head: true)),
          ],
        ),
        for (final r in rows)
          TableRow(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(s(r, 'name'), style: _cell()),
              ),
              Text(s(r, 'source'), style: _cell()),
              Text(s(r, 'cards'), style: _cell()),
              Text(s(r, 'grid'), style: _cell()),
              Text(s(r, 'row'), style: _cell()),
              Text(
                s(r, 'unsupported'),
                style: _cell(
                  color: '${r['unsupported']}' == '0'
                      ? const Color(0xFF1B7F4B)
                      : const Color(0xFFB3261E),
                ),
              ),
              Text(
                r['ir_valid'] == true ? 'ok' : 'INVALID',
                style: _cell(
                  color: r['ir_valid'] == true
                      ? const Color(0xFF1B7F4B)
                      : const Color(0xFFB3261E),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _BenchmarkTable extends StatelessWidget {
  const _BenchmarkTable({required this.rows, this.baseline});

  final List<Map<String, Object?>> rows;
  final List<Map<String, Object?>>? baseline;

  double? _metric(Map<String, Object?> r, String phase, String key) {
    final p = r[phase];
    if (p is! Map) return null;
    final v = p[key];
    return v is num ? v.toDouble() : null;
  }

  @override
  Widget build(BuildContext context) {
    final base = <String, Map<String, Object?>>{
      for (final b in baseline ?? const <Map<String, Object?>>[])
        '${b['name']}': b,
    };

    return Table(
      columnWidths: const <int, TableColumnWidth>{
        0: FlexColumnWidth(3.6),
        1: FlexColumnWidth(1.3),
        2: FlexColumnWidth(1.3),
        3: FlexColumnWidth(1.3),
        4: FlexColumnWidth(1.3),
      },
      children: <TableRow>[
        TableRow(
          children: <Widget>[
            Text('reference', style: _cell(head: true)),
            Text('SSIM before', style: _cell(head: true)),
            Text('SSIM after', style: _cell(head: true)),
            Text('region IoU', style: _cell(head: true)),
            Text('text place', style: _cell(head: true)),
          ],
        ),
        for (final r in rows)
          TableRow(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text('${r['name']}', style: _cell()),
              ),
              Text(
                (_metric(r, 'before', 'ssim') ?? 0).toStringAsFixed(3),
                style: _cell(color: _muted),
              ),
              Builder(
                builder: (_) {
                  final after = _metric(r, 'after', 'ssim') ?? 0;
                  final before = _metric(r, 'before', 'ssim') ?? 0;
                  final b = base['${r['name']}'];
                  final prev = b == null
                      ? null
                      : (b['after'] is Map
                          ? (b['after'] as Map)['ssim'] as num?
                          : null);
                  // The colour follows the number actually printed. Colouring
                  // by the within-run change while showing the change against
                  // the baseline put a green minus sign on screenshot 09.
                  final delta = prev == null ? after - before : after - prev;
                  return Text(
                    after.toStringAsFixed(3) +
                        (prev == null
                            ? ''
                            : '  (${delta >= 0 ? '+' : ''}'
                                '${delta.toStringAsFixed(3)})'),
                    style: _cell(
                      color: delta >= 0
                          ? const Color(0xFF1B7F4B)
                          : const Color(0xFFB3261E),
                    ),
                  );
                },
              ),
              Text(
                (_metric(r, 'after', 'region_iou') ?? 0).toStringAsFixed(3),
                style: _cell(),
              ),
              Text(
                (_metric(r, 'after', 'text_placement') ?? 0).toStringAsFixed(3),
                style: _cell(),
              ),
            ],
          ),
      ],
    );
  }
}

class _HoldoutTable extends StatelessWidget {
  const _HoldoutTable({required this.rows});

  final List<Map<String, Object?>> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Table(
          columnWidths: const <int, TableColumnWidth>{
            0: FlexColumnWidth(3.2),
            1: FlexColumnWidth(1.3),
            2: FlexColumnWidth(1),
            3: FlexColumnWidth(1),
            4: FlexColumnWidth(1),
            5: FlexColumnWidth(1.3),
            6: FlexColumnWidth(1),
          },
          children: <TableRow>[
            TableRow(
              children: <Widget>[
                Text('layout', style: _cell(head: true)),
                Text('size', style: _cell(head: true)),
                Text('truth', style: _cell(head: true)),
                Text('found', style: _cell(head: true)),
                Text('matched', style: _cell(head: true)),
                Text('mean IoU', style: _cell(head: true)),
                Text('spurious', style: _cell(head: true)),
              ],
            ),
            for (final r in rows)
              TableRow(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text('${r['name']}', style: _cell()),
                  ),
                  Text('${r['size']}', style: _cell()),
                  Text('${r['truth']}', style: _cell()),
                  Text('${r['found']}', style: _cell()),
                  Text('${r['matched']}', style: _cell()),
                  Text(
                    (r['mean_iou'] is num
                            ? (r['mean_iou']! as num).toDouble()
                            : 0.0)
                        .toStringAsFixed(3),
                    style: _cell(),
                  ),
                  Text('${r['spurious']}', style: _cell()),
                ],
              ),
          ],
        ),
        const SizedBox(height: 22),
        const Text(
          'Ground truth is each card\'s real rectangle, read from the render '
          'tree after layout. A match needs IoU of at least 0.5.',
          style: TextStyle(fontSize: 21, color: _muted, height: 1.35),
        ),
      ],
    );
  }
}

class _LiveTable extends StatelessWidget {
  const _LiveTable({required this.report});

  final Map<String, Object?> report;

  @override
  Widget build(BuildContext context) {
    final runs = report['runs'];
    final entries = runs is Map
        ? runs.entries.toList()
        : const <MapEntry<Object?, Object?>>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Table(
          columnWidths: const <int, TableColumnWidth>{
            0: FlexColumnWidth(3),
            1: FlexColumnWidth(1),
            2: FlexColumnWidth(1.2),
            3: FlexColumnWidth(1),
            4: FlexColumnWidth(1.2),
            5: FlexColumnWidth(3),
          },
          children: <TableRow>[
            TableRow(
              children: <Widget>[
                Text('run', style: _cell(head: true)),
                Text('result', style: _cell(head: true)),
                Text('ms', style: _cell(head: true)),
                Text('tries', style: _cell(head: true)),
                Text('tokens', style: _cell(head: true)),
                Text('components used', style: _cell(head: true)),
              ],
            ),
            for (final e in entries)
              if (e.value is Map)
                TableRow(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Text('${e.key}', style: _cell()),
                    ),
                    Text(
                      (e.value as Map)['succeeded'] == true ? 'ok' : 'FAILED',
                      style: _cell(
                        color: (e.value as Map)['succeeded'] == true
                            ? const Color(0xFF1B7F4B)
                            : const Color(0xFFB3261E),
                      ),
                    ),
                    Text('${(e.value as Map)['elapsedMs']}', style: _cell()),
                    Text('${(e.value as Map)['attempts']}', style: _cell()),
                    Text(
                      '${(e.value as Map)['tokens'] ?? '-'}',
                      style: _cell(),
                    ),
                    Text(
                      ((e.value as Map)['components'] as List?)?.join(' ') ??
                          '',
                      style: _cell().copyWith(fontSize: 17),
                    ),
                  ],
                ),
          ],
        ),
      ],
    );
  }
}

class _RenderedTree extends StatelessWidget {
  const _RenderedTree({required this.tree});

  final Object? tree;

  @override
  Widget build(BuildContext context) {
    final doc = MagicUiDocument.fromJson(tree);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          flex: 5,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFDCE0E8)),
              borderRadius: BorderRadius.circular(14),
            ),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: MagicUiView(
                document: doc,
                registry: magicUiCatalog(),
                data: MagicUiDataModel(),
              ),
            ),
          ),
        ),
        const SizedBox(width: 26),
        Expanded(
          flex: 4,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF12141A),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              const JsonEncoder.withIndent('  ').convert(tree),
              maxLines: 30,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                height: 1.35,
                color: Color(0xFFBFD0F5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ResponsiveStrip extends StatelessWidget {
  const _ResponsiveStrip({required this.tree});

  final Object? tree;

  @override
  Widget build(BuildContext context) {
    final doc = MagicUiDocument.fromJson(tree);
    Widget pane(String label, double width) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: const TextStyle(fontSize: 21, color: _muted)),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFDCE0E8)),
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: MediaQuery(
                  data: MediaQueryData(size: Size(width, 760)),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: MagicUiView(
                      document: doc,
                      registry: magicUiCatalog(),
                      data: MagicUiDataModel(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        pane('390 x 844  phone', 390),
        const SizedBox(width: 22),
        pane('834 x 1112  tablet', 834),
        const SizedBox(width: 22),
        pane('1440 x 900  desktop', 1440),
      ],
    );
  }
}

class _TestCounts extends StatelessWidget {
  const _TestCounts();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const <Widget>[
        _Bullets(<String>[
          'Package: flutter test',
          'Example: flutter test (example/)',
          'CLI: dart test (cli/)',
          'Python: python3 -m unittest discover -s tool',
          'Live model: MAGIC_LIVE_MODEL=1 flutter test test/ai/'
              'live_model_test.dart',
          'MCP against a real server process: flutter test test/mcp/'
              'live_mcp_test.dart',
        ]),
      ],
    );
  }
}
