import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Modern royal-blue E-Commerce theme using `Plus Jakarta Sans`.
ThemeData ecommerceTheme({String? fontFamily = 'Plus Jakarta Sans'}) {
  return MagicThemeFactory.createTheme(
    preset: MagicPreset.modernFintech,
    brightness: Brightness.light,
    seedColor: const Color(0xFF2563EB),
    fontFamily: fontFamily,
  );
}

const Color _kCobalt = Color(0xFF2563EB);
const Color _kSoftCobalt = Color(0xFFEFF4FF);

/// E-Commerce storefront demo built purely with `magic_adaptive_ui` components.
class EcommerceStoreScreen extends StatefulWidget {
  const EcommerceStoreScreen({super.key});

  @override
  State<EcommerceStoreScreen> createState() => _EcommerceStoreScreenState();
}

class _EcommerceStoreScreenState extends State<EcommerceStoreScreen> {
  int _navIndex = 0;
  int _selectedCategory = 0;

  static const List<({String label, IconData icon, Color tint})> _categories =
      <({String label, IconData icon, Color tint})>[
    (label: 'All', icon: Icons.grid_view_rounded, tint: _kCobalt),
    (
      label: 'Sneakers',
      icon: Icons.directions_run_rounded,
      tint: Color(0xFFEA580C),
    ),
    (label: 'Watches', icon: Icons.watch_rounded, tint: Color(0xFF0F766E)),
    (label: 'Audio', icon: Icons.headphones_rounded, tint: Color(0xFF7C3AED)),
    (label: 'Bags', icon: Icons.shopping_bag_rounded, tint: Color(0xFFDB2777)),
  ];

  static const List<
      ({
        String title,
        String subtitle,
        String price,
        IconData icon,
        Color color,
        bool fav,
      })> _products = <({
    String title,
    String subtitle,
    String price,
    IconData icon,
    Color color,
    bool fav,
  })>[
    (
      title: 'Air Pulse Runner',
      subtitle: 'Men • Running',
      price: r'$129.00',
      icon: Icons.directions_run_rounded,
      color: Color(0xFFEA580C),
      fav: true,
    ),
    (
      title: 'Chrono Steel Watch',
      subtitle: '42mm • Sapphire',
      price: r'$245.00',
      icon: Icons.watch_rounded,
      color: Color(0xFF0F766E),
      fav: false,
    ),
    (
      title: 'Studio ANC Pro',
      subtitle: 'Wireless • 40h',
      price: r'$189.00',
      icon: Icons.headphones_rounded,
      color: Color(0xFF7C3AED),
      fav: true,
    ),
    (
      title: 'Minimal Leather Tote',
      subtitle: 'Full-grain • Tan',
      price: r'$148.00',
      icon: Icons.shopping_bag_rounded,
      color: Color(0xFFDB2777),
      fav: false,
    ),
    (
      title: 'Carbon Daypack',
      subtitle: '22L • Waterproof',
      price: r'$95.00',
      icon: Icons.backpack_rounded,
      color: Color(0xFF2563EB),
      fav: false,
    ),
    (
      title: 'Smart Band S4',
      subtitle: 'AMOLED • GPS',
      price: r'$79.00',
      icon: Icons.fitness_center_rounded,
      color: Color(0xFF059669),
      fav: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isWide = !context.isCompact;

    return AdaptiveScaffold(
      selectedIndex: _navIndex,
      onSelectedIndexChange: (int i) => setState(() => _navIndex = i),
      railLeading: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _kCobalt,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.local_mall_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
      drawerHeader: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _kCobalt,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.local_mall_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'NovaStore',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      drawerFooter: Padding(
        padding: const EdgeInsets.all(16),
        child: AdaptiveCard(
          outlined: false,
          color: _kSoftCobalt,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: <Widget>[
              const Icon(Icons.verified_rounded, color: _kCobalt, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pro Member • Free Shipping',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: _kCobalt,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      destinations: const <AdaptiveNavigationDestination>[
        AdaptiveNavigationDestination(
          icon: Icon(Icons.storefront_outlined),
          selectedIcon: Icon(Icons.storefront_rounded),
          label: 'Shop',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.category_outlined),
          selectedIcon: Icon(Icons.category_rounded),
          label: 'Explore',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.shopping_bag_outlined),
          selectedIcon: Icon(Icons.shopping_bag_rounded),
          label: 'Bag',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Account',
        ),
      ],
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: AdaptiveContainer(
            maxContentWidth: 1120,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                MagicPageHeader(
                  headline: RichText(
                    text: TextSpan(
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                        height: 1.15,
                      ),
                      children: const <TextSpan>[
                        TextSpan(text: 'Discover\n'),
                        TextSpan(
                          text: 'New Arrivals',
                          style: TextStyle(color: _kCobalt),
                        ),
                      ],
                    ),
                  ),
                  leading: CircleAvatar(
                    radius: isWide ? 19 : 18,
                    backgroundColor: _kSoftCobalt,
                    child: const Icon(Icons.person_rounded, color: _kCobalt),
                  ),
                  center: const MagicBadge(
                    'Express Shipping',
                    tone: MagicTone.info,
                    icon: Icons.local_shipping_outlined,
                  ),
                  actions: <Widget>[
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: scheme.outlineVariant.withValues(alpha: 0.5),
                        ),
                      ),
                      child: const Icon(Icons.shopping_bag_outlined, size: 19),
                    ),
                  ],
                ),
                const MagicGap(16),
                MagicResponsiveHero(
                  primary: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      MagicSearchBar(
                        hintText: 'Search sneakers, watches, bags...',
                        onFilterTap: () {},
                      ),
                      const MagicGap(12),
                      const MagicProgressBanner(
                        icon: Icons.local_shipping_rounded,
                        message: r'Add $25.00 more for FREE Express Shipping!',
                        progress: 0.72,
                        accentColor: _kCobalt,
                        backgroundColor: _kSoftCobalt,
                      ),
                    ],
                  ),
                  secondary: MagicPromoBanner(
                    eyebrow: 'SEASON SALE',
                    headline: '50% OFF',
                    subtitle: 'On designer streetwear & tech',
                    actionLabel: 'Shop Now',
                    actionColor: _kCobalt,
                    actionForegroundColor: Colors.white,
                    onAction: () {},
                    gradient: const LinearGradient(
                      colors: <Color>[Color(0xFFEFF4FF), Color(0xFFDBEAFE)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    trailing: Container(
                      width: isWide ? 80 : 88,
                      height: isWide ? 80 : 88,
                      decoration: BoxDecoration(
                        color: _kCobalt.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.local_mall_rounded,
                        size: 44,
                        color: _kCobalt,
                      ),
                    ),
                  ),
                ),
                const MagicGap(20),
                MagicSectionHeader(
                  title: 'Categories',
                  actionLabel: 'See All',
                  onAction: () {},
                ),
                const MagicGap(10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      for (var i = 0; i < _categories.length; i++) ...<Widget>[
                        MagicChip(
                          pill: false,
                          vertical: true,
                          selected: _selectedCategory == i,
                          selectedColor: _kSoftCobalt,
                          selectedForegroundColor: _kCobalt,
                          leading: Icon(
                            _categories[i].icon,
                            size: 22,
                            color: _categories[i].tint,
                          ),
                          label: _categories[i].label,
                          onTap: () => setState(() => _selectedCategory = i),
                        ),
                        if (i < _categories.length - 1)
                          const SizedBox(width: 10),
                      ],
                    ],
                  ),
                ),
                const MagicGap(20),
                MagicSectionHeader(
                  title: 'Trending Now',
                  actionLabel: 'View Store',
                  onAction: () {},
                ),
                const MagicGap(12),
                SmartGrid(
                  minItemWidth: 165,
                  maxColumns: 4,
                  spacing: 14,
                  runSpacing: 14,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: <Widget>[
                    for (final item in _products)
                      MagicProductCard(
                        title: item.title,
                        subtitle: item.subtitle,
                        price: item.price,
                        isFavorite: item.fav,
                        accentColor: _kCobalt,
                        media: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: item.color.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(item.icon, size: 32, color: item.color),
                        ),
                        onFavoriteTap: () {},
                        onAddTap: () {},
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
