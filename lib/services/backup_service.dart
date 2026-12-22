import 'dart:convert';
import '../data/db/app_database.dart';

class BackupService {
  final AppDatabase db;

  BackupService(this.db);

  Future<String> exportToJson() async {
    final products = await db.select(db.products).get();
    final purchases = await db.select(db.purchases).get();
    final purchaseItems = await db.select(db.purchaseItems).get();
    final sales = await db.select(db.sales).get();
    final saleItems = await db.select(db.saleItems).get();
    final returns = await db.select(db.returns).get();
    final returnItems = await db.select(db.returnItems).get();
    final settings = await db.select(db.shopSettings).get();

    final data = {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'products': products.map((e) => e.toJson()).toList(),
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

    await db.transaction(() async {
      await db.delete(db.returnItems).go();
      await db.delete(db.returns).go();
      await db.delete(db.saleItems).go();
      await db.delete(db.sales).go();
      await db.delete(db.purchaseItems).go();
      await db.delete(db.purchases).go();
      await db.delete(db.products).go();
      await db.delete(db.shopSettings).go();

      for (final item in (map['products'] as List<dynamic>? ?? [])) {
        await db.into(db.products).insert(
              Product.fromJson(item as Map<String, dynamic>),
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
