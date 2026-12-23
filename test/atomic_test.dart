import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ah_developer_kiryana_store/db/app_database.dart';
import 'package:ah_developer_kiryana_store/models/mobile.dart';
import 'package:ah_developer_kiryana_store/db/wallet_repository.dart';
import 'package:ah_developer_kiryana_store/db/mobile_repository.dart';
import 'package:ah_developer_kiryana_store/services/session.dart';

/// Beech mein ghalti (light jana, app band, disk bhari): kuch bhi adhoora na bache. Ghalti asal database mein
/// TRIGGER se dali jati hai aur har table pehle / baad mein lafz ba lafz milai jati hai.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfiNoIsolate;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppDatabase.instance.close();
    await databaseFactory.setDatabasesPath((await Directory.systemTemp.createTemp('atomic_')).path);
    Session.username = 'malik';
    Session.role = 'admin';
  });

  tearDown(() {
    Session.username = null;
    Session.role = 'cashier';
  });

  Future<Map<String, String>> snapshot() async {
    final db = await AppDatabase.instance.database;
    final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name");
    return {for (final t in tables) '${t['name']}': '${await db.rawQuery('SELECT * FROM "${t['name']}" ORDER BY rowid')}'};
  }

  Future<void> failOn(String when) async => (await AppDatabase.instance.database)
      .execute("CREATE TEMP TRIGGER boom BEFORE INSERT ON $when BEGIN SELECT RAISE(ABORT, 'boom'); END");
  Future<void> heal() async => (await AppDatabase.instance.database).execute('DROP TRIGGER boom');

  test('mobile khareed: bill na ban sake to mobile bhi stock list mein nahi aata; wallet aur commission ek saath', () async {
    final m = MobileDraft(tag: const MobileTag(brand: 'Samsung', model: 'A15'), imei1: '356938035643809', cost: 30000, salePrice: 35000);
    final before = await snapshot();
    await failOn('purchase_items');
    await expectLater(MobileRepository.instance.buy(mobiles: [m], supplierName: 'Ali', amountPaid: 1000), throwsA(isA<DatabaseException>()));
    expect(await snapshot(), before);
    await heal();
    await MobileRepository.instance.buy(mobiles: [m], supplierName: 'Ali', amountPaid: 1000);
    expect((await MobileRepository.instance.units()).single.inStock, isTrue);

    final cash = await snapshot();
    await failOn("cash_transactions WHEN NEW.reason LIKE 'Income:%'");
    Future<void> send() => WalletRepository.instance.record(service: WalletService.jazzcash, action: WalletAction.send, amount: 5000, commission: 50);
    await expectLater(send(), throwsA(isA<DatabaseException>()));
    expect(await snapshot(), cash);
    await heal();
    await send();
    expect((await WalletRepository.instance.day(DateTime.now())).entries.length, 2);
  });
}
