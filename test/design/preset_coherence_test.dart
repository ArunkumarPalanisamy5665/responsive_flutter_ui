import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// A design system is only a system if the components obey it.
///
/// These tests assert that the package's own components take their radii and
/// elevation from the active preset's tokens, rather than hardcoding values
/// that silently override whichever preset the app chose.
void main() {
  Future<void> pumpWithPreset(
    WidgetTester tester,
    MagicPreset preset,
    Widget child, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: MagicThemeFactory.createTheme(
          preset: preset,
          brightness: Brightness.light,
        ),
        builder: MagicAdaptive.builder(),
        home: Scaffold(body: child),
      ),
    );

    // MaterialApp crossfades theme changes, and ThemeExtension.lerp means the
    // tokens are mid-interpolation on the first frame. Settle so the assertions
    // read the destination preset rather than a blend of two.
    await tester.pumpAndSettle();
  }

  double radiusOf(ShapeBorder? shape) {
    expect(shape, isA<RoundedRectangleBorder>());
    final border =
        (shape! as RoundedRectangleBorder).borderRadius as BorderRadius;
    return border.topLeft.x;
  }

  group('AdaptiveCard follows the preset', () {
    testWidgets('radius tracks tokens.radiusLarge across presets',
        (tester) async {
      for (final preset in MagicPreset.values) {
        await pumpWithPreset(
          tester,
          preset,
          const AdaptiveCard(child: Text('x')),
        );

        final expected = MagicThemeFactory.createTheme(
          preset: preset,
          brightness: Brightness.light,
        ).magicTokens.radiusLarge;

        final card = tester.widget<Card>(find.byType(Card));
        expect(
          radiusOf(card.shape),
          expected,
          reason: '${preset.name}: AdaptiveCard must use the preset radius, '
              'not a hardcoded one',
        );
      }
    });

    testWidgets('a flat preset stays flat', (tester) async {
      await pumpWithPreset(
        tester,
        MagicPreset.minimal,
        const AdaptiveCard(child: Text('x')),
      );
      final card = tester.widget<Card>(find.byType(Card));
      expect(
        card.elevation,
        0.0,
        reason: 'the minimal preset sets cardElevation: 0; a component that '
            'hardcodes elevation would make every preset look the same',
      );
    });

    testWidgets('an explicit elevation still wins', (tester) async {
      await pumpWithPreset(
        tester,
        MagicPreset.minimal,
        const AdaptiveCard(elevation: 8, child: Text('x')),
      );
      expect(tester.widget<Card>(find.byType(Card)).elevation, 8.0);
    });
  });

  group('AdaptiveButton follows the preset', () {
    testWidgets('does not pin its own corner radius', (tester) async {
      for (final preset in <MagicPreset>[
        MagicPreset.minimal,
        MagicPreset.modern,
      ]) {
        await pumpWithPreset(
          tester,
          preset,
          AdaptiveButton(onPressed: () {}, child: const Text('Go')),
        );

        final theme = MagicThemeFactory.createTheme(
          preset: preset,
          brightness: Brightness.light,
        );
        final expected = theme.magicTokens.radiusMedium;

        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        final shape = button.style?.shape?.resolve(<WidgetState>{});

        expect(
          radiusOf(shape),
          expected,
          reason: '${preset.name}: AdaptiveButton must inherit the preset '
              'radius so a 2dp-radius preset does not render 12dp buttons',
        );
      }
    });

    testWidgets('keeps its responsive touch target', (tester) async {
      await pumpWithPreset(
        tester,
        MagicPreset.modern,
        AdaptiveButton(onPressed: () {}, child: const Text('Go')),
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      final size = button.style?.minimumSize?.resolve(<WidgetState>{});
      expect(size?.height, 48.0, reason: 'compact needs a 48dp touch target');
    });
  });

  group('AdaptiveDialog and AdaptiveImage follow the preset', () {
    testWidgets('dialog radius comes from tokens', (tester) async {
      await pumpWithPreset(
        tester,
        MagicPreset.enterprise,
        const AdaptiveDialog(child: Text('x')),
      );

      final expected = MagicThemeFactory.createTheme(
        preset: MagicPreset.enterprise,
        brightness: Brightness.light,
      ).magicTokens.radiusLarge;

      final dialog = tester.widget<Dialog>(find.byType(Dialog));
      expect(radiusOf(dialog.shape), expected);
    });

    testWidgets('image radius comes from tokens', (tester) async {
      await pumpWithPreset(
        tester,
        MagicPreset.minimal,
        AdaptiveImage(image: MemoryImage(_transparentPixel)),
      );

      final expected = MagicThemeFactory.createTheme(
        preset: MagicPreset.minimal,
        brightness: Brightness.light,
      ).magicTokens.radiusMedium;

      final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
      expect((clip.borderRadius as BorderRadius).topLeft.x, expected);
    });
  });
}

/// A 1x1 transparent PNG, so AdaptiveImage has something decodable.
final Uint8List _transparentPixel = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);
