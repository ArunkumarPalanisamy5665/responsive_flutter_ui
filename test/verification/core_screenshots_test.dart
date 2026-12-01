import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

Future<void> _loadSdkFonts() async {
  final flutterBin = Platform.environment['FLUTTER_ROOT'];
  String? fontsDir;
  if (flutterBin != null) {
    fontsDir = '$flutterBin/bin/cache/artifacts/material_fonts';
  } else {
    final which = Process.runSync('which', <String>['flutter']);
    if (which.exitCode == 0) {
      final path = (which.stdout as String).trim();
      final root = Directory(path).parent.parent.path;
      fontsDir = '$root/bin/cache/artifacts/material_fonts';
    }
  }
  if (fontsDir == null || !Directory(fontsDir).existsSync()) return;

  for (final family in <String>[
    'Roboto',
    MagicTypographyTokens.defaultFontFamily
  ]) {
    final loader = FontLoader(family);
    for (final name in <String>[
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]) {
      final f = File('$fontsDir/$name');
      if (f.existsSync()) {
        final bytes = f.readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
    }
    await loader.load();
  }

  final iconsFile = File('$fontsDir/MaterialIcons-Regular.otf');
  if (iconsFile.existsSync()) {
    final icons = FontLoader('MaterialIcons');
    final bytes = iconsFile.readAsBytesSync();
    icons.addFont(Future.value(ByteData.sublistView(bytes)));
    await icons.load();
  }
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String outPath,
) async {
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File(outPath);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(byteData!.buffer.asUint8List());
    image.dispose();
  });
}

Widget _buildCoreShowcase(Brightness brightness, GlobalKey key) {
  final theme = MGTheme.createTheme(
    preset: MGPreset.modern,
    brightness: brightness,
  );
  return MaterialApp(
    key: ValueKey<Brightness>(brightness),
    debugShowCheckedModeBanner: false,
    theme: theme,
    builder: MGAdaptive.builder(),
    home: Scaffold(
      body: RepaintBoundary(
        key: key,
        child: Container(
          color: theme.scaffoldBackgroundColor,
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MGText(
                  'Core Components (${brightness == Brightness.light ? 'Light' : 'Dark'})',
                  fontSize: 22.f,
                  fontWeight: FontWeight.w700,
                ),
                const SizedBox(height: 16),
                // 1. MGContainer + MGText
                MGContainer(
                  padding: 16.p,
                  radius: 12.r,
                  color: theme.colorScheme.surfaceContainerLow,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      MGText(
                        'MGContainer & MGText',
                        fontSize: 16.f,
                        fontWeight: FontWeight.w600,
                      ),
                      const SizedBox(height: 4),
                      MGText(
                        'Responsive padding, radius, and fluid typography.',
                        fontSize: 13.f,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // 2. MGButton variants
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    MGButton(
                      text: 'Primary',
                      onPressed: () {},
                      variant: MagicButtonVariant.primary,
                    ),
                    MGButton(
                      text: 'Secondary',
                      onPressed: () {},
                      variant: MagicButtonVariant.secondary,
                    ),
                    MGButton(
                      text: 'Outline',
                      onPressed: () {},
                      variant: MagicButtonVariant.outline,
                    ),
                    MGButton(
                      text: 'Ghost',
                      onPressed: () {},
                      variant: MagicButtonVariant.ghost,
                    ),
                    MGButton(
                      text: 'Destructive',
                      onPressed: () {},
                      variant: MagicButtonVariant.destructive,
                    ),
                    MGButton(
                      text: 'Loading',
                      onPressed: () {},
                      isLoading: true,
                    ),
                    const MGButton(
                      text: 'Disabled',
                      onPressed: null,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // 3. MGCard
                MGCard(
                  accentEdgeColor: theme.colorScheme.primary,
                  onTap: () {},
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.auto_awesome,
                          color: theme.colorScheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            MGText(
                              'MGCard with Leading Accent',
                              fontSize: 15.f,
                              fontWeight: FontWeight.w600,
                            ),
                            MGText(
                              'Token-driven surface, border, and hover elevation.',
                              fontSize: 13.f,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // 4. MGTextField (normal + error)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: MGTextField(
                        label: 'Email address',
                        hintText: 'alex@company.com',
                        prefixIcon: Icons.email_outlined,
                        controller:
                            TextEditingController(text: 'alex@company.com'),
                        clearable: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: MGTextField(
                        label: 'Password',
                        hintText: 'Enter password',
                        prefixIcon: Icons.lock_outline,
                        obscureText: true,
                        errorText: 'Minimum 8 characters required',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // 5. MGOtpField
                Center(
                  child: MGOtpField(
                    length: 6,
                    title: 'Verification Code',
                    subtitle: 'Enter the 6-digit code sent to your device',
                    controller: TextEditingController(text: '4829'),
                    resendLabel: 'Resend code',
                    onResend: () {},
                    helpLabel: 'Need help?',
                    onHelp: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('Render 6 core components in Light and Dark themes',
      (tester) async {
    await tester.runAsync(_loadSdkFonts);
    tester.view.physicalSize = const Size(780, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final brightness in <Brightness>[Brightness.light, Brightness.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(_buildCoreShowcase(brightness, key));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      final tag = brightness == Brightness.light ? 'light' : 'dark';
      await _capture(
        tester,
        key,
        'verification/screenshots/core/core_components_$tag.png',
      );
    }
  });
}
