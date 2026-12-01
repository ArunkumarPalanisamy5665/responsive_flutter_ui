import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  Widget wrap(Widget child, {Brightness brightness = Brightness.light}) {
    return MaterialApp(
      theme: MagicThemeFactory.createTheme(
        preset: MagicPreset.modernFintech,
        brightness: brightness,
      ),
      builder: MagicAdaptive.builder(),
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('MagicThemeFactory supports headingFontFamily pairing', (
    tester,
  ) async {
    final theme = MagicThemeFactory.createTheme(
      preset: MagicPreset.premiumSaaS,
      brightness: Brightness.light,
      fontFamily: 'Inter',
      headingFontFamily: 'Plus Jakarta Sans',
    );
    expect(theme.textTheme.headlineMedium?.fontFamily, 'Plus Jakarta Sans');
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Inter');
  });

  testWidgets('MagicProductCard survives 2.5x text scale without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          textScaler: TextScaler.linear(2.5),
        ),
        child: wrap(
          SizedBox(
            width: 170,
            height: 220,
            child: MagicProductCard(
              title: 'Classic Burger',
              price: r'$8.20',
              media: const Icon(Icons.lunch_dining_rounded, size: 48),
              onFavoriteTap: () {},
              onAddTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Modern UI components render cleanly in dark mode', (
    tester,
  ) async {
    var qty = 1;
    await tester.pumpWidget(
      wrap(
        SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: <Widget>[
              MagicSearchBar(onFilterTap: () {}),
              const SizedBox(height: 12),
              MagicPromoBanner(
                eyebrow: 'OFFER',
                headline: '40% OFF',
                actionLabel: 'Order',
                onAction: () {},
              ),
              const SizedBox(height: 12),
              MagicSectionHeader(
                title: 'Categories',
                actionLabel: 'See All',
                onAction: () {},
              ),
              const SizedBox(height: 8),
              MagicChip(
                label: 'Burgers',
                vertical: true,
                selected: true,
                leading: const Icon(Icons.lunch_dining_rounded),
                onTap: () {},
              ),
              const SizedBox(height: 12),
              MagicStepper(
                value: qty,
                onChanged: (v) => qty = v,
              ),
              const SizedBox(height: 12),
              const MagicInfoPill(
                icon: Icons.star_rounded,
                title: '4.6',
                subtitle: 'Rating',
              ),
              const SizedBox(height: 12),
              const MagicProgressBanner(
                message: 'Free delivery',
                progress: 0.6,
              ),
            ],
          ),
        ),
        brightness: Brightness.dark,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
