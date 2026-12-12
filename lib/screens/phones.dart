import 'package:flutter/material.dart';

import '../db.dart';
import '../utils.dart';
import 'repairs.dart';
import 'sale.dart';
import 'sales_history.dart';

String phoneTitle(Map<String, Object?> m) => [
      asStr(m['brand']),
      asStr(m['model']),
      asStr(m['storage']),
      asStr(m['color']),
    ].where((e) => e.trim().isNotEmpty).join(' ');

Widget phoneStatusChip(Object? status) {
  switch (status) {
    case 'in_stock':
      return const StatusChip('Stock', Colors.green);
    case 'sold':
      return const StatusChip('Sold', Colors.red);
    default:
      return StatusChip(asStr(status), Colors.grey);
  }
}

// ======================= LIST =======================
class PhonesScreen extends StatefulWidget {
  const PhonesScreen({super.key, this.initialStatus = 'in_stock'});
  final String initialStatus;

  @override
  State<PhonesScreen> createState() => _PhonesScreenState();
}

class _PhonesScreenState extends State<PhonesScreen> {
  final searchC = TextEditingController();
  late String status = widget.initialStatus;
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final where = <String>[];
    final args = <Object?>[];
    if (status != 'all') {
      where.add('status=?');
      args.add(status);
    }
    final q = searchC.text.trim();
    if (q.isNotEmpty) {
      where.add(
          '(imei1 LIKE ? OR imei2 LIKE ? OR model LIKE ? OR brand LIKE ? OR seller_name LIKE ?)');
      args.addAll(List.filled(5, '%$q%'));
    }
    final sql = 'SELECT * FROM phones '
        '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
        'ORDER BY id DESC LIMIT 500';
    final r = await AppDb.query(sql, args);
    if (!mounted) return;
    setState(() => rows = r);
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final stockValue = rows
        .where((r) => r['status'] == 'in_stock')
        .fold<num>(0, (a, r) => a + asNum(r['cost']));
    return Scaffold(
      appBar: AppBar(title: const Text('Mobile Stock / IMEI')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(const PhoneFormScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Mobile Khareed'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              controller: searchC,
              autofocus: widget.initialStatus == 'all',
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'IMEI, model, brand ya seller ka naam',
              ),
              onChanged: (_) => _load(),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (final s in const [
                  ['in_stock', 'Stock mein'],
                  ['sold', 'Sold'],
                  ['all', 'Sab'],
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s[1]),
                      selected: status == s[0],
                      onSelected: (_) {
                        setState(() => status = s[0]);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text('${rows.length} mobiles'),
                const Spacer(),
                if (status != 'sold') Text('Stock value: ${rs(stockValue)}'),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: rows.isEmpty
                ? const EmptyView('Koi mobile nahi mila')
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final m = rows[i];
                      final used = m['cond'] == 'used';
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              used ? Colors.orange.shade100 : Colors.blue.shade50,
                          child: Text(used ? 'U' : 'N'),
                        ),
                        title: Text(phoneTitle(m)),
                        subtitle: Text(
                            'IMEI: ${asStr(m['imei1'])}\nSale rate: ${rs(m['price'])}'),
                        isThreeLine: true,
                        trailing: phoneStatusChip(m['status']),
                        onTap: () => _open(PhoneDetailScreen(id: m['id'] as int)),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ======================= FORM =======================
class PhoneFormScreen extends StatefulWidget {
  const PhoneFormScreen({super.key, this.phone});
  final Map<String, Object?>? phone;

  @override
  State<PhoneFormScreen> createState() => _PhoneFormScreenState();
}

class _PhoneFormScreenState extends State<PhoneFormScreen> {
  String cond = 'new';
  final brandC = TextEditingController();
  final modelC = TextEditingController();
  final storageC = TextEditingController();
  final colorC = TextEditingController();
  final imei1C = TextEditingController();
  final imei2C = TextEditingController();
  final costC = TextEditingController();
  final priceC = TextEditingController();
  final supplierC = TextEditingController();
  final sellerC = TextEditingController();
  final cnicC = TextEditingController();
  final sellerPhoneC = TextEditingController();
  final notesC = TextEditingController();
  bool keepAdding = false;

  bool get editing => widget.phone != null;

  @override
  void initState() {
    super.initState();
    final m = widget.phone;
    if (m != null) {
      cond = asStr(m['cond']).isEmpty ? 'new' : asStr(m['cond']);
      brandC.text = asStr(m['brand']);
      modelC.text = asStr(m['model']);
      storageC.text = asStr(m['storage']);
      colorC.text = asStr(m['color']);
      imei1C.text = asStr(m['imei1']);
      imei2C.text = asStr(m['imei2']);
      costC.text = numText(m['cost']);
      priceC.text = numText(m['price']);
      supplierC.text = asStr(m['supplier']);
      sellerC.text = asStr(m['seller_name']);
      cnicC.text = asStr(m['seller_cnic']);
      sellerPhoneC.text = asStr(m['seller_phone']);
      notesC.text = asStr(m['notes']);
    }
  }

  Future<void> _save() async {
    final imei1 = imei1C.text.trim();
    final imei2 = imei2C.text.trim();
    if (modelC.text.trim().isEmpty || imei1.isEmpty) {
      toast(context, 'Model aur IMEI 1 zaroori hain');
      return;
    }
    if (cond == 'used' && sellerC.text.trim().isEmpty) {
      toast(context, 'Purana mobile: bechne wale ka naam likhein');
      return;
    }
    final valid = RegExp(r'^\d{15}$');
    if (!valid.hasMatch(imei1) || (imei2.isNotEmpty && !valid.hasMatch(imei2))) {
      final ok = await confirm(context, 'IMEI check',
          'IMEI 15 hindson ka nahi lag raha. Phir bhi save karein?');
      if (!ok) return;
    }
    // Same IMEI already in stock?
    final dup = await AppDb.row(
        "SELECT id FROM phones WHERE status='in_stock' AND id != ? AND "
        '(imei1 IN (?, ?) OR (imei2 != \'\' AND imei2 IN (?, ?)))',
        [widget.phone?['id'] ?? -1, imei1, imei2, imei1, imei2]);
    if (dup != null) {
      toast(context, 'Yeh IMEI pehle se stock mein hai');
      return;
    }

    final data = <String, Object?>{
      'brand': brandC.text.trim(),
      'model': modelC.text.trim(),
      'storage': storageC.text.trim(),
      'color': colorC.text.trim(),
      'imei1': imei1,
      'imei2': imei2,
      'cond': cond,
      'cost': parseNum(costC.text),
      'price': parseNum(priceC.text),
      'supplier': cond == 'new' ? supplierC.text.trim() : '',
      'seller_name': cond == 'used' ? sellerC.text.trim() : '',
      'seller_cnic': cond == 'used' ? cnicC.text.trim() : '',
      'seller_phone': cond == 'used' ? sellerPhoneC.text.trim() : '',
      'notes': notesC.text.trim(),
    };
    if (editing) {
      await AppDb.update('phones', data, widget.phone!['id'] as int);
    } else {
      data['purchase_date'] = nowStamp();
      data['status'] = 'in_stock';
      await AppDb.insert('phones', data);
    }
    if (!mounted) return;
    if (!editing && keepAdding) {
      // Same model, next unit: keep model/rates, clear IMEIs.
      imei1C.clear();
      imei2C.clear();
      toast(context, 'Save ho gaya. Agla IMEI likhein');
      return;
    }
    toast(context, 'Save ho gaya');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Mobile Edit' : 'Mobile Khareed')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FormWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                      value: 'new',
                      label: Text('Naya (Supplier se)'),
                      icon: Icon(Icons.new_releases)),
                  ButtonSegment(
                      value: 'used',
                      label: Text('Purana (Customer se)'),
                      icon: Icon(Icons.recycling)),
                ],
                selected: {cond},
                onSelectionChanged: (s) => setState(() => cond = s.first),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: input(brandC, 'Company (Samsung, Vivo...)')),
                const SizedBox(width: 8),
                Expanded(child: input(modelC, 'Model *')),
              ]),
              Row(children: [
                Expanded(child: input(storageC, 'RAM/Storage (8/128)')),
                const SizedBox(width: 8),
                Expanded(child: input(colorC, 'Color')),
              ]),
              input(imei1C, 'IMEI 1 *', number: true),
              input(imei2C, 'IMEI 2', number: true),
              Row(children: [
                Expanded(child: input(costC, 'Khareed rate', number: true)),
                const SizedBox(width: 8),
                Expanded(child: input(priceC, 'Sale rate', number: true)),
              ]),
              if (cond == 'new') input(supplierC, 'Supplier / Dealer'),
              if (cond == 'used') ...[
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Bechne wale ki maloomat',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                input(sellerC, 'Naam *'),
                Row(children: [
                  Expanded(child: input(cnicC, 'CNIC', number: true)),
                  const SizedBox(width: 8),
                  Expanded(child: input(sellerPhoneC, 'Mobile no', number: true)),
                ]),
              ],
              input(notesC, 'Notes (box, charger, condition...)', lines: 2),
              if (!editing)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: keepAdding,
                  onChanged: (v) => setState(() => keepAdding = v ?? false),
                  title: const Text('Isi model ke aur piece add karne hain'),
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= DETAIL =======================
class PhoneDetailScreen extends StatefulWidget {
  const PhoneDetailScreen({super.key, required this.id});
  final int id;

  @override
  State<PhoneDetailScreen> createState() => _PhoneDetailScreenState();
}

class _PhoneDetailScreenState extends State<PhoneDetailScreen> {
  Map<String, Object?>? m;
  Map<String, Object?>? sale;
  Map<String, Object?>? saleItem;
  List<Map<String, Object?>> history = [];
  List<Map<String, Object?>> repairs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await AppDb.row('SELECT * FROM phones WHERE id=?', [widget.id]);
    if (p == null) {
      if (mounted) Navigator.pop(context);
      return;
    }
    Map<String, Object?>? s, si;
    if (p['sale_id'] != null) {
      s = await AppDb.row('SELECT * FROM sales WHERE id=?', [p['sale_id']]);
      si = await AppDb.row(
          "SELECT * FROM sale_items WHERE sale_id=? AND type='phone' AND ref_id=?",
          [p['sale_id'], p['id']]);
    }
    final imei = asStr(p['imei1']);
    final h = await AppDb.query(
        'SELECT * FROM phones WHERE id != ? AND (imei1=? OR imei2=?) ORDER BY id DESC',
        [p['id'], imei, imei]);
    final r = await AppDb.query(
        'SELECT * FROM repairs WHERE imei=? OR imei=? ORDER BY id DESC',
        [imei, asStr(p['imei2']).isEmpty ? '-' : p['imei2']]);
    if (!mounted) return;
    setState(() {
      m = p;
      sale = s;
      saleItem = si;
      history = h;
      repairs = r;
    });
  }

  String _warrantyText() {
    if (sale == null || saleItem == null) return '';
    final days = asNum(saleItem!['warranty_days']).toInt();
    if (days <= 0) return 'Koi warranty nahi';
    final soldOn = DateTime.tryParse(asStr(sale!['date']));
    if (soldOn == null) return '$days din';
    final end = soldOn.add(Duration(days: days));
    final left = end.difference(DateTime.now()).inDays;
    return left >= 0
        ? '$days din — ${showDay(end)} tak ($left din baqi)'
        : '$days din — khatam (${showDay(end)})';
  }

  Future<void> _delete() async {
    final ok = await confirm(
        context, 'Delete', 'Yeh mobile stock se hamesha ke liye hata dein?',
        yes: 'Delete');
    if (!ok) return;
    await AppDb.delete('phones', widget.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = m;
    if (p == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final inStock = p['status'] == 'in_stock';
    final used = p['cond'] == 'used';
    return Scaffold(
      appBar: AppBar(
        title: Text(phoneTitle(p)),
        actions: [
          if (inStock)
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit),
              onPressed: () async {
                await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => PhoneFormScreen(phone: p)));
                _load();
              },
            ),
          if (inStock)
            IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete),
                onPressed: _delete),
        ],
      ),
      floatingActionButton: inStock
          ? FloatingActionButton.extended(
              onPressed: () async {
                await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => SaleScreen(initialPhone: p)));
                _load();
              },
              icon: const Icon(Icons.point_of_sale),
              label: const Text('Sell karein'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FormWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          phoneStatusChip(p['status']),
                          const SizedBox(width: 8),
                          StatusChip(used ? 'Purana' : 'Naya',
                              used ? Colors.orange : Colors.blue),
                        ]),
                        const SizedBox(height: 8),
                        InfoRow('IMEI 1', asStr(p['imei1']), bold: true),
                        InfoRow('IMEI 2', asStr(p['imei2'])),
                        InfoRow('Khareed rate', rs(p['cost'])),
                        InfoRow('Sale rate', rs(p['price'])),
                        InfoRow('Khareed date', showDate(p['purchase_date'])),
                        InfoRow('Supplier', asStr(p['supplier'])),
                        InfoRow('Bechne wala', asStr(p['seller_name'])),
                        InfoRow('CNIC', asStr(p['seller_cnic'])),
                        InfoRow('Us ka mobile', asStr(p['seller_phone'])),
                        InfoRow('Notes', asStr(p['notes'])),
                      ],
                    ),
                  ),
                ),
                if (sale != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Sale',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          InfoRow('Bill no', '#${sale!['id']}'),
                          InfoRow('Date', showDate(sale!['date'])),
                          InfoRow('Customer', asStr(sale!['customer_name'])),
                          InfoRow('Customer mobile',
                              asStr(sale!['customer_phone'])),
                          InfoRow('Bika', rs(saleItem?['price'])),
                          InfoRow('Warranty', _warrantyText(), bold: true),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => SaleDetailScreen(
                                          id: sale!['id'] as int))),
                              child: const Text('Bill dekhein'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (history.isNotEmpty || repairs.isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Is IMEI ki purani history',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          for (final h in history)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.history),
                              title: Text(
                                  '${h['cond'] == 'used' ? 'Customer' : 'Supplier'} se khareeda — ${showDate(h['purchase_date'])}'),
                              subtitle: Text(
                                  '${asStr(h['seller_name']).isNotEmpty ? asStr(h['seller_name']) : asStr(h['supplier'])}  •  ${rs(h['cost'])}'),
                              trailing: phoneStatusChip(h['status']),
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          PhoneDetailScreen(id: h['id'] as int))),
                            ),
                          for (final r in repairs)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.build),
                              title: Text(
                                  'Repair #${r['id']} — ${asStr(r['problem'])}'),
                              subtitle: Text(showDate(r['date'])),
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          RepairDetailScreen(id: r['id'] as int))),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
