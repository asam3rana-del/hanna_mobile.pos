import 'package:flutter/material.dart';

import '../db.dart';
import '../utils.dart';

const cashTypes = ['JazzCash', 'Easypaisa', 'Load', 'Bank', 'Kharcha'];

/// JazzCash / Easypaisa / Load entries and daily shop expenses.
class CashScreen extends StatefulWidget {
  const CashScreen({super.key});

  @override
  State<CashScreen> createState() => _CashScreenState();
}

class _CashScreenState extends State<CashScreen> {
  DateTime day = DateTime.now();
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await AppDb.query(
        'SELECT * FROM cash_entries WHERE substr(date,1,10)=? ORDER BY id DESC',
        [ymd(day)]);
    if (!mounted) return;
    setState(() => rows = r);
  }

  Future<void> _pickDay() async {
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDate: day,
    );
    if (d != null) {
      setState(() => day = d);
      _load();
    }
  }

  Future<void> _add([Map<String, Object?>? m]) async {
    String type = m == null ? 'JazzCash' : asStr(m['type']);
    String dir = m == null ? 'in' : asStr(m['direction']);
    final amountC = TextEditingController(text: m == null ? '' : numText(m['amount']));
    final comC = TextEditingController(text: m == null ? '' : numText(m['commission']));
    final noteC = TextEditingController(text: asStr(m?['note']));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, setD) {
        final expense = type == 'Kharcha';
        return AlertDialog(
          title: Text(m == null ? 'Nayi Entry' : 'Entry Edit'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Wrap(
                  spacing: 6,
                  children: [
                    for (final t in cashTypes)
                      ChoiceChip(
                        label: Text(t),
                        selected: type == t,
                        onSelected: (_) => setD(() {
                          type = t;
                          if (t == 'Kharcha') dir = 'out';
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (!expense)
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                          value: 'in', label: Text('Cash aaya (deposit/load)')),
                      ButtonSegment(
                          value: 'out', label: Text('Cash diya (withdraw)')),
                    ],
                    selected: {dir},
                    onSelectionChanged: (s) => setD(() => dir = s.first),
                  ),
                input(amountC, 'Raqam', number: true, autofocus: true),
                if (!expense) input(comC, 'Commission / munafa', number: true),
                input(noteC, expense ? 'Kharcha kis cheez ka' : 'Note (number, naam)'),
              ]),
            ),
          ),
          actions: [
            if (m != null)
              TextButton(
                onPressed: () async {
                  await AppDb.delete('cash_entries', m['id'] as int);
                  if (c.mounted) Navigator.pop(c, true);
                },
                child: const Text('Delete', style: TextStyle(color: Colors.red)),
              ),
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Save')),
          ],
        );
      }),
    );
    if (ok != true) return;
    if (parseNum(amountC.text) <= 0) {
      _load();
      return;
    }
    final data = <String, Object?>{
      'type': type,
      'direction': type == 'Kharcha' ? 'out' : dir,
      'amount': parseNum(amountC.text),
      'commission': type == 'Kharcha' ? 0 : parseNum(comC.text),
      'note': noteC.text.trim(),
    };
    if (m == null) {
      final isToday = ymd(day) == todayYmd();
      data['date'] = isToday ? nowStamp() : '${ymd(day)} 12:00';
      await AppDb.insert('cash_entries', data);
    } else {
      await AppDb.update('cash_entries', data, m['id'] as int);
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final summary = <String, List<num>>{}; // type -> [in, out, commission]
    for (final r in rows) {
      final s = summary.putIfAbsent(asStr(r['type']), () => [0, 0, 0]);
      if (r['direction'] == 'in') {
        s[0] += asNum(r['amount']);
      } else {
        s[1] += asNum(r['amount']);
      }
      s[2] += asNum(r['commission']);
    }
    final totalCom = rows.fold<num>(0, (a, r) => a + asNum(r['commission']));

    return Scaffold(
      appBar: AppBar(
        title: const Text('JazzCash / Load / Kharcha'),
        actions: [
          TextButton.icon(
            onPressed: _pickDay,
            icon: const Icon(Icons.calendar_today, color: Colors.white),
            label: Text(showDay(day), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(),
        icon: const Icon(Icons.add),
        label: const Text('Entry'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Aaj ka commission: ${rs(totalCom)}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  if (summary.isEmpty) const Text('Koi entry nahi'),
                  for (final e in summary.entries)
                    Text(e.key == 'Kharcha'
                        ? 'Kharcha: ${rs(e.value[1])}'
                        : '${e.key}: aaya ${rs(e.value[0])}  •  diya ${rs(e.value[1])}  •  comm ${rs(e.value[2])}'),
                ],
              ),
            ),
          ),
          for (final r in rows)
            Card(
              child: ListTile(
                leading: Icon(
                  r['direction'] == 'in' ? Icons.south_west : Icons.north_east,
                  color: r['direction'] == 'in' ? Colors.green : Colors.red,
                ),
                title: Text('${asStr(r['type'])} — ${rs(r['amount'])}'),
                subtitle: Text(
                    '${asStr(r['note'])}${asStr(r['note']).isEmpty ? '' : '  •  '}${showDate(r['date'])}'),
                trailing: asNum(r['commission']) > 0
                    ? Text('+${rs(r['commission'])}',
                        style: const TextStyle(color: Colors.green))
                    : null,
                onTap: () => _add(r),
              ),
            ),
        ],
      ),
    );
  }
}
