import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

/// Local SQLite database (works offline on Android and Windows).
class AppDb {
  AppDb._();

  static Database? _db;
  static const int schemaVersion = 1;

  static Future<void> initFactory() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      ffi.sqfliteFfiInit();
      databaseFactory = ffi.databaseFactoryFfi;
    }
  }

  static Future<String> dbPath() async {
    final dir = await getApplicationSupportDirectory();
    return p.join(dir.path, 'hanna_mobile.db');
  }

  static Future<Database> get db async => _db ??= await _open();

  static Future<Database> _open() async {
    final path = await dbPath();
    return openDatabase(
      path,
      version: schemaVersion,
      onCreate: _create,
    );
  }

  static Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  static Future<void> _create(Database d, int v) async {
    final b = d.batch();
    b.execute('CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT)');
    b.execute('''
      CREATE TABLE phones(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        brand TEXT,
        model TEXT NOT NULL,
        storage TEXT,
        color TEXT,
        imei1 TEXT NOT NULL,
        imei2 TEXT,
        cond TEXT NOT NULL DEFAULT 'new',
        cost REAL NOT NULL DEFAULT 0,
        price REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'in_stock',
        supplier TEXT,
        seller_name TEXT,
        seller_cnic TEXT,
        seller_phone TEXT,
        purchase_date TEXT NOT NULL,
        sale_id INTEGER,
        notes TEXT
      )''');
    b.execute('CREATE INDEX idx_phones_imei1 ON phones(imei1)');
    b.execute('CREATE INDEX idx_phones_imei2 ON phones(imei2)');
    b.execute('CREATE INDEX idx_phones_status ON phones(status)');
    b.execute('''
      CREATE TABLE accessories(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        barcode TEXT,
        category TEXT,
        cost REAL NOT NULL DEFAULT 0,
        price REAL NOT NULL DEFAULT 0,
        qty INTEGER NOT NULL DEFAULT 0
      )''');
    b.execute('''
      CREATE TABLE sales(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        customer_name TEXT,
        customer_phone TEXT,
        subtotal REAL NOT NULL DEFAULT 0,
        discount REAL NOT NULL DEFAULT 0,
        total REAL NOT NULL DEFAULT 0,
        paid REAL NOT NULL DEFAULT 0,
        profit REAL NOT NULL DEFAULT 0
      )''');
    b.execute('''
      CREATE TABLE sale_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        ref_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        imei TEXT,
        qty INTEGER NOT NULL DEFAULT 1,
        cost REAL NOT NULL DEFAULT 0,
        price REAL NOT NULL DEFAULT 0,
        warranty_days INTEGER NOT NULL DEFAULT 0
      )''');
    b.execute('CREATE INDEX idx_sale_items_sale ON sale_items(sale_id)');
    b.execute('''
      CREATE TABLE repairs(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        customer_phone TEXT,
        device TEXT NOT NULL,
        imei TEXT,
        problem TEXT,
        technician TEXT,
        estimate REAL NOT NULL DEFAULT 0,
        advance REAL NOT NULL DEFAULT 0,
        parts_cost REAL NOT NULL DEFAULT 0,
        final_charge REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'pending',
        delivered_date TEXT,
        notes TEXT
      )''');
    b.execute('''
      CREATE TABLE cash_entries(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        direction TEXT NOT NULL DEFAULT 'in',
        amount REAL NOT NULL DEFAULT 0,
        commission REAL NOT NULL DEFAULT 0,
        note TEXT
      )''');
    await b.commit(noResult: true);
  }

  // ---------- generic helpers ----------
  static Future<List<Map<String, Object?>>> query(String sql,
          [List<Object?>? args]) async =>
      (await db).rawQuery(sql, args);

  static Future<Map<String, Object?>?> row(String sql,
      [List<Object?>? args]) async {
    final r = await query(sql, args);
    return r.isEmpty ? null : r.first;
  }

  static Future<num> scalar(String sql, [List<Object?>? args]) async {
    final r = await query(sql, args);
    if (r.isEmpty || r.first.isEmpty) return 0;
    return (r.first.values.first as num?) ?? 0;
  }

  static Future<int> insert(String table, Map<String, Object?> values) async =>
      (await db).insert(table, values);

  static Future<int> update(
          String table, Map<String, Object?> values, int id) async =>
      (await db).update(table, values, where: 'id=?', whereArgs: [id]);

  static Future<int> delete(String table, int id) async =>
      (await db).delete(table, where: 'id=?', whereArgs: [id]);

  // ---------- sale ----------
  static Future<int> saveSale(
      Map<String, Object?> sale, List<Map<String, Object?>> items) async {
    final d = await db;
    return d.transaction((txn) async {
      final id = await txn.insert('sales', sale);
      for (final it in items) {
        await txn.insert('sale_items', {...it, 'sale_id': id});
        if (it['type'] == 'phone') {
          await txn.update('phones', {'status': 'sold', 'sale_id': id},
              where: 'id=?', whereArgs: [it['ref_id']]);
        } else {
          await txn.rawUpdate('UPDATE accessories SET qty = qty - ? WHERE id=?',
              [it['qty'], it['ref_id']]);
        }
      }
      return id;
    });
  }

  /// Cancels a sale: phones go back to stock, accessory qty is restored.
  static Future<void> returnSale(int saleId) async {
    final d = await db;
    await d.transaction((txn) async {
      final items = await txn
          .query('sale_items', where: 'sale_id=?', whereArgs: [saleId]);
      for (final it in items) {
        if (it['type'] == 'phone') {
          await txn.update('phones', {'status': 'in_stock', 'sale_id': null},
              where: 'id=?', whereArgs: [it['ref_id']]);
        } else {
          await txn.rawUpdate('UPDATE accessories SET qty = qty + ? WHERE id=?',
              [it['qty'], it['ref_id']]);
        }
      }
      await txn.delete('sale_items', where: 'sale_id=?', whereArgs: [saleId]);
      await txn.delete('sales', where: 'id=?', whereArgs: [saleId]);
    });
  }
}

/// Shop settings kept in the settings table.
class AppSettings {
  AppSettings._();
  static final Map<String, String> _v = {};

  static Future<void> load() async {
    final r = await AppDb.query('SELECT key, value FROM settings');
    _v.clear();
    for (final m in r) {
      _v[m['key'] as String] = (m['value'] as String?) ?? '';
    }
  }

  static String value(String key, [String def = '']) {
    final v = _v[key];
    return (v == null || v.isEmpty) ? def : v;
  }

  static Future<void> save(String key, String value) async {
    _v[key] = value;
    await (await AppDb.db).insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static String get shopName => value('shop_name', 'My Mobile Shop');
  static String get address => value('address');
  static String get phone => value('phone');
  static String get footer =>
      value('footer', 'Shukriya! Dobara tashreef laiye.');
  static int get warrantyDays => int.tryParse(value('warranty_days', '0')) ?? 0;
}
