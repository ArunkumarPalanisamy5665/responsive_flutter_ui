import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// The set of widget constructors a transformation is allowed to introduce or
/// rearrange. Anything invoked that is NOT in this set is treated as
/// application logic and must survive a transformation unchanged.
const kWidgetVocabulary = <String>{
  // Flutter layout and material
  'Scaffold', 'AppBar', 'Container', 'Padding', 'Center', 'Align', 'Column',
  'Row', 'Stack', 'Positioned', 'Expanded', 'Flexible', 'SizedBox', 'Spacer',
  'Card', 'ListTile', 'Divider', 'Icon', 'Text', 'Wrap', 'ListView',
  'GridView', 'SingleChildScrollView', 'SafeArea', 'ConstrainedBox',
  'DecoratedBox', 'BoxDecoration', 'BorderRadius', 'EdgeInsets', 'Border',
  'BorderSide', 'TextStyle', 'Colors', 'Color', 'CircleAvatar', 'Material',
  'InkWell', 'NavigationBar', 'NavigationDestination', 'BottomNavigationBar',
  'BottomNavigationBarItem', 'ElevatedButton', 'FilledButton', 'TextButton',
  'OutlinedButton', 'IconButton', 'Opacity', 'ClipRRect', 'AspectRatio',
  'FittedBox', 'Theme', 'MediaQuery', 'Scrollbar', 'RoundedRectangleBorder',
  // magic_adaptive_ui
  'AdaptiveCard', 'AdaptiveText', 'AdaptiveButton', 'AdaptiveImage',
  'AdaptiveContainer', 'AdaptiveDialog', 'AdaptiveScaffold', 'SmartGrid',
  'SmartFlex', 'SmartFlexItem', 'MagicPanel', 'MagicStatCard', 'MagicBadge',
  'MagicEmptyState', 'MagicGap', 'FluidText', 'MagicThemeFactory',
  'MagicAdaptiveApp', 'ResponsiveLayout', 'MagicTone', 'MagicPreset',
};

/// A structural summary of everything in a file that is NOT presentation.
///
/// The guard's contract: a presentation-only transformation must leave this
/// fingerprint byte-identical. Anything that changes it — an altered await, a
/// dropped callback target, a renamed field, a new control-flow branch — is a
/// behavioural change, and the patch is rejected rather than reviewed.
///
/// This is a structural check, not a proof of semantic equivalence. It cannot
/// detect a change in *visual* behaviour, and it cannot know whether a widget
/// the vocabulary permits was wired to the wrong value.
class LogicFingerprint {
  LogicFingerprint({
    required this.awaits,
    required this.nonWidgetInvocations,
    required this.callbackTargets,
    required this.fieldDeclarations,
    required this.controlFlow,
    required this.navigation,
    required this.stringLiterals,
  });

  final List<String> awaits;
  final List<String> nonWidgetInvocations;
  final List<String> callbackTargets;
  final List<String> fieldDeclarations;
  final List<String> controlFlow;
  final List<String> navigation;
  final List<String> stringLiterals;

  Map<String, List<String>> get parts => <String, List<String>>{
        'awaits': awaits,
        'nonWidgetInvocations': nonWidgetInvocations,
        'callbackTargets': callbackTargets,
        'fieldDeclarations': fieldDeclarations,
        'controlFlow': controlFlow,
        'navigation': navigation,
        'stringLiterals': stringLiterals,
      };

  /// Differences against [other], as human-readable lines. Empty means the
  /// transformation is presentation-only as far as structure can tell.
  List<String> diff(LogicFingerprint other) {
    final out = <String>[];
    parts.forEach((key, mine) {
      final theirs = other.parts[key]!;
      final lost = mine.where((e) => !theirs.contains(e)).toList();
      final added = theirs.where((e) => !mine.contains(e)).toList();
      for (final l in lost) {
        out.add('REMOVED [$key] $l');
      }
      for (final a in added) {
        out.add('ADDED   [$key] $a');
      }
    });
    return out;
  }

  static LogicFingerprint of(String source) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    final v = _FingerprintVisitor();
    unit.visitChildren(v);
    for (final list in <List<String>>[
      v.awaits,
      v.nonWidget,
      v.callbacks,
      v.fields,
      v.control,
      v.navigation,
      v.strings,
    ]) {
      list.sort();
    }
    return LogicFingerprint(
      awaits: v.awaits,
      nonWidgetInvocations: v.nonWidget,
      callbackTargets: v.callbacks,
      fieldDeclarations: v.fields,
      controlFlow: v.control,
      navigation: v.navigation,
      stringLiterals: v.strings,
    );
  }
}

String _norm(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Static presentation helpers. A call like `BorderRadius.circular(4)` has a
/// lowercase method name, so a name-only check files it under application
/// logic and every card restyle is rejected as a behavioural change. The
/// target is what identifies it as presentation.
const _presentationTargets = <String>{
  'BorderRadius',
  'EdgeInsets',
  'Colors',
  'Color',
  'TextStyle',
  'Theme',
  'MediaQuery',
  'BoxDecoration',
  'Border',
  'BorderSide',
  'Alignment',
  'Offset',
  'Size',
  'Radius',
  'LinearGradient',
  'FontWeight',
  'TextAlign',
  'MainAxisAlignment',
  'CrossAxisAlignment',
  'BoxFit',
  'Icons',
  'MagicPreset',
  'MagicTone',
  'MagicThemeFactory',
  'SmartGridSizing',
};

const _callbackParams = <String>{
  'onPressed',
  'onTap',
  'onChanged',
  'onSubmitted',
  'onLongPress',
  'onDestinationSelected',
  'onSelectedIndexChange',
  'onSaved',
  'validator',
  'onEditingComplete',
  'onFieldSubmitted',
  'controller',
  'focusNode',
  'onRefresh',
  'onHorizontalDragEnd',
  'itemBuilder',
  'builder',
};

class _FingerprintVisitor extends RecursiveAstVisitor<void> {
  final awaits = <String>[];
  final nonWidget = <String>[];
  final callbacks = <String>[];
  final fields = <String>[];
  final control = <String>[];
  final navigation = <String>[];
  final strings = <String>[];

  @override
  void visitAwaitExpression(AwaitExpression node) {
    awaits.add(_norm(node.toString()));
    super.visitAwaitExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    final target = node.target?.toString();
    final full = target == null ? name : '$target.$name';

    if (full.startsWith('Navigator.') ||
        name == 'pushNamed' ||
        name == 'push' ||
        name == 'pop' ||
        name == 'go' ||
        name == 'pushReplacement') {
      navigation.add(_norm(node.toString()));
    }

    // A bare `Foo(...)` with a capitalised name is a constructor call in an
    // unresolved parse. Treat it as a widget only if the vocabulary allows it.
    final looksConstructor =
        name.isNotEmpty && name[0] == name[0].toUpperCase();
    final isWidget = looksConstructor && kWidgetVocabulary.contains(name);
    final isPresentationHelper =
        target != null && _presentationTargets.contains(target);
    if (!isWidget && !isPresentationHelper) {
      nonWidget.add(full);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final name = node.constructorName.type.toString();
    if (!kWidgetVocabulary.contains(name)) {
      nonWidget.add(name);
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitNamedExpression(NamedExpression node) {
    final label = node.name.label.name;
    if (_callbackParams.contains(label)) {
      // The bound EXPRESSION is recorded, deliberately without its parameter
      // name. Migrating BottomNavigationBar to NavigationBar renames onTap to
      // onDestinationSelected while binding the identical handler; keying on
      // the label would reject that safe rename. Keying on the expression
      // still catches the dangerous case — a handler being dropped or
      // replaced — because the expression itself changes.
      callbacks.add(_norm(node.expression.toString()));
    }
    super.visitNamedExpression(node);
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    fields.add(_norm(node.fields.toString()));
    super.visitFieldDeclaration(node);
  }

  @override
  void visitIfStatement(IfStatement node) {
    control.add('if(${_norm(node.expression.toString())})');
    super.visitIfStatement(node);
  }

  @override
  void visitForStatement(ForStatement node) {
    control.add('for(${_norm(node.forLoopParts.toString())})');
    super.visitForStatement(node);
  }

  @override
  void visitReturnStatement(ReturnStatement node) {
    // Only logic-bearing returns matter; a returned widget tree is exactly
    // what a redesign is allowed to change.
    final e = node.expression;
    if (e != null &&
        e is! MethodInvocation &&
        e is! InstanceCreationExpression) {
      control.add('return ${_norm(e.toString())}');
    }
    super.visitReturnStatement(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    // A directive's URI looks exactly like an endpoint — slashes and colons —
    // so adding the package import would otherwise be reported as a changed
    // API path. Imports are not application logic.
    if (node.parent is UriBasedDirective) {
      super.visitSimpleStringLiteral(node);
      return;
    }
    final v = node.value;
    // Endpoints, routes, keys and asset paths are logic; display copy is not.
    if (v.contains('/') || v.contains('http') || v.contains('_')) {
      strings.add(v);
    }
    super.visitSimpleStringLiteral(node);
  }
}
