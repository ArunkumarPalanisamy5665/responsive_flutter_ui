import 'dart:convert';
import 'dart:io';

import 'package:magic_adaptive_ui_lint/src/scanner.dart';

const String _usage = '''
magic_adaptive_scan — report responsive-layout risks in a Flutter codebase.

Usage: magic_adaptive_scan [path] [options]

  path            Directory to scan. Defaults to "lib".

Options:
  --json          Emit machine-readable JSON instead of text.
  --ci            Exit with code 1 if any risk is found.
  --warnings-only Hide informational findings.
  -h, --help      Show this message.

This tool reports; it never edits your code. The right fix for a hardcoded
dimension is usually structural, and a mechanical rewrite tends to trade a
visible problem for a hidden one.
''';

Future<void> main(List<String> args) async {
  if (args.contains('-h') || args.contains('--help')) {
    stdout.write(_usage);
    return;
  }

  final asJson = args.contains('--json');
  final ciMode = args.contains('--ci');
  final warningsOnly = args.contains('--warnings-only');

  final positional = args.where((a) => !a.startsWith('-')).toList();
  final targetPath = positional.isNotEmpty ? positional.first : 'lib';
  final target = Directory(targetPath);

  if (!target.existsSync()) {
    stderr.writeln('Directory not found: $targetPath');
    exitCode = 2;
    return;
  }

  final scanner = ResponsiveScanner();
  var risks = scanner.scanDirectory(target);
  if (warningsOnly) {
    risks = risks.where((r) => r.severity == RiskSeverity.warning).toList();
  }

  if (asJson) {
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(<String, Object?>{
      'target': target.path,
      'count': risks.length,
      'risks': risks.map((r) => r.toJson()).toList(),
    }));
  } else {
    _report(target.path, risks);
  }

  if (ciMode && risks.isNotEmpty) exitCode = 1;
}

void _report(String target, List<ResponsiveRisk> risks) {
  stdout.writeln('Responsive analysis of $target\n');

  if (risks.isEmpty) {
    stdout.writeln('No responsive risks found.');
    return;
  }

  final byRule = <String, List<ResponsiveRisk>>{};
  for (final risk in risks) {
    byRule.putIfAbsent(risk.rule, () => <ResponsiveRisk>[]).add(risk);
  }

  for (final entry in byRule.entries) {
    stdout.writeln('${entry.key} (${entry.value.length})');
    for (final risk in entry.value) {
      final marker = risk.severity == RiskSeverity.warning ? '!' : '·';
      stdout.writeln('  $marker ${risk.file}:${risk.line}:${risk.column}');
      stdout.writeln('    ${risk.message}');
      stdout.writeln('    → ${risk.recommendation}');
    }
    stdout.writeln('');
  }

  final warnings =
      risks.where((r) => r.severity == RiskSeverity.warning).length;
  stdout.writeln(
    '${risks.length} risk(s): $warnings warning(s), '
    '${risks.length - warnings} info.',
  );
}
