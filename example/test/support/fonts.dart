import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Registers Roboto and the Material icon font from the Flutter SDK cache.
///
/// Golden tests render every glyph as a filled box without this, which makes
/// a captured screen useless for visual comparison: the pixels differ from a
/// real render everywhere there is text.
Future<void> loadTestFonts() async {
  final root = flutterRoot();
  if (root == null) {
    fail(
      'Could not locate the Flutter SDK to load fonts. Set FLUTTER_ROOT, or '
      'run this suite via `flutter test` so the SDK path is discoverable.',
    );
  }

  final fontsDir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!fontsDir.existsSync()) {
    fail('Material fonts not found at ${fontsDir.path}.');
  }

  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    var loaded = 0;
    for (final file in files) {
      final f = File('${fontsDir.path}/$file');
      if (!f.existsSync()) continue;
      loader.addFont(
        Future<ByteData>.value(ByteData.sublistView(f.readAsBytesSync())),
      );
      loaded++;
    }
    if (loaded == 0) fail('No font files found for family $family.');
    await loader.load();
  }

  await load('Roboto', <String>[
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await load('MaterialIcons', <String>['MaterialIcons-Regular.otf']);

  final jakartaFile = File('assets/fonts/PlusJakartaSans.ttf');
  if (jakartaFile.existsSync()) {
    final loader = FontLoader('Plus Jakarta Sans')
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(jakartaFile.readAsBytesSync()),
        ),
      );
    await loader.load();
  }
}

/// The Flutter SDK root, from the environment or the running executable.
String? flutterRoot() {
  final env = Platform.environment['FLUTTER_ROOT'];
  if (env != null && env.isNotEmpty) return env;

  // Derive it from the running Dart executable, which lives in
  // <flutter>/bin/cache/dart-sdk/bin/dart during `flutter test`.
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 6; i++) {
    if (Directory('${dir.path}/bin/cache/artifacts').existsSync()) {
      return dir.path;
    }
    dir = dir.parent;
  }
  return null;
}
