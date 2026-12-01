import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

import '../shared/demo_data.dart';
import '../shared/demo_shell.dart';

/// Local state for the banking demo.
///
/// A real app would talk to a backend. This one keeps everything in memory
/// and says so: a transfer moves numbers between two in-memory balances and
/// nothing leaves the device. No payment is processed and none is implied.
class FintechState extends ChangeNotifier {
  FintechState() {
    for (final a in demoAccounts) {
      _balances[a.id] = a.balance.cents;
    }
    _txns.addAll(demoTransactions);
  }

  final Map<String, int> _balances = <String, int>{};
  final List<Txn> _txns = <Txn>[];
  final Set<String> _frozenCards = <String>{};
  String _range = '30 days';

  List<Txn> get transactions => List<Txn>.unmodifiable(_txns);
  String get range => _range;

  Money balanceOf(String accountId) => Money(_balances[accountId] ?? 0);

  Money get total => Money(_balances.values.fold<int>(0, (a, b) => a + b));

  Money get incomeThisMonth => Money(
        _txns
            .where((t) => t.isCredit)
            .fold<int>(0, (a, t) => a + t.amount.cents),
      );

  Money get spendThisMonth => Money(
        _txns
            .where((t) => !t.isCredit)
            .fold<int>(0, (a, t) => a + t.amount.cents),
      );

  List<Txn> forAccount(String id) =>
      _txns.where((t) => t.accountId == id).toList();

  bool isFrozen(String cardId) => _frozenCards.contains(cardId);

  void toggleFreeze(String cardId) {
    _frozenCards.contains(cardId)
        ? _frozenCards.remove(cardId)
        : _frozenCards.add(cardId);
    notifyListeners();
  }

  void setRange(String value) {
    if (_range == value) return;
    _range = value;
    notifyListeners();
  }

  /// Moves money between two in-memory balances and records it.
  void transfer({
    required String fromAccountId,
    required String payeeName,
    required int cents,
    String note = '',
  }) {
    if (cents <= 0) return;
    _balances[fromAccountId] = (_balances[fromAccountId] ?? 0) - cents;
    _txns.insert(
      0,
      Txn(
        id: 'tx${DateTime.now().microsecondsSinceEpoch}',
        merchant: 'Transfer to $payeeName',
        category: note.isEmpty ? 'Transfer' : note,
        amount: Money(-cents),
        whenLabel: 'Just now',
        accountId: fromAccountId,
      ),
    );
    notifyListeners();
  }
}

/// Passes the demo state down without adding a state-management dependency.
class FintechScope extends InheritedNotifier<FintechState> {
  const FintechScope({
    super.key,
    required FintechState super.notifier,
    required super.child,
  });

  static FintechState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FintechScope>();
    assert(scope?.notifier != null, 'No FintechScope above this widget');
    return scope!.notifier!;
  }
}

/// The banking demo: seven screens with their own navigation.
class FintechApp extends StatefulWidget {
  const FintechApp({super.key});

  @override
  State<FintechApp> createState() => _FintechAppState();
}

class _FintechAppState extends State<FintechApp> {
  final FintechState _state = FintechState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FintechScope(
      notifier: _state,
      child: DemoAppShell(
        title: 'Northwind Bank',
        destinations: <DemoDestination>[
          DemoDestination(
            label: 'Home',
            icon: Icons.account_balance_wallet_outlined,
            selectedIcon: Icons.account_balance_wallet,
            builder: (_) => const FintechHomeScreen(),
          ),
          DemoDestination(
            label: 'Cards',
            icon: Icons.credit_card_outlined,
            selectedIcon: Icons.credit_card,
            builder: (_) => const FintechCardsScreen(),
          ),
          DemoDestination(
            label: 'Pay',
            icon: Icons.swap_horiz_outlined,
            selectedIcon: Icons.swap_horiz,
            builder: (_) => const FintechTransferScreen(),
          ),
          DemoDestination(
            label: 'Insights',
            icon: Icons.insights_outlined,
            selectedIcon: Icons.insights,
            builder: (_) => const FintechInsightsScreen(),
          ),
          DemoDestination(
            label: 'Profile',
            icon: Icons.person_outline,
            selectedIcon: Icons.person,
            builder: (_) => const FintechProfileScreen(),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------- 1. Home

class FintechHomeScreen extends StatelessWidget {
  const FintechHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FintechScope.of(context);
    final recent = state.transactions.take(5).toList();

    return DemoPage(
      title: 'Northwind Bank',
      actions: <Widget>[
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () => demoAction(context, 'No new notifications'),
        ),
      ],
      children: <Widget>[
        _TotalBalanceCard(total: state.total),
        const MagicGapBox(height: 20),
        SmartGrid(
          minItemWidth: 230,
          balanceRows: true,
          sizing: SmartGridSizing.intrinsic,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: <Widget>[
            MagicStatCard(
              label: 'Money in',
              value: state.incomeThisMonth.formatted,
              icon: Icons.south_west,
              tone: MagicTone.success,
              caption: 'this month',
            ),
            MagicStatCard(
              label: 'Money out',
              value: state.spendThisMonth.formatted,
              icon: Icons.north_east,
              tone: MagicTone.warning,
              caption: 'this month',
            ),
          ],
        ),
        const MagicGapBox(height: 20),
        const DemoSection(title: 'Accounts'),
        for (final a in demoAccounts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _AccountTile(
              account: a,
              balance: state.balanceOf(a.id),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FintechAccountScreen(accountId: a.id),
                ),
              ),
            ),
          ),
        const MagicGapBox(height: 10),
        DemoSection(
          title: 'Recent activity',
          actionLabel: 'View all',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const FintechActivityScreen(),
            ),
          ),
        ),
        MagicPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              for (var i = 0; i < recent.length; i++) ...<Widget>[
                if (i > 0) const Divider(height: 1),
                _TxnTile(txn: recent[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _TotalBalanceCard extends StatelessWidget {
  const _TotalBalanceCard({required this.total});

  final Money total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            scheme.primary,
            Color.lerp(scheme.primary, scheme.tertiary, 0.55) ?? scheme.primary,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Total balance',
            style: TextStyle(
              color: scheme.onPrimary.withValues(alpha: 0.85),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              total.formatted,
              style: TextStyle(
                color: scheme.onPrimary,
                fontSize: 38,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _QuickAction(
                icon: Icons.swap_horiz,
                label: 'Transfer',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const FintechTransferScreen(),
                  ),
                ),
              ),
              _QuickAction(
                icon: Icons.qr_code_scanner,
                label: 'Scan',
                onTap: () =>
                    demoAction(context, 'Scanning is not part of this demo'),
              ),
              _QuickAction(
                icon: Icons.receipt_long_outlined,
                label: 'Bills',
                onTap: () => demoAction(context, 'No bills are due'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.onPrimary.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 18, color: scheme.onPrimary),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: scheme.onPrimary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.account,
    required this.balance,
    required this.onTap,
  });

  final Account account;
  final Money balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MagicPanel(
      padding: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: account.colour.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.account_balance, color: account.colour),
        ),
        title: Text(
          account.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('${account.kind} · ${account.number}'),
        trailing: Text(
          balance.formatted,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _TxnTile extends StatelessWidget {
  const _TxnTile({required this.txn, this.onTap});

  final Txn txn;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      leading: DemoAvatar(name: txn.merchant),
      title: Text(txn.merchant, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('${txn.category} · ${txn.whenLabel}'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Text(
            txn.amount.formatted,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: txn.isCredit ? const Color(0xFF1B7F4B) : scheme.onSurface,
            ),
          ),
          if (txn.pending)
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: MagicBadge('Pending', tone: MagicTone.warning),
            ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------- 2. Account

class FintechAccountScreen extends StatelessWidget {
  const FintechAccountScreen({super.key, required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context) {
    final state = FintechScope.of(context);
    final account = demoAccounts.firstWhere((a) => a.id == accountId);
    final txns = state.forAccount(accountId);

    return DemoPage(
      title: account.name,
      subtitle: '${account.kind} · ${account.number}',
      children: <Widget>[
        MagicPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Available balance',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  state.balanceOf(accountId).formatted,
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const MagicGapBox(height: 14),
              SmartFlex(
                gap: 10,
                children: <Widget>[
                  SmartFlexItem(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              FintechTransferScreen(fromAccountId: accountId),
                        ),
                      ),
                      icon: const Icon(Icons.swap_horiz),
                      label: const Text('Transfer'),
                    ),
                  ),
                  SmartFlexItem(
                    child: OutlinedButton.icon(
                      onPressed: () => demoAction(
                        context,
                        'Statement export is not in this demo',
                      ),
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('Statement'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const MagicGapBox(height: 18),
        const DemoSection(title: 'Transactions'),
        if (txns.isEmpty)
          const MagicEmptyState(
            title: 'Nothing here yet',
            message: 'Transactions on this account will appear here.',
            icon: Icons.receipt_long_outlined,
          )
        else
          MagicPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                for (var i = 0; i < txns.length; i++) ...<Widget>[
                  if (i > 0) const Divider(height: 1),
                  _TxnTile(
                    txn: txns[i],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FintechTransactionScreen(txn: txns[i]),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------- 3. Transaction

class FintechTransactionScreen extends StatelessWidget {
  const FintechTransactionScreen({super.key, required this.txn});

  final Txn txn;

  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'Transaction',
      children: <Widget>[
        Center(
          child: Column(
            children: <Widget>[
              DemoAvatar(name: txn.merchant, size: 64),
              const MagicGapBox(height: 12),
              Text(
                txn.merchant,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const MagicGapBox(height: 4),
              Text(
                txn.amount.formatted,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (txn.pending)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: MagicBadge('Pending', tone: MagicTone.warning),
                ),
            ],
          ),
        ),
        const MagicGapBox(height: 22),
        MagicPanel(
          child: Column(
            children: <Widget>[
              _DetailRow(label: 'Category', value: txn.category),
              _DetailRow(label: 'When', value: txn.whenLabel),
              _DetailRow(
                label: 'Account',
                value:
                    demoAccounts.firstWhere((a) => a.id == txn.accountId).name,
              ),
              _DetailRow(label: 'Reference', value: txn.id.toUpperCase()),
            ],
          ),
        ),
        const MagicGapBox(height: 16),
        SmartFlex(
          gap: 10,
          children: <Widget>[
            SmartFlexItem(
              child: OutlinedButton.icon(
                onPressed: () =>
                    demoAction(context, 'Nothing is actually disputed here'),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Dispute'),
              ),
            ),
            SmartFlexItem(
              child: OutlinedButton.icon(
                onPressed: () => demoAction(context, 'Receipt saved locally'),
                icon: const Icon(Icons.receipt_outlined),
                label: const Text('Receipt'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- 4. Activity

class FintechActivityScreen extends StatefulWidget {
  const FintechActivityScreen({super.key});

  @override
  State<FintechActivityScreen> createState() => _FintechActivityScreenState();
}

class _FintechActivityScreenState extends State<FintechActivityScreen> {
  String _query = '';
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final all = FintechScope.of(context).transactions;
    final categories = <String>{'All', ...all.map((t) => t.category)}.toList();
    final shown = all.where((t) {
      final matchesQuery = _query.isEmpty ||
          t.merchant.toLowerCase().contains(_query.toLowerCase());
      final matchesFilter = _filter == 'All' || t.category == _filter;
      return matchesQuery && matchesFilter;
    }).toList();

    return DemoPage(
      title: 'Activity',
      children: <Widget>[
        TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search transactions',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const MagicGapBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(categories[i]),
              selected: _filter == categories[i],
              onSelected: (_) => setState(() => _filter = categories[i]),
            ),
          ),
        ),
        const MagicGapBox(height: 14),
        Text(
          '${shown.length} of ${all.length} transactions',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const MagicGapBox(height: 8),
        if (shown.isEmpty)
          const MagicEmptyState(
            title: 'No matches',
            message: 'Try a different search or filter.',
            icon: Icons.search_off,
          )
        else
          MagicPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                for (var i = 0; i < shown.length; i++) ...<Widget>[
                  if (i > 0) const Divider(height: 1),
                  _TxnTile(
                    txn: shown[i],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FintechTransactionScreen(txn: shown[i]),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------- 5. Transfer

class FintechTransferScreen extends StatefulWidget {
  const FintechTransferScreen({super.key, this.fromAccountId});

  final String? fromAccountId;

  @override
  State<FintechTransferScreen> createState() => _FintechTransferScreenState();
}

class _FintechTransferScreenState extends State<FintechTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late String _from = widget.fromAccountId ?? demoAccounts.first.id;
  Payee? _payee = demoPayees.first;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  int? get _cents {
    final parsed = double.tryParse(_amount.text.replaceAll(',', ''));
    if (parsed == null) return null;
    return (parsed * 100).round();
  }

  void _review() {
    if (!_formKey.currentState!.validate()) return;
    final payee = _payee;
    if (payee == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FintechConfirmScreen(
          fromAccountId: _from,
          payee: payee,
          cents: _cents!,
          note: _note.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = FintechScope.of(context);
    final available = state.balanceOf(_from);

    return DemoPage(
      title: 'Send money',
      subtitle: 'Balances here are local to this demo. No payment is made.',
      children: <Widget>[
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              DropdownButtonFormField<String>(
                // ignore: deprecated_member_use
                value: _from,
                decoration: const InputDecoration(
                  labelText: 'From account',
                  border: OutlineInputBorder(),
                ),
                items: <DropdownMenuItem<String>>[
                  for (final a in demoAccounts)
                    DropdownMenuItem<String>(
                      value: a.id,
                      child: Text(
                        '${a.name} · ${state.balanceOf(a.id).formatted}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _from = v ?? _from),
              ),
              const MagicGapBox(height: 14),
              DropdownButtonFormField<Payee>(
                // ignore: deprecated_member_use
                value: _payee,
                decoration: const InputDecoration(
                  labelText: 'To',
                  border: OutlineInputBorder(),
                ),
                items: <DropdownMenuItem<Payee>>[
                  for (final p in demoPayees)
                    DropdownMenuItem<Payee>(
                      value: p,
                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() => _payee = v),
                validator: (v) => v == null ? 'Choose someone to pay' : null,
              ),
              const MagicGapBox(height: 14),
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: r'$ ',
                  border: const OutlineInputBorder(),
                  helperText: 'Available ${available.formatted}',
                ),
                validator: (_) {
                  final cents = _cents;
                  if (cents == null || cents <= 0) {
                    return 'Enter an amount greater than zero';
                  }
                  if (cents > available.cents) {
                    return 'That is more than this account holds';
                  }
                  return null;
                },
                onChanged: (_) => setState(() {}),
              ),
              const MagicGapBox(height: 14),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(
                  labelText: 'Reference (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const MagicGapBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _review,
                  child: const Text('Review transfer'),
                ),
              ),
            ],
          ),
        ),
        const MagicGapBox(height: 22),
        const DemoSection(title: 'Recent payees'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            for (final p in demoPayees)
              ActionChip(
                avatar: DemoAvatar(name: p.name, size: 24),
                label: Text(p.name),
                onPressed: () => setState(() => _payee = p),
              ),
          ],
        ),
      ],
    );
  }
}

// -------------------------------------------------------------- 6. Confirm

class FintechConfirmScreen extends StatefulWidget {
  const FintechConfirmScreen({
    super.key,
    required this.fromAccountId,
    required this.payee,
    required this.cents,
    required this.note,
  });

  final String fromAccountId;
  final Payee payee;
  final int cents;
  final String note;

  @override
  State<FintechConfirmScreen> createState() => _FintechConfirmScreenState();
}

class _FintechConfirmScreenState extends State<FintechConfirmScreen> {
  bool _sending = false;
  bool _sent = false;

  Future<void> _send() async {
    setState(() => _sending = true);
    // A visible pause so the button's loading state is real rather than
    // decorative. Nothing is contacted.
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    FintechScope.of(context).transfer(
      fromAccountId: widget.fromAccountId,
      payeeName: widget.payee.name,
      cents: widget.cents,
      note: widget.note,
    );
    setState(() {
      _sending = false;
      _sent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final account = demoAccounts.firstWhere(
      (a) => a.id == widget.fromAccountId,
    );

    if (_sent) {
      return DemoPage(
        title: 'Sent',
        children: <Widget>[
          const MagicGapBox(height: 20),
          Center(
            child: Column(
              children: <Widget>[
                Icon(
                  Icons.check_circle,
                  size: 72,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const MagicGapBox(height: 14),
                Text(
                  Money(widget.cents).formatted,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const MagicGapBox(height: 6),
                Text('sent to ${widget.payee.name}'),
                const MagicGapBox(height: 6),
                Text(
                  'Demo only — the balance above moved in memory and nothing '
                  'left this device.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const MagicGapBox(height: 26),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: const Text('Done'),
            ),
          ),
        ],
      );
    }

    return DemoPage(
      title: 'Review',
      children: <Widget>[
        MagicPanel(
          child: Column(
            children: <Widget>[
              Center(
                child: Column(
                  children: <Widget>[
                    DemoAvatar(name: widget.payee.name, size: 56),
                    const MagicGapBox(height: 10),
                    Text(
                      widget.payee.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      widget.payee.detail,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const MagicGapBox(height: 12),
                    Text(
                      Money(widget.cents).formatted,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const MagicGapBox(height: 16),
              const Divider(height: 1),
              const MagicGapBox(height: 10),
              _DetailRow(label: 'From', value: account.name),
              _DetailRow(label: 'Arrives', value: 'Instantly (demo)'),
              if (widget.note.isNotEmpty)
                _DetailRow(label: 'Reference', value: widget.note),
            ],
          ),
        ),
        const MagicGapBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _sending ? null : _send,
            icon: _sending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send),
            label: Text(_sending ? 'Sending' : 'Confirm and send'),
          ),
        ),
        const MagicGapBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: _sending ? null : () => Navigator.of(context).pop(),
            child: const Text('Back'),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- 7. Cards

class FintechCardsScreen extends StatelessWidget {
  const FintechCardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FintechScope.of(context);
    return DemoPage(
      title: 'Cards',
      children: <Widget>[
        for (final a in demoAccounts)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _BankCard(
              account: a,
              frozen: state.isFrozen(a.id),
              onFreeze: () => state.toggleFreeze(a.id),
              onDetails: () => demoAction(
                context,
                'Full card numbers are not part of this demo',
              ),
            ),
          ),
      ],
    );
  }
}

class _BankCard extends StatelessWidget {
  const _BankCard({
    required this.account,
    required this.frozen,
    required this.onFreeze,
    required this.onDetails,
  });

  final Account account;
  final bool frozen;
  final VoidCallback onFreeze;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AspectRatio(
          aspectRatio: 1.6,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  account.colour,
                  Color.lerp(account.colour, Colors.black, 0.35)!,
                ],
              ),
            ),
            foregroundDecoration: frozen
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: Colors.black.withValues(alpha: 0.45),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        account.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    const Icon(Icons.contactless, color: Colors.white70),
                  ],
                ),
                const Spacer(),
                Text(
                  account.number,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    letterSpacing: 2.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  account.kind.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
        const MagicGapBox(height: 10),
        SmartFlex(
          gap: 10,
          children: <Widget>[
            SmartFlexItem(
              child: OutlinedButton.icon(
                onPressed: onFreeze,
                icon: Icon(frozen ? Icons.lock_open : Icons.ac_unit),
                label: Text(frozen ? 'Unfreeze' : 'Freeze'),
              ),
            ),
            SmartFlexItem(
              child: OutlinedButton.icon(
                onPressed: onDetails,
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Details'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ------------------------------------------------------------- 8. Insights

class FintechInsightsScreen extends StatelessWidget {
  const FintechInsightsScreen({super.key});

  static const List<String> _ranges = <String>[
    '7 days',
    '30 days',
    '12 months',
  ];

  @override
  Widget build(BuildContext context) {
    final state = FintechScope.of(context);
    final total = demoSpendByCategory.values.fold<int>(0, (a, b) => a + b);

    return DemoPage(
      title: 'Insights',
      children: <Widget>[
        Wrap(
          spacing: 8,
          children: <Widget>[
            for (final r in _ranges)
              ChoiceChip(
                label: Text(r),
                selected: state.range == r,
                onSelected: (_) => state.setRange(r),
              ),
          ],
        ),
        const MagicGapBox(height: 16),
        SmartGrid(
          minItemWidth: 220,
          balanceRows: true,
          sizing: SmartGridSizing.intrinsic,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: <Widget>[
            MagicStatCard(
              label: 'Spent',
              value: Money(total).formatted,
              icon: Icons.payments_outlined,
              caption: 'in the last ${state.range}',
            ),
            MagicStatCard(
              label: 'Biggest category',
              value: 'Groceries',
              icon: Icons.local_grocery_store_outlined,
              caption: Money(demoSpendByCategory['Groceries']!).formatted,
            ),
          ],
        ),
        const MagicGapBox(height: 20),
        const DemoSection(title: 'Where it went'),
        MagicPanel(
          child: Column(
            children: <Widget>[
              for (final entry in demoSpendByCategory.entries)
                _SpendBar(
                  label: entry.key,
                  amount: Money(entry.value),
                  fraction: entry.value / total,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpendBar extends StatelessWidget {
  const _SpendBar({
    required this.label,
    required this.amount,
    required this.fraction,
  });

  final String label;
  final Money amount;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                amount.formatted,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fraction.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------- 9. Profile

class FintechProfileScreen extends StatefulWidget {
  const FintechProfileScreen({super.key});

  @override
  State<FintechProfileScreen> createState() => _FintechProfileScreenState();
}

class _FintechProfileScreenState extends State<FintechProfileScreen> {
  bool _faceId = true;
  bool _notifications = true;
  bool _roundUps = false;

  @override
  Widget build(BuildContext context) {
    return DemoPage(
      title: 'Profile',
      children: <Widget>[
        Center(
          child: Column(
            children: const <Widget>[
              DemoAvatar(name: 'Arun Kumar', size: 72),
              MagicGapBox(height: 10),
              Text(
                'Arun Kumar',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              Text('Member since 2019'),
            ],
          ),
        ),
        const MagicGapBox(height: 22),
        MagicPanel(
          title: 'Security',
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              SwitchListTile(
                title: const Text('Biometric sign-in'),
                subtitle: const Text('Demo setting, stored in memory'),
                value: _faceId,
                onChanged: (v) => setState(() => _faceId = v),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Push notifications'),
                value: _notifications,
                onChanged: (v) => setState(() => _notifications = v),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Round up purchases'),
                subtitle: const Text('Save the change from every payment'),
                value: _roundUps,
                onChanged: (v) => setState(() => _roundUps = v),
              ),
            ],
          ),
        ),
        const MagicGapBox(height: 16),
        MagicPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Statements'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => demoAction(context, 'No statements in this demo'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text('Help'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => demoAction(context, 'Help is not wired up'),
              ),
            ],
          ),
        ),
        const MagicGapBox(height: 16),
        MagicPanel(
          child: Text(
            'This is a demonstration app. There is no bank, no account and '
            'no money. Every balance and transaction is invented and lives '
            'only in memory for as long as the app is open.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
