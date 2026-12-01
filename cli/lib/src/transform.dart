import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// One byte-range replacement.
class SourceEdit implements Comparable<SourceEdit> {
  SourceEdit(this.offset, this.length, this.replacement, this.rule);
  final int offset;
  final int length;
  final String replacement;
  final String rule;

  @override
  int compareTo(SourceEdit o) => offset.compareTo(o.offset);
}

class TransformResult {
  TransformResult(this.source, this.edits, this.skipped);
  final String source;
  final List<SourceEdit> edits;
  final List<String> skipped;
}

/// Widgets whose use requires the package import.
const _packageWidgets = <String>{
  'AdaptiveCard',
  'AdaptiveContainer',
  'AdaptiveText',
  'AdaptiveButton',
  'SmartGrid',
  'SmartFlex',
  'MagicPanel',
  'MagicStatCard',
  'MagicBadge',
  'MagicEmptyState',
  'FluidText',
};

const _packageImport =
    "import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';";

/// Inserts the package import if the transformed source now needs it.
///
/// Without this the engine emits code that does not compile, and the developer
/// has to finish the job by hand — which defeats the point of a one-command
/// upgrade.
String ensureImports(String source) {
  if (source.contains(_packageImport)) return source;
  if (!_packageWidgets.any((w) => RegExp('\\b$w\\s*\\(').hasMatch(source))) {
    return source;
  }
  final m =
      RegExp(r"^import\s+'package:flutter/material\.dart';", multiLine: true)
          .firstMatch(source);
  if (m == null) return '$_packageImport\n$source';
  return '${source.substring(0, m.end)}\n$_packageImport'
      '${source.substring(m.end)}';
}

/// The design facts a transformation applies, as measured from a screenshot.
class DesignSpec {
  DesignSpec({
    required this.radius,
    required this.spacing,
    required this.outlined,
  });
  final int radius;
  final int spacing;
  final bool outlined;

  static int _atLeast(int v, int floor) => v < floor ? floor : v;

  static DesignSpec fromJson(Map<String, Object?> j) => DesignSpec(
        radius: (j['radius'] as num?)?.round() ?? 12,
        // Floor the spacing. The measured gutter can come out smaller than
        // the padding being replaced, which would tighten a cramped layout
        // instead of relieving it — the exact opposite of the rule's intent.
        spacing: _atLeast((j['gutter'] as num?)?.round() ?? 16, 12),
        outlined: (j['outlined_surfaces'] as bool?) ?? true,
      );
}

/// Applies presentation-only rewrites, driven by a measured [DesignSpec].
///
/// Edits are byte-range replacements computed from the AST, never regenerated
/// source, so comments and the formatting of untouched regions survive exactly.
/// Anything the rules cannot prove safe is left alone and reported in
/// [TransformResult.skipped] rather than guessed at.
class Transformer {
  Transformer(this.spec);

  final DesignSpec spec;

  TransformResult run(String source) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    final v = _RuleVisitor(spec, source);
    unit.visitChildren(v);

    final edits = v.edits..sort();
    // Drop any edit nested inside another; applying both would corrupt the
    // outer replacement's text.
    final kept = <SourceEdit>[];
    var guard = -1;
    for (final e in edits) {
      if (e.offset < guard) {
        v.skipped.add('${e.rule}: nested inside an outer edit, skipped');
        continue;
      }
      kept.add(e);
      guard = e.offset + e.length;
    }

    final b = StringBuffer();
    var cursor = 0;
    for (final e in kept) {
      b.write(source.substring(cursor, e.offset));
      b.write(e.replacement);
      cursor = e.offset + e.length;
    }
    b.write(source.substring(cursor));
    return TransformResult(b.toString(), kept, v.skipped);
  }
}

class _RuleVisitor extends RecursiveAstVisitor<void> {
  _RuleVisitor(this.spec, this.source);
  final DesignSpec spec;
  final String source;
  final edits = <SourceEdit>[];
  final skipped = <String>[];

  NamedExpression? _arg(ArgumentList l, String name) {
    for (final a in l.arguments) {
      if (a is NamedExpression && a.name.label.name == name) return a;
    }
    return null;
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _consider(node.constructorName.type.toString(), node, node.argumentList);
    super.visitInstanceCreationExpression(node);
  }

  void _consider(String name, AstNode node, ArgumentList args) {
    // --- Rule: a hardcoded Scaffold background defeats the theme. Removing
    // it lets the preset's scaffoldBackgroundColor apply, which is what makes
    // a screen match the rest of the app instead of carrying its own grey.
    // Only a literal colour is removed: an expression may be state-driven.
    if (name == 'Scaffold') {
      final bg = _arg(args, 'backgroundColor');
      if (bg != null) {
        final expr = bg.expression.toString();
        final literal = RegExp(r'^Color\(0x[0-9A-Fa-f]+\)$').hasMatch(expr) ||
            RegExp(r'^Colors\.[A-Za-z0-9]+$').hasMatch(expr);
        if (!literal) {
          skipped.add('Scaffold at offset ${node.offset}: backgroundColor is '
              'an expression ("$expr"), which may be state-driven; kept');
        } else {
          // Swallow the trailing comma and newline so no dangling token or
          // blank line is left behind.
          var end = bg.offset + bg.length;
          while (end < source.length &&
              (source[end] == ',' || source[end] == ' ')) {
            end++;
          }
          if (end < source.length && source[end] == '\n') end++;
          edits.add(SourceEdit(bg.offset, end - bg.offset, '',
              'drop-hardcoded-scaffold-background'));
        }
      }
      // Fall through: a Scaffold may still contain other rewritable nodes.
    }

    // --- Rule: Material 3 navigation. BottomNavigationBar is the Material 2
    // widget; NavigationBar is its M3 replacement and picks up the preset's
    // navigationBarTheme. The index and the handler are spliced through
    // verbatim, so tapping behaviour is unchanged.
    if (name == 'BottomNavigationBar') {
      final idx = _arg(args, 'currentIndex');
      final onTap = _arg(args, 'onTap');
      final items = _arg(args, 'items');
      if (idx == null || onTap == null || items == null) {
        skipped.add('BottomNavigationBar at offset ${node.offset}: missing '
            'currentIndex/onTap/items, left unchanged');
        return;
      }
      final list = items.expression;
      if (list is! ListLiteral) {
        skipped.add('BottomNavigationBar at offset ${node.offset}: items is '
            'not a literal list, so destinations cannot be mapped safely');
        return;
      }
      final dests = <String>[];
      for (final el in list.elements) {
        // Read the item's arguments from the AST rather than by pattern
        // matching its text: an icon expression can contain commas and
        // nested parentheses, which no regex handles reliably.
        ArgumentList? itemArgs;
        if (el is InstanceCreationExpression &&
            el.constructorName.type.toString() == 'BottomNavigationBarItem') {
          itemArgs = el.argumentList;
        } else if (el is MethodInvocation &&
            el.methodName.name == 'BottomNavigationBarItem') {
          itemArgs = el.argumentList;
        }
        if (itemArgs == null) {
          skipped.add('BottomNavigationBar at offset ${node.offset}: an item '
              'is not a literal BottomNavigationBarItem, left unchanged');
          return;
        }
        final icon = _arg(itemArgs, 'icon');
        final label = _arg(itemArgs, 'label');
        if (icon == null || label == null) {
          skipped.add('BottomNavigationBar at offset ${node.offset}: an item '
              'lacks an icon or label, left unchanged');
          return;
        }
        final activeIcon = _arg(itemArgs, 'activeIcon');
        final parts = <String>[
          'icon: ${icon.expression}',
          if (activeIcon != null) 'selectedIcon: ${activeIcon.expression}',
          'label: ${label.expression}',
        ];
        dests.add('NavigationDestination(${parts.join(', ')})');
      }
      edits.add(SourceEdit(
        node.offset,
        node.length,
        'NavigationBar(\n'
            '  selectedIndex: ${idx.expression},\n'
            '  onDestinationSelected: ${onTap.expression},\n'
            '  destinations: <Widget>[\n'
            '${dests.map((d) => '    $d,').join('\n')}\n'
            '  ],\n'
            ')',
        'bottom-nav-to-m3',
      ));
      return;
    }

    // --- Rule: ElevatedButton is the Material 2 emphasis button; FilledButton
    // is the M3 primary action. onPressed and child pass through untouched.
    if (name == 'ElevatedButton') {
      final onPressed = _arg(args, 'onPressed');
      final child = _arg(args, 'child');
      if (onPressed == null || child == null) return;
      if (_arg(args, 'style') != null) {
        skipped.add('ElevatedButton at offset ${node.offset}: carries an '
            'explicit style, which may be deliberate; left unchanged');
        return;
      }
      edits.add(SourceEdit(
        node.offset,
        node.length,
        'FilledButton(\n'
            '  onPressed: ${onPressed.expression},\n'
            '  child: ${child.expression},\n'
            ')',
        'elevated-to-filled-button',
      ));
      return;
    }

    // --- Rule: a Container whose only purpose is a rounded coloured box is a
    // card. Rewrite it to AdaptiveCard so it inherits the preset's radius,
    // surface colour and hairline instead of hardcoding them.
    if (name == 'Container') {
      final deco = _arg(args, 'decoration');
      final child = _arg(args, 'child');
      if (deco == null || child == null) return;

      final decoSrc = deco.expression.toString();
      if (!decoSrc.startsWith('BoxDecoration')) return;

      // Only a plain fill+radius box qualifies. Gradients, images, borders and
      // shadows carry intent this rule cannot faithfully reproduce.
      for (final risky in <String>[
        'gradient',
        'image',
        'boxShadow',
        'border:',
        'shape:'
      ]) {
        if (decoSrc.contains(risky)) {
          skipped.add(
              'Container at offset ${node.offset}: decoration uses "$risky", '
              'which AdaptiveCard would not reproduce faithfully');
          return;
        }
      }

      final padding = _arg(args, 'padding');
      final width = _arg(args, 'width');
      final height = _arg(args, 'height');
      final margin = _arg(args, 'margin');
      if (width != null || height != null) {
        skipped.add(
            'Container at offset ${node.offset}: has an explicit size, which '
            'may be deliberate; left unchanged');
        return;
      }

      final parts = <String>[];
      if (padding != null) parts.add('padding: ${padding.expression}');
      if (margin != null) parts.add('margin: ${margin.expression}');
      parts.add('child: ${child.expression}');

      edits.add(SourceEdit(
        node.offset,
        node.length,
        'AdaptiveCard(\n  ${parts.join(',\n  ')},\n)',
        'container-to-adaptive-card',
      ));
      return;
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // --- Rule: cramped uniform padding is the clearest "unstyled" tell.
    // Lift EdgeInsets.all(n) to the spacing measured from the reference, but
    // only when n is small: a large value was almost certainly chosen on
    // purpose, and overwriting it would be a design decision, not a fix.
    if (node.target?.toString() == 'EdgeInsets' &&
        node.methodName.name == 'all' &&
        node.argumentList.arguments.length == 1) {
      final arg = node.argumentList.arguments.single;
      final value = double.tryParse(arg.toString());
      if (value != null && value > 0 && value < 12 && value != spec.spacing) {
        edits.add(SourceEdit(
          arg.offset,
          arg.length,
          '${spec.spacing}.0',
          'padding-to-spec',
        ));
      } else if (value != null && value >= 12) {
        skipped.add('EdgeInsets.all($value) at offset ${node.offset}: '
            'already generous, treated as deliberate');
      }
    }
    _consider(node.methodName.name, node, node.argumentList);
    _super(node);
  }

  void _super(MethodInvocation node) => super.visitMethodInvocation(node);
}
