import 'package:flutter/material.dart';

import '../db.dart';
import '../print.dart';
import '../utils.dart';
import 'phones.dart';

class CartItem {
  CartItem({
    required this.type,
    required this.refId,
    required this.name,
    this.imei,
    this.qty = 1,
    required this.cost,
    required this.price,
    this.warrantyDays = 0,
    this.maxQty = 1,
  });

  final String type; // 'phone' or 'accessory'
  final int refId;
  final String name;
  final String? imei;
  int qty;
  num cost;
  num price;
  int warrantyDays;
  int maxQty;

  num get total => price * qty;
}

class SaleScreen extends StatefulWidget {
  const SaleScreen({super.key, this.initialPhone});
  final Map<String, Object?>? initialPhone;

  @override
  State<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends State<SaleScreen> {
  final searchC = TextEditingController();
  final searchFocus = FocusNode();
  List<Map<String, Object?>> results = [];
  final cart = <CartItem>[];
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialPhone;
    if (p != null) _addPhone(p);
  }

  num get subtotal => cart.fold<num>(0, (a, b) => a + b.total);

  Future<void> _search(String q) async {
    q = q.trim();
    if (q.length < 2) {
      setState(() => results = []);
      return;
    }
    final like = '%$q%';
    final ph = await AppDb.query(
        "SELECT 'phone' AS kind, * FROM phones WHERE status='in_stock' AND "
        '(imei1 LIKE ? OR imei2 LIKE ? OR model LIKE ? OR brand LIKE ?) LIMIT 30',
        [like, like, like, like]);
    final ac = await AppDb.query(
        "SELECT 'acc' AS kind, * FROM accessories WHERE qty > 0 AND "
        '(name LIKE ? OR category LIKE ? OR barcode=?) LIMIT 30',
        [like, like, q]);
    if (!mounted) return;
    setState(() => results = [...ph, ...ac]);
  }

  /// Enter key / scanner: exact IMEI or barcode is added at once.
  Future<void> _submit(String q) async {
    q = q.trim();
    if (q.isEmpty) return;
    final p = await AppDb.row(
        "SELECT * FROM phones WHERE status='in_stock' AND (imei1=? OR imei2=?)",
        [q, q]);
    if (p != null) {
      _addPhone(p);
      return;
    }
    final a = await AppDb.row(
        "SELECT * FROM accessories WHERE barcode=? AND barcode != '' AND qty > 0",
        [q]);
    if (a != null) {
      _addAcc(a);
      return;
    }
    if (results.length == 1) {
      _addResult(results.first);
    } else {
      await _search(q);
      if (results.isEmpty && mounted) {
        toast(context, 'Stock mein nahi mila (ya pehle bik chuka hai)');
      }
    }
  }

  void _addResult(Map<String, Object?> r) =>
      r['kind'] == 'phone' ? _addPhone(r) : _addAcc(r);

  void _afterAdd() {
    searchC.clear();
    results = [];
    searchFocus.requestFocus();
  }

  void _addPhone(Map<String, Object?> m) {
    final id = m['id'] as int;
    if (cart.any((c) => c.type == 'phone' && c.refId == id)) {
      toast(context, 'Yeh mobile pehle se bill mein hai');
      return;
    }
    setState(() {
      cart.add(CartItem(
        type: 'phone',
        refId: id,
        name: phoneTitle(m),
        imei: asStr(m['imei1']),
        cost: asNum(m['cost']),
        price: asNum(m['price']),
        warrantyDays: AppSettings.warrantyDays,
      ));
      _afterAdd();
    });
  }

  void _addAcc(Map<String, Object?> m) {
    final id = m['id'] as int;
    final stock = asNum(m['qty']).toInt();
    setState(() {
      final idx = cart.indexWhere((c) => c.type == 'accessory' && c.refId == id);
      if (idx >= 0) {
        final it = cart[idx];
        if (it.qty < it.maxQty) {
          it.qty++;
        } else {
          toast(context, 'Stock mein sirf $stock hain');
        }
      } else {
        cart.add(CartItem(
          type: 'accessory',
          refId: id,
          name: asStr(m['name']),
          cost: asNum(m['cost']),
          price: asNum(m['price']),
          maxQty: stock,
        ));
      }
      _afterAdd();
    });
  }

  Future<void> _editItem(CartItem it) async {
    final priceC = TextEditingController(text: numText(it.price));
    final qtyC = TextEditingController(text: '${it.qty}');
    final warC = TextEditingController(text: '${it.warrantyDays}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(it.name),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            input(priceC, 'Rate', number: true, autofocus: true),
            if (it.type == 'accessory')
              input(qtyC, 'Qty (stock: ${it.maxQty})', number: true),
            if (it.type == 'phone')
              input(warC, 'Warranty (din)', number: true),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Khareed: ${rs(it.cost)}',
                  style: const TextStyle(color: Colors.grey)),
            ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      it.price = parseNum(priceC.text);
      if (it.type == 'accessory') {
        final q = parseNum(qtyC.text).toInt();
        it.qty = q < 1 ? 1 : (q > it.maxQty ? it.maxQty : q);
      } else {
        it.warrantyDays = parseNum(warC.text).toInt();
      }
    });
  }

  Future<void> _checkout() async {
    if (cart.isEmpty) {
      toast(context, 'Bill khali hai');
      return;
    }
    final nameC = TextEditingController();
    final phoneC = TextEditingController();
    final discC = TextEditingController();
    final paidC = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, setD) {
        final total = subtotal - parseNum(discC.text);
        final paid = paidC.text.trim().isEmpty ? total : parseNum(paidC.text);
        return AlertDialog(
          title: Text('Total: ${rs(total)}'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                input(nameC, 'Customer naam', autofocus: true),
                input(phoneC, 'Customer mobile', number: true),
                input(discC, 'Discount', number: true,
                    onChanged: (_) => setD(() {})),
                input(paidC, 'Wusool (khali = poora)', number: true,
                    onChanged: (_) => setD(() {})),
                if (paid != total)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      paid > total
                          ? 'Wapis dena: ${rs(paid - total)}'
                          : 'Baqi: ${rs(total - paid)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Wapis')),
            FilledButton.icon(
              onPressed: total < 0 ? null : () => Navigator.pop(c, true),
              icon: const Icon(Icons.check),
              label: const Text('Sale Save'),
            ),
          ],
        );
      }),
    );
    if (result != true) return;

    final discount = parseNum(discC.text);
    final total = subtotal - discount;
    final paidRaw = paidC.text.trim();
    final paid = paidRaw.isEmpty ? total : parseNum(paidRaw);
    final itemProfit =
        cart.fold<num>(0, (a, b) => a + (b.price - b.cost) * b.qty);

    setState(() => saving = true);
    try {
      final id = await AppDb.saveSale(
        {
          'date': nowStamp(),
          'customer_name': nameC.text.trim(),
          'customer_phone': phoneC.text.trim(),
          'subtotal': subtotal,
          'discount': discount,
          'total': total,
          'paid': paid > total ? total : paid,
          'profit': itemProfit - discount,
        },
        [
          for (final it in cart)
            {
              'type': it.type,
              'ref_id': it.refId,
              'name': it.name,
              'imei': it.imei ?? '',
              'qty': it.qty,
              'cost': it.cost,
              'price': it.price,
              'warranty_days': it.warrantyDays,
            }
        ],
      );
      if (!mounted) return;
      setState(() {
        cart.clear();
        saving = false;
      });
      final doPrint = await confirm(
          context, 'Sale save ho gayi (Bill #$id)', 'Receipt print karein?',
          yes: 'Print');
      if (doPrint) await printSaleReceipt(id);
      if (widget.initialPhone != null && mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      toast(context, 'Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nayi Sale')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: searchC,
              focusNode: searchFocus,
              autofocus: widget.initialPhone == null,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.qr_code_scanner),
                hintText: 'IMEI / barcode scan karein ya model, item ka naam',
              ),
              onChanged: _search,
              onSubmitted: _submit,
            ),
          ),
          if (results.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: Card(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: results.length,
                  itemBuilder: (_, i) {
                    final r = results[i];
                    final isPhone = r['kind'] == 'phone';
                    return ListTile(
                      dense: true,
                      leading: Icon(isPhone ? Icons.phone_android : Icons.headphones),
                      title: Text(isPhone ? phoneTitle(r) : asStr(r['name'])),
                      subtitle: Text(isPhone
                          ? 'IMEI ${asStr(r['imei1'])}${r['cond'] == 'used' ? '  •  Purana' : ''}'
                          : 'Stock: ${numText(r['qty'])}'),
                      trailing: Text(rs(r['price'])),
                      onTap: () => _addResult(r),
                    );
                  },
                ),
              ),
            ),
          Expanded(
            child: cart.isEmpty
                ? const EmptyView('IMEI ya item search karke bill mein daalein')
                : ListView.separated(
                    itemCount: cart.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final it = cart[i];
                      final isPhone = it.type == 'phone';
                      return ListTile(
                        leading: Icon(isPhone ? Icons.phone_android : Icons.headphones),
                        title: Text(it.name),
                        subtitle: Text(isPhone
                            ? 'IMEI ${it.imei}  •  Warranty ${it.warrantyDays} din'
                            : '${it.qty} x ${rs(it.price)}'),
                        onTap: () => _editItem(it),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!isPhone)
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () => setState(() {
                                  if (it.qty > 1) {
                                    it.qty--;
                                  } else {
                                    cart.removeAt(i);
                                  }
                                }),
                              ),
                            Text(rs(it.total),
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () => setState(() => cart.removeAt(i)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${cart.length} items'),
                        Text(rs(subtotal),
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: saving ? null : _checkout,
                    icon: const Icon(Icons.shopping_cart_checkout),
                    label: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                      child: Text('Checkout'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
