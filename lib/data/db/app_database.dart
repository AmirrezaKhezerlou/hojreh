import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Products,
    Purchases,
    PurchaseItems,
    Sales,
    SaleItems,
    Returns,
    ReturnItems,
    ShopSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  AppDatabase.inMemory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await into(shopSettings).insert(
            ShopSettingsCompanion.insert(
              shopName: const Value('فروشگاه حجره'),
              nextSaleNumber: const Value(1001),
              nextPurchaseNumber: const Value(1001),
            ),
          );
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'hojreh.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
