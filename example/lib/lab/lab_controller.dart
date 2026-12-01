import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:magic_adaptive_ui/ai.dart';
import 'package:magic_adaptive_ui/genui.dart';

import 'mock_adapter.dart';

/// Which backend the lab is talking to.
enum LabBackend {
  /// The built-in offline mock. Always available.
  mock,

  /// A local OpenAI-compatible server, such as Ollama serving Qwen3-VL.
  local,
}

/// One entry in the refinement history.
@immutable
class LabHistoryEntry {
  const LabHistoryEntry({
    required this.label,
    required this.node,
    required this.elapsed,
    required this.issueCount,
    required this.attempts,
    this.tokens,
  });

  final String label;
  final MagicUiNode node;
  final Duration elapsed;
  final int issueCount;
  final int attempts;
  final int? tokens;
}

/// Everything the lab screen needs, kept out of the widget tree.
class LabController extends ChangeNotifier {
  LabController() {
    data = MagicUiDataModel(<String, Object?>{
      'metrics': <String, Object?>{
        'revenue': r'$48,260',
        'users': '3,842',
        'conversion': '4.7%',
        'session': '6m 12s',
      },
      'form': <String, Object?>{'email': '', 'password': '', 'terms': false},
    });
    _rebuildAdapter();
  }

  // ----------------------------------------------------------- model setup

  LabBackend backend = LabBackend.mock;
  String endpoint = 'http://localhost:11434/v1';
  String model = 'qwen3-vl:8b';

  MagicModelAdapter? _adapter;
  MagicUiGenerator? _generator;

  MagicModelAdapter get adapter => _adapter!;

  MagicModelAvailability? availability;
  bool probing = false;

  void _rebuildAdapter() {
    final previous = _adapter;
    if (previous is MagicOpenAiAdapter) previous.dispose();
    _adapter = backend == LabBackend.mock
        ? MockModelAdapter()
        : MagicOpenAiAdapter(
            config: MagicModelConfig(endpoint: endpoint, model: model),
          );
    _generator = MagicUiGenerator(adapter: _adapter!);
    availability = null;
  }

  void configure({LabBackend? backend, String? endpoint, String? model}) {
    this.backend = backend ?? this.backend;
    this.endpoint = endpoint ?? this.endpoint;
    this.model = model ?? this.model;
    _rebuildAdapter();
    notifyListeners();
  }

  /// Really contacts the configured endpoint. Nothing here is simulated.
  Future<void> probe() async {
    probing = true;
    notifyListeners();
    try {
      availability = await _adapter!.probe();
    } catch (e) {
      availability = MagicModelAvailability(
        reachable: false,
        detail: 'probe failed: $e',
      );
    } finally {
      probing = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------ generation

  late final MagicUiDataModel data;
  final MagicUiRegistry registry = magicUiCatalog();

  MagicUiDocument? document;
  MagicGenerationResult? lastResult;
  MagicCancelToken? _cancel;
  bool generating = false;
  Object? lastError;

  /// Issues reported by the renderer on the last frame it built.
  List<MagicUiIssue> renderIssues = const <MagicUiIssue>[];

  final List<LabHistoryEntry> history = <LabHistoryEntry>[];

  /// Framework errors seen while the lab was running: overflow, layout
  /// assertions, anything Flutter reports. Captured, not invented.
  final List<String> frameworkErrors = <String>[];

  bool get canCancel => generating && _cancel != null;

  void cancel() {
    _cancel?.cancel();
    notifyListeners();
  }

  void recordFrameworkError(String message) {
    frameworkErrors.insert(0, message);
    if (frameworkErrors.length > 50) frameworkErrors.removeLast();
    notifyListeners();
  }

  void reportRenderIssues(List<MagicUiIssue> issues) {
    if (_sameIssues(issues, renderIssues)) return;
    renderIssues = issues;
    notifyListeners();
  }

  static bool _sameIssues(List<MagicUiIssue> a, List<MagicUiIssue> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].toString() != b[i].toString()) return false;
    }
    return true;
  }

  Future<void> generateFromText(String description) => _generate(
        'prompt',
        () => _generator!.fromDescription(description, cancel: _cancel),
      );

  Future<void> generateFromScreenshot(Uint8List png, {String? notes}) =>
      _generate(
        'screenshot',
        () => _generator!.fromScreenshot(png, notes: notes, cancel: _cancel),
      );

  Future<void> refine(String instruction) {
    final current = document?.root;
    if (current == null) return Future<void>.value();
    return _generate(
      'refine: $instruction',
      () => _generator!.refine(current, instruction, cancel: _cancel),
    );
  }

  Future<void> _generate(
    String label,
    Future<MagicGenerationResult> Function() run,
  ) async {
    if (generating) return;
    generating = true;
    lastError = null;
    _cancel = MagicCancelToken();
    notifyListeners();

    try {
      final result = await run();
      lastResult = result;
      if (result.document.isUsable) {
        document = result.document;
        history.insert(
          0,
          LabHistoryEntry(
            label: label,
            node: result.document.root!,
            elapsed: result.elapsed,
            issueCount: result.issues.length,
            attempts: result.attempts.length,
            tokens: result.totalTokens,
          ),
        );
      }
      lastError = result.error;
    } catch (e) {
      lastError = e;
    } finally {
      generating = false;
      _cancel = null;
      notifyListeners();
    }
  }

  /// Restores an earlier tree from the history.
  void restore(LabHistoryEntry entry) {
    document = MagicUiDocument(root: entry.node);
    notifyListeners();
  }

  /// The current tree as formatted JSON, for the structure inspector.
  String get documentJson => document?.root == null
      ? ''
      : const JsonEncoder.withIndent('  ').convert(document!.root!.toJson());

  /// A compact outline of the tree, which is easier to scan than the JSON.
  String get outline {
    final root = document?.root;
    if (root == null) return '';
    final out = StringBuffer();
    void walk(MagicUiNode n, int depth) {
      out.writeln(
        '${'  ' * depth}${n.type}'
        '${n.id == null ? '' : ' #${n.id}'}'
        '${registry.contains(n.type) ? '' : '   <- not a component'}',
      );
      for (final c in n.children) {
        walk(c, depth + 1);
      }
    }

    walk(root, 0);
    return out.toString();
  }

  /// Component names the current tree uses that the registry does not have.
  List<String> get unsupportedComponents {
    final root = document?.root;
    if (root == null) return const <String>[];
    final out = <String>{};
    void walk(MagicUiNode n) {
      if (!registry.contains(n.type)) out.add(n.type);
      n.children.forEach(walk);
    }

    walk(root);
    return out.toList()..sort();
  }

  @override
  void dispose() {
    final a = _adapter;
    if (a is MagicOpenAiAdapter) a.dispose();
    data.dispose();
    super.dispose();
  }
}
