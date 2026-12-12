import 'package:flutter/material.dart';

import '../db.dart';
import '../utils.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String preset = 'today';
  DateTimeRange range = DateTimeRange(start: DateTime.now(), end: DateTime.now());
  Map<String, num> v = {};
  List<Map<String, Object?>> topModels = [];
  List<Map<String, Object?>> techs = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _setPreset(String p) {
    final now = DateTime.now();
    DateTimeRange r;
    switch (p) {
      case 'yesterday':
        final y = now.subtract(const Duration(days: 1));
        r = DateTimeRange(start: y, end: y);
        break;
      case 'month':
        r = DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
        break;
      case 'lastmonth':
        r = DateTimeRange(
            start: DateTime(now.year, now.month - 1, 1),
            end: DateTime(now.year, now.month, 0));
        break;
      default:
        r = DateTimeRange(start: now, end: now);
    }
    setState(() {
      preset = p;
      range = r;
    });
    _load();
  }

  Future<void> _custom() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: range,
    );
    if (r == null) return;
    setState(() {
      preset = 'custom';
      range = r;
    });
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final a = ymd(range.start), b = ymd(range.end);
    const between = 'substr(date,1,10) BETWEEN ? AND ?';

    final sales = await AppDb.row(
        'SELECT COUNT(*) c, COALESCE(SUM(total),0) t, COALESCE(SUM(profit),0) p, '
        'COALESCE(SUM(discount),0) d, COALESCE(SUM(total-paid),0) due '
        'FROM sales WHERE $between',
        [a, b]);
    final phonesSold = await AppDb.scalar(
        "SELECT COUNT(*) FROM sale_items i JOIN sales s ON s.id=i.sale_id "
        "WHERE i.type='phone' AND substr(s.date,1,10) BETWEEN ? AND ?",
        [a, b]);
    final accSold = await AppDb.scalar(
        "SELECT COALESCE(SUM(i.qty),0) FROM sale_items i JOIN sales s ON s.id=i.sale_id "
        "WHERE i.type='accessory' AND substr(s.date,1,10) BETWEEN ? AND ?",
        [a, b]);
    final rep = await AppDb.row(
        "SELECT COUNT(*) c, COALESCE(SUM(final_charge),0) t, COALESCE(SUM(parts_cost),0) p "
        "FROM repairs WHERE status='delivered' AND substr(delivered_date,1,10) BETWEEN ? AND ?",
        [a, b]);
    final repIn = await AppDb.scalar(
        'SELECT COUNT(*) FROM repairs WHERE $between', [a, b]);
    final com = await AppDb.scalar(
        "SELECT COALESCE(SUM(commission),0) FROM cash_entries WHERE type != 'Kharcha' AND $between",
        [a, b]);
    final exp = await AppDb.scalar(
        "SELECT COALESCE(SUM(amount),0) FROM cash_entries WHERE type = 'Kharcha' AND $between",
        [a, b]);
    final bought = await AppDb.row(
        'SELECT COUNT(*) c, COALESCE(SUM(cost),0) t FROM phones WHERE substr(purchase_date,1,10) BETWEEN ? AND ?',
        [a, b]);
    final stockPhones = await AppDb.row(
        "SELECT COUNT(*) c, COALESCE(SUM(cost),0) t FROM phones WHERE status='in_stock'");
    final stockAcc = await AppDb.scalar(
        'SELECT COALESCE(SUM(cost*qty),0) FROM accessories');
    final top = await AppDb.query(
        "SELECT i.name, COUNT(*) c, SUM(i.price - i.cost) p FROM sale_items i "
        "JOIN sales s ON s.id=i.sale_id WHERE i.type='phone' AND substr(s.date,1,10) BETWEEN ? AND ? "
        'GROUP BY i.name ORDER BY c DESC LIMIT 10',
        [a, b]);
    final tech = await AppDb.query(
        "SELECT COALESCE(NULLIF(technician,''),'(koi naam nahi)') name, COUNT(*) c, "
        'SUM(final_charge - parts_cost) p FROM repairs '
        "WHERE status='delivered' AND substr(delivered_date,1,10) BETWEEN ? AND ? "
        'GROUP BY name ORDER BY c DESC',
        [a, b]);

    final saleProfit = asNum(sales?['p']);
    final repProfit = asNum(rep?['t']) - asNum(rep?['p']);
    if (!mounted) return;
    setState(() {
      v = {
        'bills': asNum(sales?['c']),
        'saleTotal': asNum(sales?['t']),
        'saleProfit': saleProfit,
        'discount': asNum(sales?['d']),
        'due': asNum(sales?['due']),
        'phonesSold': phonesSold,
        'accSold': accSold,
        'repDelivered': asNum(rep?['c']),
        'repIncome': asNum(rep?['t']),
        'repProfit': repProfit,
        'repIn': repIn,
        'commission': com,
        'expense': exp,
        'net': saleProfit + repProfit + com - exp,
        'boughtCount': asNum(bought?['c']),
        'boughtValue': asNum(bought?['t']),
        'stockCount': asNum(stockPhones?['c']),
        'stockValue': asNum(stockPhones?['t']),
        'accValue': stockAcc,
      };
      topModels = top;
      techs = tech;
      loading = false;
    });
  }

  Widget _card(String title, List<Widget> rows) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const Divider(),
              ...rows,
            ],
          ),
        ),
      );

  Widget _row(String label, String value, {bool bold = false, Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(label)),
          Text(value,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                  color: color)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    num g(String k) => v[k] ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in const [
                ['today', 'Aaj'],
                ['yesterday', 'Kal'],
                ['month', 'Is mahine'],
                ['lastmonth', 'Pichle mahine'],
              ])
                ChoiceChip(
                  label: Text(p[1]),
                  selected: preset == p[0],
                  onSelected: (_) => _setPreset(p[0]),
                ),
              ActionChip(
                avatar: const Icon(Icons.date_range, size: 18),
                label: Text(preset == 'custom'
                    ? '${showDay(range.start)} - ${showDay(range.end)}'
                    : 'Apni tareekh'),
                onPressed: _custom,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            _card('Khalis Munafa', [
              _row('Sale ka munafa', rs(g('saleProfit'))),
              _row('Repairing ka munafa', rs(g('repProfit'))),
              _row('JazzCash/Load commission', rs(g('commission'))),
              _row('Kharcha', '- ${rs(g('expense'))}', color: Colors.red),
              const Divider(),
              _row('Net munafa', rs(g('net')),
                  bold: true, color: g('net') >= 0 ? Colors.green : Colors.red),
            ]),
            _card('Sale', [
              _row('Bills', numText(g('bills'))),
              _row('Kul sale', rs(g('saleTotal')), bold: true),
              _row('Mobiles bike', numText(g('phonesSold'))),
              _row('Accessories bikin (pcs)', numText(g('accSold'))),
              _row('Discount diya', rs(g('discount'))),
              if (g('due') > 0) _row('Udhaar baqi', rs(g('due')), color: Colors.red),
            ]),
            _card('Repairing', [
              _row('Naye job aaye', numText(g('repIn'))),
              _row('Deliver hue', numText(g('repDelivered'))),
              _row('Charges wusool', rs(g('repIncome'))),
              _row('Munafa', rs(g('repProfit')), bold: true),
              for (final t in techs)
                _row('  ${asStr(t['name'])} (${numText(t['c'])} jobs)',
                    rs(t['p'])),
            ]),
            _card('Khareed aur Stock', [
              _row('Is muddat mein mobile khareede',
                  '${numText(g('boughtCount'))}  •  ${rs(g('boughtValue'))}'),
              _row('Stock mein mobiles', numText(g('stockCount'))),
              _row('Mobiles stock value', rs(g('stockValue'))),
              _row('Accessories stock value', rs(g('accValue'))),
            ]),
            if (topModels.isNotEmpty)
              _card('Sab se zyada bikne wale models', [
                for (final t in topModels)
                  _row('${asStr(t['name'])}  (${numText(t['c'])})',
                      'munafa ${rs(t['p'])}'),
              ]),
          ],
        ],
      ),
    );
  }
}
