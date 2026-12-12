import 'package:flutter/material.dart';

import '../db.dart';
import '../main.dart';
import '../utils.dart';
import 'accessories.dart';
import 'cash.dart';
import 'phones.dart';
import 'repairs.dart';
import 'reports.dart';
import 'sale.dart';
import 'sales_history.dart';
import 'settings.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  num saleCount = 0, saleTotal = 0, profit = 0;
  num inStock = 0, repairsOpen = 0, repairsReady = 0, commission = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = todayYmd();
    final s = await AppDb.row(
        'SELECT COUNT(*) c, COALESCE(SUM(total),0) t, COALESCE(SUM(profit),0) p '
        'FROM sales WHERE substr(date,1,10)=?',
        [t]);
    final stock =
        await AppDb.scalar("SELECT COUNT(*) FROM phones WHERE status='in_stock'");
    final open = await AppDb.scalar(
        "SELECT COUNT(*) FROM repairs WHERE status!='delivered'");
    final ready =
        await AppDb.scalar("SELECT COUNT(*) FROM repairs WHERE status='ready'");
    final com = await AppDb.scalar(
        'SELECT COALESCE(SUM(commission),0) FROM cash_entries WHERE substr(date,1,10)=?',
        [t]);
    if (!mounted) return;
    setState(() {
      saleCount = asNum(s?['c']);
      saleTotal = asNum(s?['t']);
      profit = asNum(s?['p']);
      inStock = stock;
      repairsOpen = open;
      repairsReady = ready;
      commission = com;
    });
  }

  Future<void> _go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final menu = <_MenuItem>[
      _MenuItem('Nayi Sale', Icons.point_of_sale, Colors.green,
          () => _go(const SaleScreen())),
      _MenuItem('Mobile Stock', Icons.phone_android, kNavy,
          () => _go(const PhonesScreen())),
      _MenuItem('Mobile Khareed', Icons.add_box, Colors.indigo,
          () => _go(const PhoneFormScreen())),
      _MenuItem('Accessories', Icons.headphones, Colors.teal,
          () => _go(const AccessoriesScreen())),
      _MenuItem('Repairing', Icons.build, Colors.orange,
          () => _go(const RepairsScreen())),
      _MenuItem('JazzCash / Load', Icons.account_balance_wallet, Colors.red,
          () => _go(const CashScreen())),
      _MenuItem('IMEI Search', Icons.search, Colors.purple,
          () => _go(const PhonesScreen(initialStatus: 'all'))),
      _MenuItem('Sales History', Icons.receipt_long, Colors.brown,
          () => _go(const SalesHistoryScreen())),
      _MenuItem('Reports', Icons.bar_chart, Colors.blueGrey,
          () => _go(const ReportsScreen())),
      _MenuItem('Settings', Icons.settings, Colors.grey,
          () => _go(const SettingsScreen())),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppSettings.shopName),
            const Text('Hanna Mobile POS',
                style: TextStyle(fontSize: 12, color: kGold)),
          ],
        ),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth > 1000
              ? 5
              : c.maxWidth > 650
                  ? 4
                  : 3;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _stat('Aaj ki Sale', rs(saleTotal), '$saleCount bills',
                      Colors.green),
                  _stat('Aaj ka Munafa', rs(profit), 'sale profit', kNavy),
                  _stat('Stock Mobiles', '$inStock', 'dukaan mein',
                      Colors.indigo),
                  _stat('Repairing', '$repairsOpen pending',
                      '$repairsReady ready', Colors.orange),
                  _stat('Commission', rs(commission), 'JazzCash/Load aaj',
                      Colors.red),
                ],
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.1,
                children: menu.map(_tile).toList(),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _stat(String title, String value, String sub, Color color) {
    return SizedBox(
      width: 165,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 4),
              Text(value,
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold, color: color)),
              Text(sub, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(_MenuItem m) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: m.onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: m.color.withValues(alpha: 0.12),
              child: Icon(m.icon, color: m.color),
            ),
            const SizedBox(height: 8),
            Text(m.title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _MenuItem {
  _MenuItem(this.title, this.icon, this.color, this.onTap);
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}
