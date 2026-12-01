import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// An enhanced version of `BasicOrdersScreen` built with `magic_adaptive_ui`
/// components, semantic [MagicTone] badges, [MagicStatCard] KPIs, and an
/// indigo-accented [MagicPreset.modernFintech] theme.
class EnhancedOrdersScreen extends StatefulWidget {
  const EnhancedOrdersScreen({super.key});

  /// Recommended theme configuration using `Plus Jakarta Sans` and a vibrant
  /// indigo accent (`#4F46E5`) on top of [MagicPreset.modernFintech].
  static ThemeData theme({
    Brightness brightness = Brightness.light,
    String? fontFamily = 'Plus Jakarta Sans',
  }) {
    return MagicThemeFactory.createTheme(
      preset: MagicPreset.modernFintech,
      brightness: brightness,
      seedColor: const Color(0xFF4F46E5),
      fontFamily: fontFamily,
    );
  }

  @override
  State<EnhancedOrdersScreen> createState() => _EnhancedOrdersScreenState();
}

class _EnhancedOrdersScreenState extends State<EnhancedOrdersScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _navIndex = 0;
  bool _loading = false;
  String _query = '';

  static const List<_OrderItem> _allOrders = <_OrderItem>[
    _OrderItem(
      id: 'A-1042',
      customer: 'Elena Vance • 2m ago',
      total: r'$248.00',
      paid: true,
    ),
    _OrderItem(
      id: 'A-1041',
      customer: 'Marcus Chen • 18m ago',
      total: r'$96.50',
      paid: false,
    ),
    _OrderItem(
      id: 'A-1040',
      customer: 'Priya Nair • 1h ago',
      total: r'$1,310.00',
      paid: true,
    ),
  ];

  List<_OrderItem> get _filteredOrders {
    if (_query.trim().isEmpty) return _allOrders;
    final q = _query.toLowerCase();
    return _allOrders
        .where(
          (o) =>
              o.id.toLowerCase().contains(q) ||
              o.customer.toLowerCase().contains(q),
        )
        .toList();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    setState(() => _loading = false);
  }

  void _openOrder(String id) {
    if (id.isEmpty) return;
    Navigator.pushNamed(context, '/orders/detail', arguments: id);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.magicTokens;
    final orders = _filteredOrders;

    return AdaptiveScaffold(
      selectedIndex: _navIndex,
      onSelectedIndexChange: (int i) => setState(() => _navIndex = i),
      destinations: const <AdaptiveNavigationDestination>[
        AdaptiveNavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long_rounded),
          label: 'Orders',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.search_outlined),
          selectedIcon: Icon(Icons.search_rounded),
          label: 'Search',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Account',
        ),
      ],
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Orders',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Live fulfillment & payouts',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: MagicBadge('Live', tone: MagicTone.success, dot: true),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(tokens.spaceMedium),
        child: AdaptiveContainer(
          maxContentWidth: 920,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SmartGrid(
                minItemWidth: 160,
                spacing: tokens.spaceSmall + 4,
                runSpacing: tokens.spaceSmall + 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: const <Widget>[
                  MagicStatCard(
                    icon: Icons.trending_up_rounded,
                    tone: MagicTone.success,
                    label: 'Revenue',
                    value: r'$1,654.50',
                    delta: '+12.4%',
                    deltaTone: MagicTone.success,
                  ),
                  MagicStatCard(
                    icon: Icons.inventory_2_rounded,
                    tone: MagicTone.accent,
                    label: 'Orders',
                    value: '3',
                    delta: '1 pending',
                    deltaTone: MagicTone.warning,
                  ),
                ],
              ),
              const MagicGap(16),
              MagicSearchBar(
                controller: _searchController,
                hintText: 'Search orders or customer...',
                onChanged: (String v) => setState(() => _query = v),
                onSubmitted: _openOrder,
                onFilterTap: () {},
              ),
              const MagicGap(16),
              MagicSectionHeader(
                title: 'Recent Orders',
                actionLabel: 'See All',
                onAction: () {},
              ),
              const MagicGap(10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    MagicChip(
                      label: 'All (${_allOrders.length})',
                      selected: true,
                      onTap: () {},
                    ),
                    const SizedBox(width: 8),
                    MagicChip(label: 'Paid', onTap: () {}),
                    const SizedBox(width: 8),
                    MagicChip(label: 'Pending', onTap: () {}),
                  ],
                ),
              ),
              const MagicGap(12),
              MagicPanel(
                title: 'Order Activity',
                subtitle: '${orders.length} matching records',
                trailing: MagicBadge(
                  '${orders.length} items',
                  tone: MagicTone.accent,
                ),
                child: Column(
                  children: <Widget>[
                    for (var i = 0; i < orders.length; i++) ...<Widget>[
                      _OrderRow(
                        order: orders[i],
                        onTap: () => _openOrder(orders[i].id),
                      ),
                      if (i < orders.length - 1)
                        Divider(
                          height: 1,
                          indent: 64,
                          color: scheme.outlineVariant.withValues(alpha: 0.5),
                        ),
                    ],
                  ],
                ),
              ),
              const MagicGap(20),
              AdaptiveButton(
                expand: true,
                pill: true,
                onPressed: _loading ? null : _refresh,
                icon: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 18),
                child: Text(_loading ? 'Refreshing...' : 'Refresh Orders'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order, required this.onTap});

  final _OrderItem order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tone = order.paid ? MagicTone.success : MagicTone.warning;
    final colors = tone.resolve(scheme);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.magicTokens.radiusSmall),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  order.paid
                      ? Icons.check_circle_outline_rounded
                      : Icons.schedule_rounded,
                  color: colors.foreground,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          order.id,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        MagicBadge(
                          order.paid ? 'Paid' : 'Pending',
                          tone: tone,
                          dot: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      order.customer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                order.total,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderItem {
  const _OrderItem({
    required this.id,
    required this.customer,
    required this.total,
    required this.paid,
  });

  final String id;
  final String customer;
  final String total;
  final bool paid;
}
