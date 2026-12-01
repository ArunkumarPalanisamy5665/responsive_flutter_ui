import 'dart:io';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';

/// How serious a finding is.
enum RiskSeverity {
  /// Very likely to break on some real device.
  warning,

  /// Worth a look, but may be intentional.
  info,
}

/// A single responsive-layout risk found in a source file.
class ResponsiveRisk {
  ResponsiveRisk({
    required this.file,
    required this.line,
    required this.column,
    required this.rule,
    required this.message,
    required this.recommendation,
    required this.severity,
  });

  final String file;
  final int line;
  final int column;
  final String rule;
  final String message;
  final String recommendation;
  final RiskSeverity severity;

  Map<String, Object?> toJson() => <String, Object?>{
        'file': file,
        'line': line,
        'column': column,
        'rule': rule,
        'severity': severity.name,
        'message': message,
        'recommendation': recommendation,
      };

  @override
  String toString() =>
      '$file:$line:$column • [$rule] $message\n    → $recommendation';
}

/// Scans Dart sources for layout patterns that tend to break responsively.
///
/// This tool only reports. It deliberately does not rewrite code: the right
/// fix for a hardcoded dimension is usually a structural one (a `SmartFlex`, a
/// `maxWidth`, an intrinsic grid), and a mechanical substitution tends to
/// replace a visible problem with a hidden one.
class ResponsiveScanner {
  ResponsiveScanner({
    this.widthThreshold = 320.0,
    this.heightThreshold = 450.0,
    this.inflexibleChildThreshold = 3,
  });

  /// Hardcoded widths at or above this are reported.
  final double widthThreshold;

  /// Hardcoded heights at or above this are reported.
  final double heightThreshold;

  /// A horizontal [Row] with at least this many non-flexible children is
  /// reported.
  final int inflexibleChildThreshold;

  /// Scans every `.dart` file under [directory], skipping generated output.
  List<ResponsiveRisk> scanDirectory(Directory directory) {
    final risks = <ResponsiveRisk>[];
    final files = directory
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !_isGenerated(f.path))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    for (final file in files) {
      try {
        risks.addAll(scanFile(file));
      } on FileSystemException catch (e) {
        stderr.writeln('Skipped ${file.path}: ${e.message}');
      }
    }
    return risks;
  }

  static bool _isGenerated(String path) {
    return path.endsWith('.g.dart') ||
        path.endsWith('.freezed.dart') ||
        path.endsWith('.gr.dart') ||
        path.endsWith('.mocks.dart') ||
        path.contains('/.dart_tool/') ||
        path.contains('/build/');
  }

  /// Scans a single file.
  List<ResponsiveRisk> scanFile(File file) {
    final result = parseFile(
      path: file.path,
      featureSet: FeatureSet.latestLanguageVersion(),
      throwIfDiagnostics: false,
    );

    final visitor = _ResponsiveAstVisitor(
      filePath: file.path,
      lineInfo: result.lineInfo,
      widthThreshold: widthThreshold,
      heightThreshold: heightThreshold,
      inflexibleChildThreshold: inflexibleChildThreshold,
    );
    result.unit.accept(visitor);
    return visitor.risks;
  }

  /// Scans source text directly. Useful for tests.
  List<ResponsiveRisk> scanSource(String source,
      {String path = 'memory.dart'}) {
    final result = parseString(content: source, throwIfDiagnostics: false);
    final visitor = _ResponsiveAstVisitor(
      filePath: path,
      lineInfo: result.lineInfo,
      widthThreshold: widthThreshold,
      heightThreshold: heightThreshold,
      inflexibleChildThreshold: inflexibleChildThreshold,
    );
    result.unit.accept(visitor);
    return visitor.risks;
  }
}

class _ResponsiveAstVisitor extends RecursiveAstVisitor<void> {
  _ResponsiveAstVisitor({
    required this.filePath,
    required this.lineInfo,
    required this.widthThreshold,
    required this.heightThreshold,
    required this.inflexibleChildThreshold,
  });

  final String filePath;
  final LineInfo lineInfo;
  final double widthThreshold;
  final double heightThreshold;
  final int inflexibleChildThreshold;

  final List<ResponsiveRisk> risks = <ResponsiveRisk>[];

  static const Set<String> _scrollableWidgets = <String>{
    'ListView',
    'GridView',
    'CustomScrollView',
    'PageView',
    'SingleChildScrollView',
    'ReorderableListView',
  };

  static const Set<String> _flexibleWidgets = <String>{
    'Expanded',
    'Flexible',
    'Spacer',
    'SmartFlexItem',
  };

  void _add({
    required int offset,
    required String rule,
    required String message,
    required String recommendation,
    RiskSeverity severity = RiskSeverity.warning,
  }) {
    final loc = lineInfo.getLocation(offset);
    risks.add(ResponsiveRisk(
      file: filePath,
      line: loc.lineNumber,
      column: loc.columnNumber,
      rule: rule,
      message: message,
      recommendation: recommendation,
      severity: severity,
    ));
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    _inspect(node.methodName.name, node.argumentList, node.offset);
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _inspect(
        node.constructorName.type.toSource(), node.argumentList, node.offset);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    // e.g. `mq.width`, where the prefix is a plain identifier.
    _checkMediaQueryFraction(
      node: node,
      property: node.identifier.name,
      targetSource: node.prefix.toSource(),
    );
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    // e.g. `MediaQuery.of(context).size.width`, where the target is itself an
    // expression rather than a simple identifier.
    _checkMediaQueryFraction(
      node: node,
      property: node.propertyName.name,
      targetSource: node.target?.toSource() ?? '',
    );
    super.visitPropertyAccess(node);
  }

  void _inspect(String name, ArgumentList args, int offset) {
    switch (name) {
      case 'Container':
      case 'SizedBox':
        _checkFixedDimensions(name, args);
      case 'TextStyle':
        _checkFixedFontSize(args);
      case 'Row':
        _checkInflexibleChildren(args, offset, 'Row');
      case 'Column':
        _checkNestedScrollable(args, offset);
      case 'Text':
        break;
    }
  }

  // ---------------------------------------------------------------------------

  void _checkFixedDimensions(String widget, ArgumentList args) {
    for (final arg in args.arguments) {
      if (arg is! NamedExpression) continue;
      final argName = arg.name.label.name;
      final value = _literalValue(arg.expression);
      if (value == null) continue;

      if (argName == 'width' && value >= widthThreshold) {
        _add(
          offset: arg.offset,
          rule: 'fixed-width',
          message: '$widget has a hardcoded width of ${_fmt(value)}dp, which '
              'is wider than the narrowest phones in common use (320dp).',
          recommendation: 'Let the parent decide the width, or bound it with '
              'AdaptiveContainer(maxContentWidth:). If the value must scale, '
              'use ${_fmt(value)}.w(context).',
        );
      } else if (argName == 'height' && value >= heightThreshold) {
        _add(
          offset: arg.offset,
          rule: 'fixed-height',
          message: '$widget has a hardcoded height of ${_fmt(value)}dp, which '
              'will overflow short viewports and landscape phones.',
          recommendation: 'Prefer content-driven height, or wrap the subtree '
              'in a scroll view. If the value must scale, use '
              '${_fmt(value)}.h(context).',
        );
      }
    }
  }

  void _checkFixedFontSize(ArgumentList args) {
    for (final arg in args.arguments) {
      if (arg is! NamedExpression) continue;
      if (arg.name.label.name != 'fontSize') continue;
      final value = _literalValue(arg.expression);
      if (value == null) continue;

      _add(
        offset: arg.offset,
        rule: 'fixed-font-size',
        message: 'Hardcoded fontSize of ${_fmt(value)} ignores the viewport, '
            'so the same size is used on a phone and a desktop.',
        recommendation: 'Use a semantic role from the theme — '
            'Theme.of(context).textTheme, or FluidText(role:) — so the size '
            'comes from the fluid type scale. For a one-off, '
            '${_fmt(value)}.sp(context).',
        severity: RiskSeverity.info,
      );
    }
  }

  void _checkInflexibleChildren(ArgumentList args, int offset, String widget) {
    for (final arg in args.arguments) {
      if (arg is! NamedExpression) continue;
      if (arg.name.label.name != 'children') continue;
      final list = arg.expression;
      if (list is! ListLiteral) continue;

      final elements = list.elements;
      if (elements.length < inflexibleChildThreshold) continue;
      if (elements.any(_isFlexible)) continue;

      _add(
        offset: offset,
        rule: 'inflexible-row',
        message: '$widget has ${elements.length} children and none of them is '
            'flexible, so the content cannot shrink and will overflow '
            'horizontally on compact viewports.',
        recommendation: 'Wrap the children that may shrink in Expanded or '
            'Flexible, or replace the $widget with SmartFlex — which collapses '
            'to a column when space runs short, or wraps with '
            'SmartFlexMode.wrap.',
      );
    }
  }

  void _checkNestedScrollable(ArgumentList args, int offset) {
    for (final arg in args.arguments) {
      if (arg is! NamedExpression) continue;
      if (arg.name.label.name != 'children') continue;
      final list = arg.expression;
      if (list is! ListLiteral) continue;

      for (final element in list.elements) {
        final name = _constructorName(element);
        if (name == null || !_scrollableWidgets.contains(name)) continue;

        _add(
          offset: element.offset,
          rule: 'unbounded-scrollable',
          message: '$name is a direct child of a Column, which gives it '
              'unbounded height. This throws a layout error unless the '
              'scrollable shrink-wraps.',
          recommendation: 'Wrap it in Expanded (preferred), or set '
              'shrinkWrap: true with NeverScrollableScrollPhysics. For grids, '
              'SmartGrid with SmartGridSizing.intrinsic avoids the problem '
              'entirely.',
        );
      }
    }
  }

  void _checkMediaQueryFraction({
    required Expression node,
    required String property,
    required String targetSource,
  }) {
    if (property != 'width' && property != 'height') return;
    if (!targetSource.contains('size')) return;

    final parent = node.parent;
    if (parent is! BinaryExpression) return;
    if (parent.operator.lexeme != '*') return;

    final other =
        parent.leftOperand == node ? parent.rightOperand : parent.leftOperand;
    final factor = _literalValue(other);
    if (factor == null || factor >= 1.0) return;

    _add(
      offset: node.offset,
      rule: 'viewport-fraction',
      message: 'Sizing from a fraction of the whole screen '
          '(size.$property * ${_fmt(factor)}) ignores the space this widget '
          'was actually given, so it breaks inside dialogs, panes, split '
          'screens and multi-window layouts.',
      recommendation: 'Measure the real constraints with LayoutBuilder, or use '
          'AdaptiveContainer / SmartGrid / SmartFlex, which all size from '
          'their own constraints rather than the window.',
      severity: RiskSeverity.info,
    );
  }

  // ---------------------------------------------------------------------------

  static bool _isFlexible(CollectionElement element) {
    final name = _constructorName(element);
    if (name != null && _flexibleWidgets.contains(name)) return true;
    // A spread or an `if` makes the child count unknowable; do not guess.
    return element is SpreadElement || element is IfElement;
  }

  static String? _constructorName(AstNode? node) {
    if (node is InstanceCreationExpression) {
      return node.constructorName.type.toSource();
    }
    if (node is MethodInvocation) {
      final target = node.target;
      // Catches `ListView.builder(...)`, whose methodName is `builder`.
      if (target is SimpleIdentifier) return target.name;
      return node.methodName.name;
    }
    return null;
  }

  static double? _literalValue(Expression expression) {
    if (expression is DoubleLiteral) return expression.value;
    if (expression is IntegerLiteral) return expression.value?.toDouble();
    if (expression is PrefixedIdentifier || expression is SimpleIdentifier) {
      return null;
    }
    return null;
  }

  static String _fmt(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();
  }
}
