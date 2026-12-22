import 'package:drift/drift.dart';

class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get code => text().withDefault(const Constant(''))();
  TextColumn get barcode => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant('عمومی'))();
  TextColumn get unit => text().withDefault(const Constant('عدد'))();
  IntColumn get buyPrice => integer().withDefault(const Constant(0))();
  IntColumn get sellPrice => integer().withDefault(const Constant(0))();
  IntColumn get stock => integer().withDefault(const Constant(0))();
  IntColumn get minStock => integer().withDefault(const Constant(5))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Purchases extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoiceNumber => text()();
  TextColumn get supplierName => text().withDefault(const Constant(''))();
  IntColumn get discount => integer().withDefault(const Constant(0))();
  IntColumn get totalAmount => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class PurchaseItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get purchaseId => integer().references(Purchases, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get productName => text()();
  IntColumn get quantity => integer()();
  IntColumn get unitCost => integer()();
  IntColumn get returnedQty => integer().withDefault(const Constant(0))();
}

class Sales extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoiceNumber => text()();
  TextColumn get customerName => text().withDefault(const Constant('مشتری'))();
  /// cash | card | credit
  TextColumn get paymentMethod => text().withDefault(const Constant('cash'))();
  IntColumn get discount => integer().withDefault(const Constant(0))();
  IntColumn get totalAmount => integer()();
  IntColumn get totalProfit => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class SaleItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(Sales, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get productName => text()();
  IntColumn get quantity => integer()();
  IntColumn get unitPrice => integer()();
  /// Snapshot of buyPrice at the time of sale so future price changes never alter past profit.
  IntColumn get unitCostAtSale => integer()();
  IntColumn get returnedQty => integer().withDefault(const Constant(0))();
}

class Returns extends Table {
  IntColumn get id => integer().autoIncrement()();
  /// sale | purchase
  TextColumn get type => text()();
  IntColumn get referenceId => integer()();
  IntColumn get totalRefund => integer()();
  IntColumn get profitAdjustment => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class ReturnItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get returnId => integer().references(Returns, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get quantity => integer()();
  IntColumn get unitAmount => integer()();
  IntColumn get unitCostSnapshot => integer()();
}

class ShopSettings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get shopName => text().withDefault(const Constant('فروشگاه حجره'))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get logoPath => text().withDefault(const Constant(''))();
  IntColumn get nextSaleNumber => integer().withDefault(const Constant(1001))();
  IntColumn get nextPurchaseNumber =>
      integer().withDefault(const Constant(1001))();
}
