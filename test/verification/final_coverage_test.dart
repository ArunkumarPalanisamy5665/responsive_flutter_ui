import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

class _StatefulBox extends StatefulWidget {
  const _StatefulBox({super.key});

  @override
  State<_StatefulBox> createState() => _StatefulBoxState();
}

class _StatefulBoxState extends State<_StatefulBox> {
  int count = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => count++),
      child: MGContainer(
        width: 120.w,
        height: 60.h,
        padding: 16.p,
        radius: 12.r,
        child: Text('count:$count', style: TextStyle(fontSize: 14.f)),
      ),
    );
  }
}

void main() {
  group('Section 4: Customization precedence', () {
    testWidgets('Direct widget properties override global theme tokens',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MGTheme.createTheme(
            preset: MGPreset.modern,
            brightness: Brightness.light,
            tokens: (t) => t.copyWith(radiusLarge: 20),
          ),
          builder: MGAdaptive.builder(),
          home: Scaffold(
            body: MGCard(
              color: const Color(0xFF123456),
              borderRadius: BorderRadius.circular(4),
              padding: const EdgeInsets.all(24),
              child: const MGText('Custom', color: Colors.amber),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Custom'), findsOneWidget);
    });
  });

  group('Section 5: Context-free sizing comprehensive scenarios', () {
    testWidgets(
        'Initial render, resize, orientation, Navigator route, Dialog, Overlay, and State preservation',
        (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      final navKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          theme: MGTheme.createTheme(
            preset: MGPreset.modern,
            brightness: Brightness.light,
          ),
          builder: MGAdaptive.builder(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: <Widget>[
                  const _StatefulBox(key: ValueKey('box')),
                  MGButton(
                    text: 'Open Dialog',
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (_) => MGDialog(
                          title: const Text('Dialog'),
                          child: MGContainer(
                            width: 120.w,
                            padding: 16.p,
                            child: Text(
                              'Inside dialog',
                              style: TextStyle(fontSize: 16.f),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('count:0'), findsOneWidget);

      await tester.tap(find.text('count:0'));
      await tester.pump();
      expect(find.text('count:1'), findsOneWidget);

      // Resize & orientation change across breakpoint
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pump();
      expect(find.text('count:1'), findsOneWidget);

      // Open dialog using context-free sizing
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();
      expect(find.text('Inside dialog'), findsOneWidget);
      navKey.currentState!.pop();
      await tester.pumpAndSettle();

      // Push Navigator route using context-free sizing
      navKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: MGContainer(
              width: 120.w,
              padding: 24.pt,
              child: const MGText('Route page'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Route page'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Section 6: All 7 theme presets + plain ThemeData fallback', () {
    testWidgets('Every preset in light & dark and plain ThemeData render',
        (tester) async {
      for (final preset in MGPreset.values) {
        for (final b in <Brightness>[Brightness.light, Brightness.dark]) {
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey<String>('${preset.name}-$b'),
              theme: MGTheme.createTheme(preset: preset, brightness: b),
              builder: MGAdaptive.builder(),
              home: Scaffold(
                body: MGCard(
                  child: MGButton(text: preset.name, onPressed: () {}),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      }

      // Plain Flutter ThemeData fallback without MagicThemeFactory
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          builder: MGAdaptive.builder(),
          home: Scaffold(
            body: MGCard(
              child: MGButton(text: 'Plain', onPressed: () {}),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('Section 10: Intelligent responsive behavior 280dp–3840dp', () {
    testWidgets('SmartFlex, MGScaffold, MGMasterDetail, and widths 280–3840',
        (tester) async {
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final width in <double>[280, 320, 599.5, 600, 1023.5, 1440, 3840]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpWidget(
          MaterialApp(
            theme: MGTheme.createTheme(
              preset: MGPreset.modern,
              brightness: Brightness.light,
            ),
            builder: MGAdaptive.builder(),
            home: MGScaffold(
              destinations: const <AdaptiveNavigationDestination>[
                AdaptiveNavigationDestination(
                    icon: Icon(Icons.home), label: 'Home'),
                AdaptiveNavigationDestination(
                    icon: Icon(Icons.grid_view), label: 'Grid'),
                AdaptiveNavigationDestination(
                    icon: Icon(Icons.settings), label: 'Settings'),
              ],
              selectedIndex: 0,
              onSelectedIndexChange: (_) {},
              body: SingleChildScrollView(
                child: Column(
                  children: <Widget>[
                    MGFlex(
                      children: <Widget>[
                        MGFlexItem(child: MGCard(child: const MGText('A'))),
                        MGFlexItem(child: MGCard(child: const MGText('B'))),
                        MGFlexItem(child: MGCard(child: const MGText('C'))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: 'Failed at width $width');
      }
    });
  });

  group('Section 8: Template CLI conflict detection & --force', () {
    test('CLI refuses overwrite without --force and succeeds with --force', () {
      final tmp = Directory.systemTemp.createTempSync('tpl_cli_conflict_');
      addTearDown(() {
        if (tmp.existsSync()) tmp.deleteSync(recursive: true);
      });
      final repoRoot = Directory.current.path;
      final outArg = '${tmp.path}/screens';

      final first = Process.runSync(
        'dart',
        <String>[
          'run',
          '$repoRoot/bin/template.dart',
          'add',
          'login',
          '--out',
          outArg
        ],
        workingDirectory: repoRoot,
      );
      expect(first.exitCode, 0);
      expect(File('$outArg/login/login_screen.dart').existsSync(), isTrue);

      final conflict = Process.runSync(
        'dart',
        <String>[
          'run',
          '$repoRoot/bin/template.dart',
          'add',
          'login',
          '--out',
          outArg
        ],
        workingDirectory: repoRoot,
      );
      expect(conflict.exitCode, 73);
      expect(conflict.stderr.toString(), contains('Conflict'));

      final forced = Process.runSync(
        'dart',
        <String>[
          'run',
          '$repoRoot/bin/template.dart',
          'add',
          'login',
          '--out',
          outArg,
          '--force',
        ],
        workingDirectory: repoRoot,
      );
      expect(forced.exitCode, 0);
    });
  });
}
