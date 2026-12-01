import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

import '../../templates/dashboard/dashboard_screen.dart';
import '../../templates/list_detail/list_detail_screen.dart';
import '../../templates/login/login_screen.dart';
import '../../templates/otp/otp_screen.dart';
import '../../templates/profile/profile_screen.dart';
import '../../templates/settings/settings_screen.dart';

Future<void> _loadSdkFonts() async {
  final which = Process.runSync('which', <String>['flutter']);
  if (which.exitCode != 0) return;
  final root = Directory((which.stdout as String).trim()).parent.parent.path;
  final fontsDir = '$root/bin/cache/artifacts/material_fonts';
  if (!Directory(fontsDir).existsSync()) return;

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
        loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
    }
    await loader.load();
  }
  final iconsFile = File('$fontsDir/MaterialIcons-Regular.otf');
  if (iconsFile.existsSync()) {
    final icons = FontLoader('MaterialIcons');
    icons.addFont(
      Future.value(ByteData.sublistView(iconsFile.readAsBytesSync())),
    );
    await icons.load();
  }
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey key,
  String outPath,
) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File(outPath);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(byteData!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets('Capture theme presets, templates, and responsive layouts',
      (tester) async {
    await tester.runAsync(_loadSdkFonts);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // 1. Responsive layouts (Mobile 390, Tablet 768, Desktop 1280)
    for (final entry in <String, Size>{
      'mobile_390': const Size(390, 720),
      'tablet_768': const Size(768, 720),
      'desktop_1280': const Size(1280, 720),
    }.entries) {
      tester.view.physicalSize = entry.value;
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey<String>(entry.key),
          debugShowCheckedModeBanner: false,
          theme: MGTheme.createTheme(
            preset: MGPreset.modern,
            brightness: Brightness.light,
          ),
          builder: MGAdaptive.builder(),
          home: RepaintBoundary(
            key: key,
            child: MGScaffold(
              appBar: AppBar(title: Text('Responsive (${entry.key})')),
              destinations: const <AdaptiveNavigationDestination>[
                AdaptiveNavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  label: 'Overview',
                ),
                AdaptiveNavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  label: 'Catalog',
                ),
                AdaptiveNavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  label: 'Settings',
                ),
              ],
              selectedIndex: 0,
              onSelectedIndexChange: (_) {},
              body: MGGridView.builder(
                padding: 16.p,
                gap: 12,
                minItemWidth: 240,
                itemCount: 6,
                itemBuilder: (context, index) => MGCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      MGText(
                        'Card #${index + 1}',
                        fontSize: 16.f,
                        fontWeight: FontWeight.w600,
                      ),
                      const SizedBox(height: 6),
                      MGText(
                        'Adapts from 1-col list to multi-column grid.',
                        fontSize: 13.f,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await _capture(
        tester,
        key,
        'verification/screenshots/responsive/${entry.key}.png',
      );
    }

    // 2. All 7 Theme Presets (Light & Dark)
    tester.view.physicalSize = const Size(420, 320);
    for (final preset in MGPreset.values) {
      for (final b in <Brightness>[Brightness.light, Brightness.dark]) {
        final key = GlobalKey();
        final theme = MGTheme.createTheme(preset: preset, brightness: b);
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey<String>('${preset.name}-${b.name}'),
            debugShowCheckedModeBanner: false,
            theme: theme,
            builder: MGAdaptive.builder(),
            home: Scaffold(
              body: RepaintBoundary(
                key: key,
                child: Container(
                  color: theme.scaffoldBackgroundColor,
                  padding: const EdgeInsets.all(20),
                  child: MGCard(
                    accentEdgeColor: theme.colorScheme.primary,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        MGText(
                          '${preset.name} (${b.name})',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                        const SizedBox(height: 8),
                        const MGText('Preset surface, typography, and border.'),
                        const SizedBox(height: 14),
                        Row(
                          children: <Widget>[
                            MGButton(text: 'Primary', onPressed: () {}),
                            const SizedBox(width: 8),
                            MGButton(
                              text: 'Outline',
                              variant: MagicButtonVariant.outline,
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await _capture(
          tester,
          key,
          'verification/screenshots/presets/${preset.name}_${b.name}.png',
        );
      }
    }

    // 3. All 6 Editable Templates (Mobile 390x844)
    tester.view.physicalSize = const Size(390, 844);
    final templates = <String, Widget>{
      'login': const LoginTemplateScreen(),
      'otp': const OtpTemplateScreen(),
      'dashboard': const DashboardTemplateScreen(
        metrics: <DashboardMetric>[
          DashboardMetric(
            label: 'Revenue',
            value: '\$48,260',
            icon: Icons.attach_money,
            delta: '+12.4%',
          ),
          DashboardMetric(
            label: 'Users',
            value: '3,842',
            icon: Icons.people_outline,
            delta: '+5.1%',
          ),
        ],
      ),
      'list_detail': const ListDetailTemplateScreen(
        items: <ListDetailItem>[
          ListDetailItem(
            id: '1',
            title: 'Order #1024',
            subtitle: 'Shipped',
            body: 'Delivered to warehouse.',
          ),
        ],
      ),
      'profile': const ProfileTemplateScreen(
        name: 'Alex Morgan',
        email: 'alex@company.com',
      ),
      'settings': const SettingsTemplateScreen(),
    };

    for (final entry in templates.entries) {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey<String>('tpl-${entry.key}'),
          debugShowCheckedModeBanner: false,
          theme: MGTheme.createTheme(
            preset: MGPreset.modern,
            brightness: Brightness.light,
          ),
          builder: MGAdaptive.builder(),
          home: RepaintBoundary(key: key, child: entry.value),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await _capture(
        tester,
        key,
        'verification/screenshots/templates/${entry.key}_mobile.png',
      );
    }
  });
}
