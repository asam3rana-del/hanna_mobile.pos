import 'package:flutter/material.dart';

import '../db.dart';
import '../utils.dart';

class AccessoriesScreen extends StatefulWidget {
  const AccessoriesScreen({super.key});

  @override
  State<AccessoriesScreen> createState() => _AccessoriesScreenState();
}

class _AccessoriesScreenState extends State<AccessoriesScreen> {
  final searchC = TextEditingController();
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final q = searchC.text.trim();
    final r = q.isEmpty
        ? await AppDb.query('SELECT * FROM accessories ORDER BY name')
        : await AppDb.query(
            'SELECT * FROM accessories WHERE name LIKE ? OR category LIKE ? OR barcode=? ORDER BY name',
            ['%$q%', '%$q%', q]);
    if (!mounted) return;
    setState(() => rows = r);
  }

  Future<void> _edit([Map<String, Object?>? m]) async {
    final nameC = TextEditingController(text: asStr(m?['name']));
    final catC = TextEditingController(text: asStr(m?['category']));
    final barC = TextEditingController(text: asStr(m?['barcode']));
    final costC = TextEditingController(text: m == null ? '' : numText(m['cost']));
    final priceC =
        TextEditingController(text: m == null ? '' : numText(m['price']));
    final qtyC = TextEditingController(text: m == null ? '' : numText(m['qty']));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(m == null ? 'Nayi Accessory' : 'Accessory Edit'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                input(nameC, 'Naam * (e.g. Type-C Charger 25W)', autofocus: true),
                input(catC, 'Category (Charger, Cover, Handsfree...)'),
                input(barC, 'Barcode (optional)'),
                Row(children: [
                  Expanded(child: input(costC, 'Khareed', number: true)),
                  const SizedBox(width: 8),
                  Expanded(child: input(priceC, 'Sale', number: true)),
                ]),
                input(qtyC, 'Stock qty', number: true),
              ],
            ),
          ),
        ),
        actions: [
          if (m != null)
            TextButton(
              onPressed: () async {
                final yes = await confirm(c, 'Delete', 'Yeh accessory delete karein?');
                if (yes) {
                  await AppDb.delete('accessories', m['id'] as int);
                  if (c.mounted) Navigator.pop(c, true);
                }
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (nameC.text.trim().isEmpty) return;
              final data = {
                'name': nameC.text.trim(),
                'category': catC.text.trim(),
                'barcode': barC.text.trim(),
                'cost': parseNum(costC.text),
                'price': parseNum(priceC.text),
                'qty': parseNum(qtyC.text).toInt(),
              };
              if (m == null) {
                await AppDb.insert('accessories', data);
              } else {
                await AppDb.update('accessories', data, m['id'] as int);
              }
              if (c.mounted) Navigator.pop(c, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) _load();
  }

  Future<void> _addStock(Map<String, Object?> m) async {
    final qtyC = TextEditingController();
    final costC = TextEditingController(text: numText(m['cost']));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Stock add: ${asStr(m['name'])}'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            input(qtyC, 'Kitne piece aaye', number: true, autofocus: true),
            input(costC, 'Khareed rate (per piece)', number: true),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true), child: const Text('Add')),
        ],
      ),
    );
    if (ok != true) return;
    final add = parseNum(qtyC.text).toInt();
    if (add <= 0) return;
    await (await AppDb.db).rawUpdate(
        'UPDATE accessories SET qty = qty + ?, cost = ? WHERE id=?',
        [add, parseNum(costC.text), m['id']]);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final value =
        rows.fold<num>(0, (a, r) => a + asNum(r['cost']) * asNum(r['qty']));
    return Scaffold(
      appBar: AppBar(title: const Text('Accessories')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Nayi Item'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: searchC,
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Naam, category ya barcode'),
              onChanged: (_) => _load(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              Text('${rows.length} items'),
              const Spacer(),
              Text('Stock value: ${rs(value)}'),
            ]),
          ),
          const Divider(),
          Expanded(
            child: rows.isEmpty
                ? const EmptyView('Abhi koi accessory nahi. "Nayi Item" dabayein.')
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final m = rows[i];
                      final qty = asNum(m['qty']);
                      return ListTile(
                        title: Text(asStr(m['name'])),
                        subtitle: Text(
                            '${asStr(m['category'])}  •  Sale ${rs(m['price'])}'),
                        leading: CircleAvatar(
                          backgroundColor: qty <= 2
                              ? Colors.red.shade100
                              : Colors.teal.shade50,
                          child: Text(numText(qty)),
                        ),
                        trailing: IconButton(
                          tooltip: 'Stock add',
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () => _addStock(m),
                        ),
                        onTap: () => _edit(m),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
