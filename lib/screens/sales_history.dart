import 'package:flutter/material.dart';

import '../db.dart';
import '../print.dart';
import '../utils.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  DateTimeRange range = DateTimeRange(start: DateTime.now(), end: DateTime.now());
  final searchC = TextEditingController();
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final q = searchC.text.trim();
    final args = <Object?>[ymd(range.start), ymd(range.end)];
    var sql = 'SELECT s.*, (SELECT COUNT(*) FROM sale_items i WHERE i.sale_id=s.id) items '
        'FROM sales s WHERE substr(s.date,1,10) BETWEEN ? AND ?';
    if (q.isNotEmpty) {
      sql += ' AND (s.customer_name LIKE ? OR s.customer_phone LIKE ? OR CAST(s.id AS TEXT)=? '
          'OR s.id IN (SELECT sale_id FROM sale_items WHERE imei LIKE ? OR name LIKE ?))';
      args.addAll(['%$q%', '%$q%', q, '%$q%', '%$q%']);
    }
    sql += ' ORDER BY s.id DESC';
    final r = await AppDb.query(sql, args);
    if (!mounted) return;
    setState(() => rows = r);
  }

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: range,
    );
    if (r != null) {
      setState(() => range = r);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = rows.fold<num>(0, (a, r) => a + asNum(r['total']));
    final profit = rows.fold<num>(0, (a, r) => a + asNum(r['profit']));
    return Scaffold(
      appBar: AppBar(title: const Text('Sales History')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: searchC,
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Bill no, customer, IMEI'),
                  onChanged: (_) => _load(),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _pickRange,
                icon: const Icon(Icons.date_range),
                label: Text(ymd(range.start) == ymd(range.end)
                    ? showDay(range.start)
                    : '${showDay(range.start)} - ${showDay(range.end)}'),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Text('${rows.length} bills'),
              const Spacer(),
              Text('Sale ${rs(total)}  •  Munafa ${rs(profit)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ]),
          ),
          const Divider(height: 1),
          Expanded(
            child: rows.isEmpty
                ? const EmptyView('Is tareekh mein koi sale nahi')
                : ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final s = rows[i];
                      final name = asStr(s['customer_name']);
                      return ListTile(
                        leading: CircleAvatar(child: Text('${s['id']}')),
                        title: Text(name.isEmpty ? 'Walk-in customer' : name),
                        subtitle: Text(
                            '${showDate(s['date'])}  •  ${numText(s['items'])} items'),
                        trailing: Text(rs(s['total']),
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        onTap: () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      SaleDetailScreen(id: s['id'] as int)));
                          _load();
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class SaleDetailScreen extends StatefulWidget {
  const SaleDetailScreen({super.key, required this.id});
  final int id;

  @override
  State<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends State<SaleDetailScreen> {
  Map<String, Object?>? s;
  List<Map<String, Object?>> items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await AppDb.row('SELECT * FROM sales WHERE id=?', [widget.id]);
    final it = await AppDb.query(
        'SELECT * FROM sale_items WHERE sale_id=?', [widget.id]);
    if (!mounted) return;
    if (r == null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      s = r;
      items = it;
    });
  }

  Future<void> _return() async {
    final ok = await confirm(
        context,
        'Sale wapis / cancel',
        'Poora bill cancel ho jayega. Mobiles wapis stock mein aur accessories ki qty wapis ho jayegi. Theek hai?',
        yes: 'Cancel bill');
    if (!ok) return;
    await AppDb.returnSale(widget.id);
    if (!mounted) return;
    toast(context, 'Bill cancel ho gaya, stock wapis');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final sale = s;
    if (sale == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final total = asNum(sale['total']);
    final paid = asNum(sale['paid']);
    return Scaffold(
      appBar: AppBar(
        title: Text('Bill #${widget.id}'),
        actions: [
          IconButton(
              tooltip: 'Print',
              icon: const Icon(Icons.print),
              onPressed: () => printSaleReceipt(widget.id)),
          IconButton(
              tooltip: 'Return / Cancel',
              icon: const Icon(Icons.undo),
              onPressed: _return),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FormWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InfoRow('Date', showDate(sale['date'])),
                InfoRow('Customer', asStr(sale['customer_name'])),
                InfoRow('Mobile', asStr(sale['customer_phone'])),
                const Divider(),
                for (final it in items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(it['type'] == 'phone'
                        ? Icons.phone_android
                        : Icons.headphones),
                    title: Text(asStr(it['name'])),
                    subtitle: Text([
                      if (asStr(it['imei']).isNotEmpty) 'IMEI ${asStr(it['imei'])}',
                      '${numText(it['qty'])} x ${rs(it['price'])}',
                      if (asNum(it['warranty_days']) > 0)
                        'Warranty ${numText(it['warranty_days'])} din',
                    ].join('  •  ')),
                    trailing: Text(rs(asNum(it['price']) * asNum(it['qty']))),
                  ),
                const Divider(),
                InfoRow('Subtotal', rs(sale['subtotal'])),
                InfoRow('Discount', asNum(sale['discount']) > 0 ? rs(sale['discount']) : ''),
                InfoRow('Total', rs(total), bold: true),
                InfoRow('Wusool', rs(paid)),
                InfoRow('Baqi', total - paid > 0 ? rs(total - paid) : '', bold: true),
                InfoRow('Munafa', rs(sale['profit'])),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
