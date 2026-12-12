import 'package:flutter/material.dart';

import '../db.dart';
import '../print.dart';
import '../utils.dart';

Widget repairStatusChip(Object? status) {
  switch (status) {
    case 'pending':
      return const StatusChip('Pending', Colors.orange);
    case 'ready':
      return const StatusChip('Ready', Colors.green);
    case 'delivered':
      return const StatusChip('Delivered', Colors.blueGrey);
    default:
      return StatusChip(asStr(status), Colors.grey);
  }
}

// ======================= LIST =======================
class RepairsScreen extends StatefulWidget {
  const RepairsScreen({super.key});

  @override
  State<RepairsScreen> createState() => _RepairsScreenState();
}

class _RepairsScreenState extends State<RepairsScreen>
    with SingleTickerProviderStateMixin {
  static const tabs = ['pending', 'ready', 'delivered', 'all'];
  late final TabController tc = TabController(length: tabs.length, vsync: this);
  final searchC = TextEditingController();
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    tc.addListener(() {
      if (!tc.indexIsChanging) _load();
    });
    _load();
  }

  @override
  void dispose() {
    tc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final status = tabs[tc.index];
    final where = <String>[];
    final args = <Object?>[];
    if (status != 'all') {
      where.add('status=?');
      args.add(status);
    }
    final q = searchC.text.trim();
    if (q.isNotEmpty) {
      where.add('(customer_name LIKE ? OR customer_phone LIKE ? OR imei LIKE ? '
          'OR device LIKE ? OR CAST(id AS TEXT)=?)');
      args.addAll(['%$q%', '%$q%', '%$q%', '%$q%', q]);
    }
    final r = await AppDb.query(
        'SELECT * FROM repairs ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
        'ORDER BY id DESC LIMIT 500',
        args);
    if (!mounted) return;
    setState(() => rows = r);
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Repairing'),
        bottom: TabBar(
          controller: tc,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Ready'),
            Tab(text: 'Delivered'),
            Tab(text: 'Sab'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(const RepairFormScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Naya Job'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: searchC,
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Job no, naam, mobile no, IMEI'),
              onChanged: (_) => _load(),
            ),
          ),
          Expanded(
            child: rows.isEmpty
                ? const EmptyView('Koi job nahi')
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final r = rows[i];
                      return ListTile(
                        leading: CircleAvatar(child: Text('${r['id']}')),
                        title: Text(
                            '${asStr(r['customer_name'])} — ${asStr(r['device'])}'),
                        subtitle: Text(
                            '${asStr(r['problem'])}\n${showDate(r['date'])}${asStr(r['technician']).isEmpty ? '' : '  •  ${asStr(r['technician'])}'}'),
                        isThreeLine: true,
                        trailing: repairStatusChip(r['status']),
                        onTap: () =>
                            _open(RepairDetailScreen(id: r['id'] as int)),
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
class RepairFormScreen extends StatefulWidget {
  const RepairFormScreen({super.key, this.repair});
  final Map<String, Object?>? repair;

  @override
  State<RepairFormScreen> createState() => _RepairFormScreenState();
}

class _RepairFormScreenState extends State<RepairFormScreen> {
  final nameC = TextEditingController();
  final phoneC = TextEditingController();
  final deviceC = TextEditingController();
  final imeiC = TextEditingController();
  final problemC = TextEditingController();
  final techC = TextEditingController();
  final estimateC = TextEditingController();
  final advanceC = TextEditingController();
  final notesC = TextEditingController();

  bool get editing => widget.repair != null;

  @override
  void initState() {
    super.initState();
    final r = widget.repair;
    if (r != null) {
      nameC.text = asStr(r['customer_name']);
      phoneC.text = asStr(r['customer_phone']);
      deviceC.text = asStr(r['device']);
      imeiC.text = asStr(r['imei']);
      problemC.text = asStr(r['problem']);
      techC.text = asStr(r['technician']);
      estimateC.text = numText(r['estimate']);
      advanceC.text = numText(r['advance']);
      notesC.text = asStr(r['notes']);
    }
  }

  Future<void> _save() async {
    if (nameC.text.trim().isEmpty || deviceC.text.trim().isEmpty) {
      toast(context, 'Customer naam aur device zaroori hain');
      return;
    }
    final data = <String, Object?>{
      'customer_name': nameC.text.trim(),
      'customer_phone': phoneC.text.trim(),
      'device': deviceC.text.trim(),
      'imei': imeiC.text.trim(),
      'problem': problemC.text.trim(),
      'technician': techC.text.trim(),
      'estimate': parseNum(estimateC.text),
      'advance': parseNum(advanceC.text),
      'notes': notesC.text.trim(),
    };
    int id;
    if (editing) {
      id = widget.repair!['id'] as int;
      await AppDb.update('repairs', data, id);
    } else {
      data['date'] = nowStamp();
      data['status'] = 'pending';
      id = await AppDb.insert('repairs', data);
    }
    if (!mounted) return;
    if (!editing) {
      final p = await confirm(context, 'Job #$id save ho gaya',
          'Customer ke liye job slip print karein?',
          yes: 'Print');
      if (p) await printRepairSlip(id);
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Job Edit' : 'Naya Repair Job')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FormWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(child: input(nameC, 'Customer naam *', autofocus: !editing)),
                const SizedBox(width: 8),
                Expanded(child: input(phoneC, 'Mobile no', number: true)),
              ]),
              Row(children: [
                Expanded(child: input(deviceC, 'Device (e.g. Oppo A57) *')),
                const SizedBox(width: 8),
                Expanded(child: input(imeiC, 'IMEI', number: true)),
              ]),
              input(problemC, 'Masla (screen, charging jack, dead...)', lines: 2),
              input(techC, 'Technician'),
              Row(children: [
                Expanded(child: input(estimateC, 'Andaza charges', number: true)),
                const SizedBox(width: 8),
                Expanded(child: input(advanceC, 'Advance liya', number: true)),
              ]),
              input(notesC, 'Notes (SIM, cover, password...)', lines: 2),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Padding(
                    padding: EdgeInsets.all(12), child: Text('Save')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= DETAIL =======================
class RepairDetailScreen extends StatefulWidget {
  const RepairDetailScreen({super.key, required this.id});
  final int id;

  @override
  State<RepairDetailScreen> createState() => _RepairDetailScreenState();
}

class _RepairDetailScreenState extends State<RepairDetailScreen> {
  Map<String, Object?>? r;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final x = await AppDb.row('SELECT * FROM repairs WHERE id=?', [widget.id]);
    if (!mounted) return;
    if (x == null) {
      Navigator.pop(context);
      return;
    }
    setState(() => r = x);
  }

  Future<void> _setStatus(String s) async {
    await AppDb.update('repairs', {'status': s}, widget.id);
    _load();
  }

  Future<void> _deliver() async {
    final x = r!;
    final chargeC = TextEditingController(text: numText(x['estimate']));
    final partsC = TextEditingController(text: numText(x['parts_cost']));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Deliver karein'),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            input(chargeC, 'Final charges (customer se)',
                number: true, autofocus: true),
            input(partsC, 'Parts ka kharcha (apna)', number: true),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Advance pehle liya: ${rs(x['advance'])}'),
            ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delivered')),
        ],
      ),
    );
    if (ok != true) return;
    await AppDb.update(
        'repairs',
        {
          'status': 'delivered',
          'final_charge': parseNum(chargeC.text),
          'parts_cost': parseNum(partsC.text),
          'delivered_date': nowStamp(),
        },
        widget.id);
    await _load();
    if (!mounted) return;
    final p = await confirm(context, 'Delivered', 'Delivery slip print karein?',
        yes: 'Print');
    if (p) await printRepairSlip(widget.id);
  }

  Future<void> _delete() async {
    final ok = await confirm(context, 'Delete', 'Yeh job delete karein?',
        yes: 'Delete');
    if (!ok) return;
    await AppDb.delete('repairs', widget.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final x = r;
    if (x == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final status = asStr(x['status']);
    final delivered = status == 'delivered';
    final charge = delivered ? asNum(x['final_charge']) : asNum(x['estimate']);
    return Scaffold(
      appBar: AppBar(
        title: Text('Job #${widget.id}'),
        actions: [
          IconButton(
              tooltip: 'Print',
              icon: const Icon(Icons.print),
              onPressed: () => printRepairSlip(widget.id)),
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit),
            onPressed: () async {
              await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => RepairFormScreen(repair: x)));
              _load();
            },
          ),
          IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete),
              onPressed: _delete),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FormWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                    alignment: Alignment.centerLeft,
                    child: repairStatusChip(status)),
                const SizedBox(height: 8),
                InfoRow('Customer', asStr(x['customer_name']), bold: true),
                InfoRow('Mobile no', asStr(x['customer_phone'])),
                InfoRow('Device', asStr(x['device'])),
                InfoRow('IMEI', asStr(x['imei'])),
                InfoRow('Masla', asStr(x['problem'])),
                InfoRow('Technician', asStr(x['technician'])),
                InfoRow('Aaya', showDate(x['date'])),
                InfoRow('Deliver hua',
                    x['delivered_date'] == null ? '' : showDate(x['delivered_date'])),
                InfoRow('Notes', asStr(x['notes'])),
                const Divider(),
                InfoRow(delivered ? 'Charges' : 'Andaza', rs(charge)),
                InfoRow('Advance', rs(x['advance'])),
                InfoRow('Baqi lena', rs(charge - asNum(x['advance'])), bold: true),
                if (delivered) InfoRow('Parts kharcha', rs(x['parts_cost'])),
                if (delivered)
                  InfoRow('Munafa', rs(charge - asNum(x['parts_cost'])),
                      bold: true),
                const SizedBox(height: 16),
                if (status == 'pending')
                  FilledButton.icon(
                    onPressed: () => _setStatus('ready'),
                    icon: const Icon(Icons.done),
                    label: const Text('Ready ho gaya'),
                  ),
                if (status == 'pending' || status == 'ready') ...[
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: _deliver,
                    icon: const Icon(Icons.handshake),
                    label: const Text('Customer ko deliver'),
                  ),
                ],
                if (delivered)
                  OutlinedButton(
                    onPressed: () => _setStatus('ready'),
                    child: const Text('Delivery wapis lein (galti se hua)'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
