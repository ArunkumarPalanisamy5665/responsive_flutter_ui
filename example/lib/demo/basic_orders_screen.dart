import 'package:flutter/material.dart';

/// A deliberately plain screen, written the way a lot of real Flutter code
/// looks before any design work: hardcoded colours, raw `Container` cards,
/// uniform 8px padding, no responsive constraint.
///
/// It carries genuine behaviour — a controller, mutable state, an async call,
/// a conditional and a navigation push — so the upgrade engine has something
/// real to preserve.
class BasicOrdersScreen extends StatefulWidget {
  const BasicOrdersScreen({super.key});

  @override
  State<BasicOrdersScreen> createState() => _BasicOrdersScreenState();
}

class _BasicOrdersScreenState extends State<BasicOrdersScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _navIndex = 0;
  bool _loading = false;

  List<Map<String, String>> get _orders => <Map<String, String>>[
        <String, String>{'id': 'A-1042', 'total': r'$248.00', 'state': 'Paid'},
        <String, String>{
          'id': 'A-1041',
          'total': r'$96.50',
          'state': 'Pending'
        },
        <String, String>{
          'id': 'A-1040',
          'total': r'$1,310.00',
          'state': 'Paid'
        },
      ];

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
    return Scaffold(
      backgroundColor: Color(0xFFEFEFEF),
      appBar: AppBar(title: Text('Orders')),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (int i) => setState(() => _navIndex = i),
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.list), label: 'Orders'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Account'),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              decoration: BoxDecoration(
                color: Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(4.0),
              ),
              padding: EdgeInsets.all(8.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(hintText: 'Search orders'),
                onSubmitted: (String v) => _openOrder(v),
              ),
            ),
            SizedBox(height: 8.0),
            Container(
              decoration: BoxDecoration(
                color: Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(4.0),
              ),
              padding: EdgeInsets.all(8.0),
              child: Column(
                children: <Widget>[
                  for (final Map<String, String> o in _orders)
                    ListTile(
                      title: Text(o['id']!),
                      subtitle: Text(o['state']!),
                      trailing: Text(o['total']!),
                      onTap: () => _openOrder(o['id']!),
                    ),
                ],
              ),
            ),
            SizedBox(height: 8.0),
            ElevatedButton(
              onPressed: _loading ? null : _refresh,
              child: Text(_loading ? 'Refreshing...' : 'Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
