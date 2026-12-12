import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import '../db.dart';
import '../utils.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final nameC = TextEditingController(text: AppSettings.value('shop_name'));
  final addressC = TextEditingController(text: AppSettings.address);
  final phoneC = TextEditingController(text: AppSettings.phone);
  final footerC = TextEditingController(text: AppSettings.value('footer'));
  final warrantyC =
      TextEditingController(text: AppSettings.value('warranty_days'));

  Future<void> _save() async {
    await AppSettings.save('shop_name', nameC.text.trim());
    await AppSettings.save('address', addressC.text.trim());
    await AppSettings.save('phone', phoneC.text.trim());
    await AppSettings.save('footer', footerC.text.trim());
    await AppSettings.save(
        'warranty_days', parseNum(warrantyC.text).toInt().toString());
    if (mounted) toast(context, 'Settings save ho gayin');
  }

  Future<void> _backup() async {
    try {
      final src = await AppDb.dbPath();
      await AppDb.close(); // flush everything to the file
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final name = 'HannaMobile_backup_$stamp.db';

      if (Platform.isAndroid || Platform.isIOS) {
        final bytes = await File(src).readAsBytes();
        final saved = await FilePicker.platform.saveFile(
          dialogTitle: 'Backup kahan save karein?',
          fileName: name,
          bytes: bytes,
        );
        if (saved != null && mounted) toast(context, 'Backup save ho gaya');
      } else {
        final dir = await FilePicker.platform
            .getDirectoryPath(dialogTitle: 'Backup kahan save karein?');
        if (dir == null) return;
        await File(src).copy(p.join(dir, name));
        if (mounted) toast(context, 'Backup save: ${p.join(dir, name)}');
      }
    } catch (e) {
      if (mounted) toast(context, 'Backup error: $e');
    }
  }

  Future<void> _restore() async {
    final res = await FilePicker.platform
        .pickFiles(dialogTitle: 'Backup file chunein', type: FileType.any);
    final path = res?.files.single.path;
    if (path == null) return;
    // Check it is really an SQLite file.
    final head = await File(path).openRead(0, 16).first;
    if (String.fromCharCodes(head).startsWith('SQLite format 3') == false) {
      if (mounted) toast(context, 'Yeh sahi backup file nahi');
      return;
    }
    if (!mounted) return;
    final ok = await confirm(context, 'Restore',
        'Abhi ka sara data is backup se badal jayega. Pakka?',
        yes: 'Restore');
    if (!ok) return;
    try {
      final dst = await AppDb.dbPath();
      await AppDb.close();
      await File(path).copy(dst);
      await AppSettings.load();
      if (!mounted) return;
      nameC.text = AppSettings.value('shop_name');
      addressC.text = AppSettings.address;
      phoneC.text = AppSettings.phone;
      footerC.text = AppSettings.value('footer');
      warrantyC.text = AppSettings.value('warranty_days');
      toast(context, 'Restore ho gaya');
    } catch (e) {
      if (mounted) toast(context, 'Restore error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FormWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Dukaan ki maloomat (receipt par aayegi)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              input(nameC, 'Dukaan ka naam', hint: 'e.g. Ali Mobile Zone'),
              input(addressC, 'Pata'),
              input(phoneC, 'Phone', number: true),
              input(footerC, 'Receipt ke neeche likha',
                  hint: 'Shukriya! Dobara tashreef laiye.'),
              input(warrantyC, 'Naye mobile ki default warranty (din)',
                  number: true, hint: '0'),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const Text('Backup',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const Text(
                  'Har roz backup lein. Mobile par WhatsApp/Google Drive par bhej dein, PC par USB mein rakhein.',
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _backup,
                icon: const Icon(Icons.backup),
                label: const Text('Backup banayein'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _restore,
                icon: const Icon(Icons.restore),
                label: const Text('Backup se restore'),
              ),
              const SizedBox(height: 32),
              const Center(
                child: Text(
                  'Hanna Mobile POS v1.0\nHanna Solutions — Bhikhi, Sheikhupura',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
