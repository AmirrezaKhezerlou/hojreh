import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Categories,
    Products,
    Customers,
    CustomerLedgerEntries,
    Reminders,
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await into(categories).insert(
            CategoriesCompanion.insert(name: 'عمومی'),
            mode: InsertMode.insertOrIgnore,
          );
          await into(shopSettings).insert(
            ShopSettingsCompanion.insert(
              shopName: const Value('فروشگاه حجره'),
              nextSaleNumber: const Value(1001),
              nextPurchaseNumber: const Value(1001),
            ),
          );
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(categories);
            await m.createTable(customers);
            await m.createTable(customerLedgerEntries);
            await m.createTable(reminders);
            await m.addColumn(products, products.imagePath);
            await m.addColumn(sales, sales.customerId);
            await m.addColumn(sales, sales.paidAmount);
            await m.addColumn(sales, sales.dueDate);

            // Seed default category and migrate existing distinct product categories
            await into(categories).insert(
              CategoriesCompanion.insert(name: 'عمومی'),
              mode: InsertMode.insertOrIgnore,
            );
            final existingProducts = await select(products).get();
            for (final prod in existingProducts) {
              final catName = prod.category.trim();
              if (catName.isNotEmpty) {
                await into(categories).insert(
                  CategoriesCompanion.insert(name: catName),
                  mode: InsertMode.insertOrIgnore,
                );
              }
            }
          }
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
