import 'dart:io';
import 'dart:isolate';

/// CLI helper to list or copy editable `magic_adaptive_ui` screen templates
/// into a developer's application (`dart run magic_adaptive_ui:template add <name>`).
Future<void> main(List<String> args) async {
  const available = <String>[
    'login',
    'otp',
    'dashboard',
    'list_detail',
    'profile',
    'settings',
  ];

  if (args.isEmpty || args.first == 'list') {
    stdout.writeln('Available templates: ${available.join(', ')}');
    stdout.writeln(
      'Usage: dart run magic_adaptive_ui:template add <name> [--out lib/screens] [--force]',
    );
    return;
  }

  if (args.first != 'add' || args.length < 2) {
    stderr.writeln('Unknown command. Use `list` or `add <name>`.');
    exitCode = 64;
    return;
  }

  final name = args[1];
  if (!available.contains(name)) {
    stderr.writeln(
      'Unknown template "$name". Available: ${available.join(', ')}',
    );
    exitCode = 64;
    return;
  }

  var outBase = 'lib/screens';
  var force = false;
  for (var i = 2; i < args.length; i++) {
    if (args[i] == '--out' && i + 1 < args.length) {
      outBase = args[++i];
    } else if (args[i] == '--force') {
      force = true;
    }
  }

  Directory? sourceDir;
  final localDir = Directory('templates/$name');
  if (localDir.existsSync()) {
    sourceDir = localDir;
  } else {
    final pkgLibUri = await Isolate.resolvePackageUri(
      Uri.parse('package:magic_adaptive_ui/magic_adaptive_ui.dart'),
    );
    if (pkgLibUri != null) {
      final pkgRoot = Directory.fromUri(pkgLibUri).parent.parent;
      final pkgDir = Directory('${pkgRoot.path}/templates/$name');
      if (pkgDir.existsSync()) {
        sourceDir = pkgDir;
      }
    }
  }

  if (sourceDir == null) {
    stderr.writeln(
      'Template directory "templates/$name" not found in current working directory or magic_adaptive_ui package root.',
    );
    exitCode = 66;
    return;
  }

  final targetDir = Directory('$outBase/$name');
  if (!targetDir.existsSync()) {
    targetDir.createSync(recursive: true);
  }

  for (final entity in sourceDir.listSync().whereType<File>()) {
    final fileName = entity.uri.pathSegments.last;
    final dest = File('${targetDir.path}/$fileName');
    if (dest.existsSync() && !force) {
      stderr.writeln(
        'Conflict: ${dest.path} already exists. Re-run with --force to overwrite.',
      );
      exitCode = 73;
      return;
    }
    dest.writeAsStringSync(entity.readAsStringSync());
    stdout.writeln('Copied ${dest.path}');
  }
}
