import 'package:drift/drift.dart';
import '../db/app_database.dart';

class HojrehRepository {
  final AppDatabase db;

  HojrehRepository(this.db);

  // ---------- Categories ----------

  Future<List<Category>> getAllCategories() {
    return (db.select(db.categories)..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
  }

  Future<int> insertCategory(String name) {
    return db.into(db.categories).insert(
          CategoriesCompanion.insert(name: name.trim()),
        );
  }

  Future<void> renameCategory({
    required Category category,
    required String newName,
  }) async {
    final trimmed = newName.trim();
    await db.transaction(() async {
      await db.update(db.categories).replace(category.copyWith(name: trimmed));
      await (db.update(db.products)
            ..where((t) => t.category.equals(category.name)))
          .write(ProductsCompanion(category: Value(trimmed)));
    });
  }

  Future<int> countProductsInCategory(String categoryName) async {
    final list = await (db.select(db.products)
          ..where((t) => t.category.equals(categoryName)))
        .get();
    return list.length;
  }

  Future<void> deleteCategory(Category category, {String? moveToCategory}) async {
    await db.transaction(() async {
      if (moveToCategory != null && moveToCategory.trim().isNotEmpty) {
        await (db.update(db.products)
              ..where((t) => t.category.equals(category.name)))
            .write(ProductsCompanion(category: Value(moveToCategory.trim())));
      }
      await (db.delete(db.categories)..where((t) => t.id.equals(category.id)))
          .go();
    });
  }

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

  // ---------- Customers ----------

  Future<List<Customer>> getAllCustomers() {
    return (db.select(db.customers)
          ..orderBy([(t) => OrderingTerm.desc(t.balance)]))
        .get();
  }

  Future<Customer?> getCustomerById(int id) {
    return (db.select(db.customers)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insertCustomer(CustomersCompanion entry) {
    return db.into(db.customers).insert(entry);
  }

  Future<bool> updateCustomer(Customer customer) {
    return db.update(db.customers).replace(customer);
  }

  Future<List<CustomerLedgerEntry>> getCustomerLedger(int customerId) {
    return (db.select(db.customerLedgerEntries)
          ..where((t) => t.customerId.equals(customerId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  // ---------- Reminders ----------

  Future<List<Reminder>> getAllReminders() {
    return (db.select(db.reminders)
          ..orderBy([(t) => OrderingTerm.asc(t.scheduledAt)]))
        .get();
  }

  Future<int> insertReminder(RemindersCompanion entry) {
    return db.into(db.reminders).insert(entry);
  }

  Future<bool> updateReminder(Reminder reminder) {
    return db.update(db.reminders).replace(reminder);
  }

  Future<int> deleteReminder(int id) {
    return (db.delete(db.reminders)..where((t) => t.id.equals(id))).go();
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
