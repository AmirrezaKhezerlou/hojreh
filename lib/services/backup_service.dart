import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/db/app_database.dart';

class BackupService {
  final AppDatabase db;

  BackupService(this.db);

  Future<String> exportToJson() async {
    final categories = await db.select(db.categories).get();
    final products = await db.select(db.products).get();
    final customers = await db.select(db.customers).get();
    final ledger = await db.select(db.customerLedgerEntries).get();
    final reminders = await db.select(db.reminders).get();
    final purchases = await db.select(db.purchases).get();
    final purchaseItems = await db.select(db.purchaseItems).get();
    final sales = await db.select(db.sales).get();
    final saleItems = await db.select(db.saleItems).get();
    final returns = await db.select(db.returns).get();
    final returnItems = await db.select(db.returnItems).get();
    final settings = await db.select(db.shopSettings).get();

    // Embed compressed product images inside backup JSON
    final productImages = <String, String>{};
    for (final prod in products) {
      if (prod.imagePath.isNotEmpty) {
        final f = File(prod.imagePath);
        if (await f.exists()) {
          final bytes = await f.readAsBytes();
          productImages['${prod.id}'] = base64Encode(bytes);
        }
      }
    }

    final data = {
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories.map((e) => e.toJson()).toList(),
      'products': products.map((e) => e.toJson()).toList(),
      'productImages': productImages,
      'customers': customers.map((e) => e.toJson()).toList(),
      'customerLedgerEntries': ledger.map((e) => e.toJson()).toList(),
      'reminders': reminders.map((e) => e.toJson()).toList(),
      'purchases': purchases.map((e) => e.toJson()).toList(),
      'purchaseItems': purchaseItems.map((e) => e.toJson()).toList(),
      'sales': sales.map((e) => e.toJson()).toList(),
      'saleItems': saleItems.map((e) => e.toJson()).toList(),
      'returns': returns.map((e) => e.toJson()).toList(),
      'returnItems': returnItems.map((e) => e.toJson()).toList(),
      'settings': settings.map((e) => e.toJson()).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<void> importFromJson(String jsonString) async {
    final map = jsonDecode(jsonString) as Map<String, dynamic>;
    final productImages =
        (map['productImages'] as Map<String, dynamic>?) ?? const {};

    String? restoredImgDir;
    if (productImages.isNotEmpty) {
      try {
        final docs = await getApplicationDocumentsDirectory();
        final dir = Directory(p.join(docs.path, 'product_images'));
        if (!await dir.exists()) await dir.create(recursive: true);
        restoredImgDir = dir.path;
      } catch (_) {}
    }

    await db.transaction(() async {
      await db.delete(db.returnItems).go();
      await db.delete(db.returns).go();
      await db.delete(db.saleItems).go();
      await db.delete(db.sales).go();
      await db.delete(db.purchaseItems).go();
      await db.delete(db.purchases).go();
      await db.delete(db.customerLedgerEntries).go();
      await db.delete(db.customers).go();
      await db.delete(db.reminders).go();
      await db.delete(db.products).go();
      await db.delete(db.categories).go();
      await db.delete(db.shopSettings).go();

      for (final item in (map['categories'] as List<dynamic>? ?? [])) {
        await db.into(db.categories).insert(
              Category.fromJson(item as Map<String, dynamic>),
            );
      }
      for (final item in (map['products'] as List<dynamic>? ?? [])) {
        var prod = Product.fromJson(item as Map<String, dynamic>);
        final b64 = productImages['${prod.id}'] as String?;
        if (b64 != null && restoredImgDir != null) {
          final filePath = p.join(restoredImgDir, 'prod_${prod.id}.jpg');
          await File(filePath).writeAsBytes(base64Decode(b64));
          prod = prod.copyWith(imagePath: filePath);
        }
        await db.into(db.products).insert(prod);
      }
      for (final item in (map['customers'] as List<dynamic>? ?? [])) {
        await db.into(db.customers).insert(
              Customer.fromJson(item as Map<String, dynamic>),
            );
      }
      for (final item
          in (map['customerLedgerEntries'] as List<dynamic>? ?? [])) {
        await db.into(db.customerLedgerEntries).insert(
              CustomerLedgerEntry.fromJson(item as Map<String, dynamic>),
            );
      }
      for (final item in (map['reminders'] as List<dynamic>? ?? [])) {
        await db.into(db.reminders).insert(
              Reminder.fromJson(item as Map<String, dynamic>),
            );
      }
      for (final item in (map['purchases'] as List<dynamic>? ?? [])) {
        await db.into(db.purchases).insert(
              Purchase.fromJson(item as Map<String, dynamic>),
            );
      }
      for (final item in (map['purchaseItems'] as List<dynamic>? ?? [])) {
        await db.into(db.purchaseItems).insert(
              PurchaseItem.fromJson(item as Map<String, dynamic>),
            );
      }
      for (final item in (map['sales'] as List<dynamic>? ?? [])) {
        await db.into(db.sales).insert(
              Sale.fromJson(item as Map<String, dynamic>),
            );
      }
      for (final item in (map['saleItems'] as List<dynamic>? ?? [])) {
        await db.into(db.saleItems).insert(
              SaleItem.fromJson(item as Map<String, dynamic>),
            );
      }
      for (final item in (map['returns'] as List<dynamic>? ?? [])) {
        await db.into(db.returns).insert(
              Return.fromJson(item as Map<String, dynamic>),
            );
      }
      for (final item in (map['returnItems'] as List<dynamic>? ?? [])) {
        await db.into(db.returnItems).insert(
              ReturnItem.fromJson(item as Map<String, dynamic>),
            );
      }
      for (final item in (map['settings'] as List<dynamic>? ?? [])) {
        await db.into(db.shopSettings).insert(
              ShopSetting.fromJson(item as Map<String, dynamic>),
            );
      }
    });
  }
}
