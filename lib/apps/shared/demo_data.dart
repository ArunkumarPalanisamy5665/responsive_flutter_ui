library;

import 'package:flutter/material.dart';

/// Sample data for the demo apps.
///
/// All of it is invented for this repository: fictional people, fictional
/// companies, fictional amounts. Nothing is scraped, nothing is copied from
/// a real product, and no asset with someone else's rights is bundled.
/// Images are drawn at runtime from initials and colour, so there are no
/// third-party photographs to license.

@immutable
class Money {
  const Money(this.cents, {this.currency = r'$'});

  final int cents;
  final String currency;

  String get formatted {
    final negative = cents < 0;
    final v = cents.abs();
    final whole = (v ~/ 100).toString();
    final grouped = whole.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]},',
    );
    final pennies = (v % 100).toString().padLeft(2, '0');
    return '${negative ? '-' : ''}$currency$grouped.$pennies';
  }

  Money operator +(Money other) => Money(cents + other.cents);
}

@immutable
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.number,
    required this.balance,
    required this.kind,
    required this.colour,
  });

  final String id;
  final String name;
  final String number;
  final Money balance;
  final String kind;
  final Color colour;
}

@immutable
class Txn {
  const Txn({
    required this.id,
    required this.merchant,
    required this.category,
    required this.amount,
    required this.whenLabel,
    required this.accountId,
    this.pending = false,
  });

  final String id;
  final String merchant;
  final String category;
  final Money amount;
  final String whenLabel;
  final String accountId;
  final bool pending;

  bool get isCredit => amount.cents > 0;
}

@immutable
class Payee {
  const Payee(this.id, this.name, this.detail);
  final String id;
  final String name;
  final String detail;
}

const List<Account> demoAccounts = <Account>[
  Account(
    id: 'everyday',
    name: 'Everyday',
    number: '•••• 4417',
    balance: Money(482613),
    kind: 'Current account',
    colour: Color(0xFF465D91),
  ),
  Account(
    id: 'savings',
    name: 'Rainy day',
    number: '•••• 2095',
    balance: Money(1294450),
    kind: 'Savings',
    colour: Color(0xFF1B7F6B),
  ),
  Account(
    id: 'travel',
    name: 'Travel card',
    number: '•••• 8830',
    balance: Money(36120),
    kind: 'Prepaid',
    colour: Color(0xFF8A4FBE),
  ),
];

const List<Txn> demoTransactions = <Txn>[
  Txn(
    id: 't1',
    merchant: 'Northwind Coffee',
    category: 'Eating out',
    amount: Money(-460),
    whenLabel: 'Today, 08:12',
    accountId: 'everyday',
  ),
  Txn(
    id: 't2',
    merchant: 'Harbour Transit',
    category: 'Travel',
    amount: Money(-275),
    whenLabel: 'Today, 07:48',
    accountId: 'travel',
  ),
  Txn(
    id: 't3',
    merchant: 'Salary — Contoso Ltd',
    category: 'Income',
    amount: Money(412000),
    whenLabel: 'Yesterday',
    accountId: 'everyday',
  ),
  Txn(
    id: 't4',
    merchant: 'Greenfield Market',
    category: 'Groceries',
    amount: Money(-6284),
    whenLabel: 'Yesterday',
    accountId: 'everyday',
  ),
  Txn(
    id: 't5',
    merchant: 'Lumen Energy',
    category: 'Bills',
    amount: Money(-8930),
    whenLabel: '2 days ago',
    accountId: 'everyday',
    pending: true,
  ),
  Txn(
    id: 't6',
    merchant: 'Transfer to Rainy day',
    category: 'Transfer',
    amount: Money(-50000),
    whenLabel: '3 days ago',
    accountId: 'everyday',
  ),
  Txn(
    id: 't7',
    merchant: 'Atlas Books',
    category: 'Shopping',
    amount: Money(-2199),
    whenLabel: '4 days ago',
    accountId: 'everyday',
  ),
  Txn(
    id: 't8',
    merchant: 'Refund — Atlas Books',
    category: 'Shopping',
    amount: Money(2199),
    whenLabel: '5 days ago',
    accountId: 'everyday',
  ),
];

const List<Payee> demoPayees = <Payee>[
  Payee('p1', 'Priya Raman', 'Everyday •••• 1182'),
  Payee('p2', 'Daniel Okafor', 'Savings •••• 7741'),
  Payee('p3', 'Mei Lin', 'Current •••• 3360'),
  Payee('p4', 'Lumen Energy', 'Biller reference 88-220'),
];

/// Spend per category, for the insights screen. Cents.
const Map<String, int> demoSpendByCategory = <String, int>{
  'Groceries': 24180,
  'Eating out': 11240,
  'Travel': 8315,
  'Bills': 19860,
  'Shopping': 7420,
  'Other': 3190,
};

/// A deterministic colour for a name, so avatars are stable between runs.
Color avatarColour(String seed) {
  var hash = 0;
  for (final unit in seed.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  const palette = <Color>[
    Color(0xFF465D91),
    Color(0xFF1B7F6B),
    Color(0xFF8A4FBE),
    Color(0xFFB4683A),
    Color(0xFF2F6FB5),
    Color(0xFF9A3B5C),
  ];
  return palette[hash % palette.length];
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    return parts.first.characters.take(2).toString().toUpperCase();
  }
  return (parts.first.characters.first + parts.last.characters.first)
      .toUpperCase();
}

/// An avatar drawn from initials. No bundled photographs, no licensing.
class DemoAvatar extends StatelessWidget {
  const DemoAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colour = avatarColour(name);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.18),
        shape: BoxShape.circle,
      ),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: colour,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}
