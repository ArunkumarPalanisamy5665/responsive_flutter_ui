import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Fresh green palette matching the Food Delivery reference UI, built on
/// [MagicPreset.modernFintech].
ThemeData foodDeliveryTheme({String? fontFamily = 'Plus Jakarta Sans'}) {
  return MagicThemeFactory.createTheme(
    preset: MagicPreset.modernFintech,
    brightness: Brightness.light,
    seedColor: const Color(0xFF6B9E3E),
    fontFamily: fontFamily,
  );
}

const Color _kGreen = Color(0xFF6B9E3E);
const Color _kSoftGreen = Color(0xFFE7F0DA);

/// Screen 1: "Good Food, Great Mood" Home screen built with `magic_adaptive_ui`.
class FoodHomeScreen extends StatefulWidget {
  const FoodHomeScreen({super.key});

  @override
  State<FoodHomeScreen> createState() => _FoodHomeScreenState();
}

class _FoodHomeScreenState extends State<FoodHomeScreen> {
  int _navIndex = 0;
  int _selectedCategory = 0;

  static const List<({String label, IconData icon, Color tint})> _categories =
      <({String label, IconData icon, Color tint})>[
    (
      label: 'Burgers',
      icon: Icons.lunch_dining_rounded,
      tint: Color(0xFFE67E22),
    ),
    (label: 'Pizza', icon: Icons.local_pizza_rounded, tint: Color(0xFFE74C3C)),
    (label: 'Salads', icon: Icons.eco_rounded, tint: Color(0xFF27AE60)),
    (label: 'Snacks', icon: Icons.fastfood_rounded, tint: Color(0xFFF39C12)),
    (label: 'Drinks', icon: Icons.local_drink_rounded, tint: Color(0xFF3498DB)),
  ];

  static const List<
          ({String title, String price, IconData icon, Color color, bool fav})>
      _popularItems =
      <({String title, String price, IconData icon, Color color, bool fav})>[
    (
      title: 'Classic Burger',
      price: r'$8.20',
      icon: Icons.lunch_dining_rounded,
      color: Color(0xFFD97706),
      fav: true,
    ),
    (
      title: 'Margherita Pizza',
      price: r'$7.50',
      icon: Icons.local_pizza_rounded,
      color: Color(0xFFDC2626),
      fav: false,
    ),
    (
      title: 'Caesar Salad',
      price: r'$6.80',
      icon: Icons.eco_rounded,
      color: Color(0xFF16A34A),
      fav: false,
    ),
    (
      title: 'Truffle Fries',
      price: r'$4.50',
      icon: Icons.fastfood_rounded,
      color: Color(0xFFF59E0B),
      fav: true,
    ),
    (
      title: 'Iced Berry Tea',
      price: r'$3.90',
      icon: Icons.local_drink_rounded,
      color: Color(0xFF2563EB),
      fav: false,
    ),
    (
      title: 'Spicy Ramen',
      price: r'$11.40',
      icon: Icons.ramen_dining_rounded,
      color: Color(0xFFEA580C),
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
      destinations: const <AdaptiveNavigationDestination>[
        AdaptiveNavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long_rounded),
          label: 'Orders',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.favorite_outline_rounded),
          selectedIcon: Icon(Icons.favorite_rounded),
          label: 'Favorites',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profile',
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
                  headline: _GreetingHeadline(theme: theme, scheme: scheme),
                  leading: CircleAvatar(
                    radius: isWide ? 19 : 18,
                    backgroundColor: _kSoftGreen,
                    child: const Icon(Icons.person_rounded, color: _kGreen),
                  ),
                  center: Container(
                    padding: isWide
                        ? const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          )
                        : EdgeInsets.zero,
                    decoration: isWide
                        ? BoxDecoration(
                            color: scheme.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          )
                        : null,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.location_on_outlined,
                          size: isWide ? 16 : 18,
                          color: isWide ? _kGreen : null,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'New York, USA',
                          style: (isWide
                                  ? theme.textTheme.labelMedium
                                  : theme.textTheme.labelLarge)
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: isWide ? 16 : 18,
                        ),
                      ],
                    ),
                  ),
                  actions: <Widget>[_NotificationBell(scheme: scheme)],
                ),
                const MagicGap(16),
                MagicResponsiveHero(
                  primary: MagicSearchBar(
                    hintText: 'Search for food, cuisine...',
                    onFilterTap: () {},
                  ),
                  secondary: MagicPromoBanner(
                    eyebrow: 'SPECIAL OFFER',
                    headline: '40% OFF',
                    subtitle: 'On your first order',
                    actionLabel: 'Order Now',
                    actionColor: Colors.black,
                    actionForegroundColor: Colors.white,
                    onAction: () {},
                    gradient: const LinearGradient(
                      colors: <Color>[Color(0xFFE7F2D9), Color(0xFFD5E8BE)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    trailing: _FoodIllustration(
                      icon: Icons.lunch_dining_rounded,
                      color: const Color(0xFFD97706),
                      size: isWide ? 76 : 92,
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
                          selectedColor: _kSoftGreen,
                          selectedForegroundColor: _kGreen,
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
                  title: 'Popular Now',
                  actionLabel: 'See All',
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
                    for (final item in _popularItems)
                      MagicProductCard(
                        title: item.title,
                        price: item.price,
                        isFavorite: item.fav,
                        accentColor: _kGreen,
                        media: _FoodIllustration(
                          icon: item.icon,
                          color: item.color,
                          size: 60,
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

class _GreetingHeadline extends StatelessWidget {
  const _GreetingHeadline({required this.theme, required this.scheme});

  final ThemeData theme;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
          height: 1.15,
        ),
        children: const <TextSpan>[
          TextSpan(text: 'Good Food,\nGreat '),
          TextSpan(
            text: 'Mood',
            style: TextStyle(color: _kGreen),
          ),
        ],
      ),
    );
  }
}

class _NotificationBell extends StatelessWidget {
  const _NotificationBell({required this.scheme});
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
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
          child: const Icon(Icons.notifications_none_rounded, size: 20),
        ),
        Positioned(
          right: 8,
          top: 8,
          child: Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: _kGreen,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}

/// Screen 2: "Burger Bang" Product Detail screen built with `magic_adaptive_ui`.
class FoodDetailScreen extends StatefulWidget {
  const FoodDetailScreen({super.key});

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  int _sizeIndex = 0;
  int _qty = 1;
  bool _cheese = true;
  bool _bacon = false;
  bool _extraPatty = false;

  static const List<({String name, String price})> _sizes =
      <({String name, String price})>[
    (name: 'Regular', price: r'$8.20'),
    (name: 'Large', price: r'$10.20'),
    (name: 'Extra Large', price: r'$12.20'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: _kSoftGreen,
      bottomNavigationBar: Container(
        color: scheme.surfaceContainerLowest,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Row(
          children: <Widget>[
            MagicStepper(
              value: _qty,
              accentColor: _kGreen,
              onChanged: (int v) => setState(() => _qty = v),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AdaptiveButton(
                pill: true,
                expand: true,
                icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                onPressed: () {},
                child: const Text('Add to Cart'),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  _CircleNavButton(
                    icon: Icons.chevron_left_rounded,
                    onTap: () {},
                  ),
                  _CircleNavButton(
                    icon: Icons.favorite_border_rounded,
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const _FoodIllustration(
              icon: Icons.lunch_dining_rounded,
              color: Color(0xFFD97706),
              size: 132,
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Burger Bang',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          MagicBadge(
                            _sizes[_sizeIndex].price,
                            tone: MagicTone.success,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Juicy beef patties with cheese, fresh lettuce, tomato & special sauce.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const MagicGap(14),
                      Row(
                        children: const <Widget>[
                          Expanded(
                            child: MagicInfoPill(
                              icon: Icons.star_rounded,
                              iconColor: Color(0xFFF59E0B),
                              title: '4.6',
                              subtitle: 'Rating',
                            ),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: MagicInfoPill(
                              icon: Icons.schedule_rounded,
                              iconColor: Color(0xFF4B5563),
                              title: '20-25 min',
                              subtitle: 'Delivery',
                            ),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: MagicInfoPill(
                              icon: Icons.local_fire_department_rounded,
                              iconColor: Color(0xFF111827),
                              title: '110 Kcal',
                              subtitle: 'Calories',
                            ),
                          ),
                        ],
                      ),
                      const MagicGap(18),
                      const MagicSectionHeader(title: 'Choose Size'),
                      const MagicGap(10),
                      Row(
                        children: <Widget>[
                          for (var i = 0; i < _sizes.length; i++) ...<Widget>[
                            Expanded(
                              child: MagicChip(
                                pill: false,
                                selected: _sizeIndex == i,
                                selectedColor: _kSoftGreen,
                                selectedForegroundColor: _kGreen,
                                label: _sizes[i].name,
                                subtitle: _sizes[i].price,
                                onTap: () => setState(() => _sizeIndex = i),
                              ),
                            ),
                            if (i < _sizes.length - 1) const SizedBox(width: 8),
                          ],
                        ],
                      ),
                      const MagicGap(18),
                      const MagicSectionHeader(title: 'Add Extras'),
                      const MagicGap(6),
                      _ExtraTile(
                        title: 'Cheese',
                        price: r'$1.00',
                        value: _cheese,
                        onChanged: (bool v) => setState(() => _cheese = v),
                      ),
                      _ExtraTile(
                        title: 'Bacon',
                        price: r'$1.50',
                        value: _bacon,
                        onChanged: (bool v) => setState(() => _bacon = v),
                      ),
                      _ExtraTile(
                        title: 'Extra Patty',
                        price: r'$2.00',
                        value: _extraPatty,
                        onChanged: (bool v) => setState(() => _extraPatty = v),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Screen 3: "My Cart" screen built with `magic_adaptive_ui`.
class FoodCartScreen extends StatefulWidget {
  const FoodCartScreen({super.key});

  @override
  State<FoodCartScreen> createState() => _FoodCartScreenState();
}

class _FoodCartScreenState extends State<FoodCartScreen> {
  final List<int> _qtys = <int>[1, 1, 1];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: const Icon(Icons.chevron_left_rounded),
        centerTitle: true,
        title: Text(
          'My Cart',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: const <Widget>[
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: AdaptiveButton(
          pill: true,
          expand: true,
          onPressed: () {},
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text('Checkout'),
              SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: <Widget>[
            const MagicProgressBanner(
              icon: Icons.delivery_dining_rounded,
              message: r'You are $11.80 away from FREE delivery!',
              progress: 0.65,
              accentColor: _kGreen,
              backgroundColor: _kSoftGreen,
            ),
            const MagicGap(14),
            _CartRowCard(
              title: 'Burger Bang',
              subtitle: 'Regular',
              price: r'$8.20',
              qty: _qtys[0],
              icon: Icons.lunch_dining_rounded,
              iconColor: const Color(0xFFD97706),
              onChanged: (int v) => setState(() => _qtys[0] = v),
            ),
            const MagicGap(10),
            _CartRowCard(
              title: 'Margherita Pizza',
              subtitle: 'Regular',
              price: r'$7.50',
              qty: _qtys[1],
              icon: Icons.local_pizza_rounded,
              iconColor: const Color(0xFFDC2626),
              onChanged: (int v) => setState(() => _qtys[1] = v),
            ),
            const MagicGap(10),
            _CartRowCard(
              title: 'French Fries',
              subtitle: 'Regular',
              price: r'$3.00',
              qty: _qtys[2],
              icon: Icons.fastfood_rounded,
              iconColor: const Color(0xFFF59E0B),
              onChanged: (int v) => setState(() => _qtys[2] = v),
            ),
            const MagicGap(14),
            AdaptiveCard(
              outlined: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.local_offer_outlined,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(child: Text('Promo Code')),
                      Text(
                        'Apply',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: _kGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  const _SummaryLine(label: 'Subtotal', value: r'$18.70'),
                  const SizedBox(height: 6),
                  const _SummaryLine(label: 'Delivery Fee', value: r'$2.00'),
                  const SizedBox(height: 6),
                  const _SummaryLine(label: 'Service Fee', value: r'$1.30'),
                  const Divider(height: 22),
                  Row(
                    children: <Widget>[
                      Text(
                        'Total',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        r'$22.00',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: _kGreen,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartRowCard extends StatelessWidget {
  const _CartRowCard({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.qty,
    required this.icon,
    required this.iconColor,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final String price;
  final int qty;
  final IconData icon;
  final Color iconColor;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AdaptiveCard(
      outlined: true,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          _FoodIllustration(icon: icon, color: iconColor, size: 54),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      price,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    MagicStepper(
                      value: qty,
                      accentColor: _kGreen,
                      onChanged: onChanged,
                    ),
                    const Spacer(),
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context)
        .textTheme
        .bodyMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Row(
      children: <Widget>[
        Text(label, style: style),
        const Spacer(),
        Text(value, style: style),
      ],
    );
  }
}

class _ExtraTile extends StatelessWidget {
  const _ExtraTile({
    required this.title,
    required this.price,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String price;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            Icon(
              value ? Icons.check_box_rounded : Icons.check_box_outline_blank,
              color: value ? _kGreen : Theme.of(context).colorScheme.outline,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(title)),
            Text(price),
          ],
        ),
      ),
    );
  }
}

class _CircleNavButton extends StatelessWidget {
  const _CircleNavButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(icon, size: 20, color: Colors.black87),
        ),
      ),
    );
  }
}

class _FoodIllustration extends StatelessWidget {
  const _FoodIllustration({
    required this.icon,
    required this.color,
    required this.size,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: size * 0.56, color: color),
    );
  }
}
