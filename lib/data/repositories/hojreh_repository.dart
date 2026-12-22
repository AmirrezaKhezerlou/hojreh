import 'package:drift/drift.dart';
import '../db/app_database.dart';

class HojrehRepository {
  final AppDatabase db;

  HojrehRepository(this.db);

  // ---------- Products ----------

  Future<List<Product>> getAllProducts() {
    return (db.select(db.products)..orderBy([(t) => OrderingTerm.desc(t.id)]))
        .get();
  }

  Stream<List<Product>> watchAllProducts() {
    return (db.select(db.products)..orderBy([(t) => OrderingTerm.desc(t.id)]))
        .watch();
  }

  Future<Product?> getProductById(int id) {
    return (db.select(db.products)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insertProduct(ProductsCompanion entry) {
    return db.into(db.products).insert(entry);
  }

  Future<bool> updateProduct(Product product) {
    return db.update(db.products).replace(product);
  }

  Future<int> deleteProduct(int id) {
    return (db.delete(db.products)..where((t) => t.id.equals(id))).go();
  }

  // ---------- Settings ----------

  Future<ShopSetting> getSettings() async {
    final row = await (db.select(db.shopSettings)..limit(1)).getSingleOrNull();
    if (row != null) return row;
    final id = await db.into(db.shopSettings).insert(
          ShopSettingsCompanion.insert(),
        );
    return (db.select(db.shopSettings)..where((t) => t.id.equals(id)))
        .getSingle();
  }

  Future<void> updateSettings(ShopSetting settings) async {
    await db.update(db.shopSettings).replace(settings);
  }

  // ---------- Purchases ----------

  Future<List<Purchase>> getAllPurchases() {
    return (db.select(db.purchases)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<List<PurchaseItem>> getPurchaseItems(int purchaseId) {
    return (db.select(db.purchaseItems)
          ..where((t) => t.purchaseId.equals(purchaseId)))
        .get();
  }

  // ---------- Sales ----------

  Future<List<Sale>> getAllSales() {
    return (db.select(db.sales)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<List<Sale>> getSalesInRange(DateTime start, DateTime end) {
    return (db.select(db.sales)
          ..where((t) => t.createdAt.isBetweenValues(start, end))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<List<SaleItem>> getSaleItems(int saleId) {
    return (db.select(db.saleItems)..where((t) => t.saleId.equals(saleId)))
        .get();
  }

  Future<List<SaleItem>> getAllSaleItems() {
    return db.select(db.saleItems).get();
  }

  // ---------- Returns ----------

  Future<List<Return>> getAllReturns() {
    return (db.select(db.returns)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<List<ReturnItem>> getReturnItems(int returnId) {
    return (db.select(db.returnItems)
          ..where((t) => t.returnId.equals(returnId)))
        .get();
  }
}
