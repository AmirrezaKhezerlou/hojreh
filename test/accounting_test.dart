import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hojreh/data/db/app_database.dart';
import 'package:hojreh/data/repositories/hojreh_repository.dart';
import 'package:hojreh/services/accounting_service.dart';
import 'package:hojreh/services/forecast_service.dart';

void main() {
  late AppDatabase db;
  late HojrehRepository repo;
  late AccountingService accounting;

  setUp(() {
    db = AppDatabase.inMemory();
    repo = HojrehRepository(db);
    accounting = AccountingService(repo);
  });

  tearDown(() async {
    await db.close();
  });

  test('weighted average cost calculation', () {
    final avg = AccountingService.calculateWeightedAverageCost(
      oldStock: 10,
      oldCost: 10000,
      addedQty: 10,
      addedCost: 20000,
    );
    expect(avg, 15000);
  });

  test('purchase updates stock and weighted average buy price', () async {
    final productId = await repo.insertProduct(
      ProductsCompanion.insert(
        name: 'چای ممتاز',
        buyPrice: const Value(10000),
        sellPrice: const Value(18000),
        stock: const Value(10),
      ),
    );

    await accounting.recordPurchase(
      lines: [
        CartLineInput(productId: productId, quantity: 10, unitPrice: 20000),
      ],
      supplierName: 'تامین‌کننده الف',
    );

    final updated = await repo.getProductById(productId);
    expect(updated!.stock, 20);
    expect(updated.buyPrice, 15000);
  });

  test('sale snapshots unitCostAtSale so future price changes do not alter past profit',
      () async {
    final productId = await repo.insertProduct(
      ProductsCompanion.insert(
        name: 'برنج هاشمی',
        buyPrice: const Value(100000),
        sellPrice: const Value(130000),
        stock: const Value(10),
      ),
    );

    final saleId = await accounting.recordSale(
      lines: [
        CartLineInput(productId: productId, quantity: 2, unitPrice: 130000),
      ],
      customerName: 'علی رضایی',
      paymentMethod: 'cash',
      discount: 10000,
    );

    // Change product buy price after the sale
    final afterSaleProduct = await repo.getProductById(productId);
    expect(afterSaleProduct!.stock, 8);
    await repo.updateProduct(afterSaleProduct.copyWith(buyPrice: 120000));

    final items = await repo.getSaleItems(saleId);
    expect(items.first.unitCostAtSale, 100000);

    final sales = await repo.getAllSales();
    // Gross profit = (130000 - 100000) * 2 = 60000; minus 10000 discount = 50000
    expect(sales.first.totalProfit, 50000);
    expect(sales.first.totalAmount, 250000);
  });

  test('partial sale return restores stock and rejects excess return', () async {
    final productId = await repo.insertProduct(
      ProductsCompanion.insert(
        name: 'روغن مایع',
        buyPrice: const Value(50000),
        sellPrice: const Value(70000),
        stock: const Value(5),
      ),
    );

    final saleId = await accounting.recordSale(
      lines: [
        CartLineInput(productId: productId, quantity: 3, unitPrice: 70000),
      ],
    );

    final saleItems = await repo.getSaleItems(saleId);
    final itemId = saleItems.first.id;

    // Partial return of 1
    await accounting.recordSaleReturn(
      saleId: saleId,
      lines: [ReturnLineInput(itemId: itemId, quantity: 1)],
    );

    final pAfter = await repo.getProductById(productId);
    expect(pAfter!.stock, 3);

    final saleAfter = (await repo.getAllSales()).first;
    expect(saleAfter.totalAmount, 140000);
    expect(saleAfter.totalProfit, 40000);

    // Trying to return 3 more (only 2 remaining) must throw
    expect(
      () => accounting.recordSaleReturn(
        saleId: saleId,
        lines: [ReturnLineInput(itemId: itemId, quantity: 3)],
      ),
      throwsA(isA<AccountingException>()),
    );
  });

  test('forecast reports insufficient data and calculates moving average', () {
    final insufficient = ForecastService.forecastStockout(
      dailyQuantities: [2, 1],
      currentStock: 10,
    );
    expect(insufficient.hasEnoughData, isFalse);

    final valid = ForecastService.forecastStockout(
      dailyQuantities: [2, 2, 2, 2],
      currentStock: 10,
    );
    expect(valid.hasEnoughData, isTrue);
    expect(valid.averageDailySales, 2.0);
    expect(valid.estimatedDaysUntilStockout, 5);
  });
}
