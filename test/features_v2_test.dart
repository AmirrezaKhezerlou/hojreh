import 'package:drift/drift.dart' show Value;
import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hojreh/core/utils/formatters.dart';
import 'package:hojreh/data/db/app_database.dart';
import 'package:hojreh/data/repositories/hojreh_repository.dart';
import 'package:hojreh/services/accounting_service.dart';
import 'package:hojreh/services/excel_export_service.dart';
import 'package:hojreh/services/sales_query_service.dart';

void main() {
  test('thousand separator formatter works while typing and preserves parsing',
      () {
    const formatter = ThousandSeparatorInputFormatter();
    final res = formatter.formatEditUpdate(
      const TextEditingValue(text: ''),
      const TextEditingValue(text: '1250000'),
    );
    expect(res.text, '1,250,000');
    expect(parseIntInput(res.text), 1250000);

    expect(formatNumber(1250000), '۱,۲۵۰,۰۰۰');
    expect(formatToman(50000), '۵۰,۰۰۰ تومان');
  });

  test('credit sale, prepayment, partial payment, and return update debt',
      () async {
    final db = AppDatabase.inMemory();
    final repo = HojrehRepository(db);
    final accounting = AccountingService(repo);

    final prodId = await repo.insertProduct(
      ProductsCompanion.insert(
        name: 'کابل شارژ',
        buyPrice: const Value(50000),
        sellPrice: const Value(100000),
        stock: const Value(10),
      ),
    );
    final custId = await repo.insertCustomer(
      CustomersCompanion.insert(
        name: 'حسین کریمی',
        phone: const Value('09120001122'),
        creditLimit: const Value(150000),
      ),
    );

    final saleId = await accounting.recordSale(
      lines: [CartLineInput(productId: prodId, quantity: 2, unitPrice: 100000)],
      customerName: 'حسین کریمی',
      customerId: custId,
      paymentMethod: 'credit',
      paidAmount: 40000,
    );

    var cust = await repo.getCustomerById(custId);
    // 200,000 total - 40,000 prepayment = 160,000 debt (exceeds 150,000 limit)
    expect(cust!.balance, 160000);
    expect(cust.balance > cust.creditLimit, isTrue);

    // Partial settlement of 60,000
    await accounting.recordCustomerPayment(
      customerId: custId,
      amount: 60000,
    );
    cust = await repo.getCustomerById(custId);
    expect(cust!.balance, 100000);

    // Sale return of 1 unit (100,000) reduces debt to 0
    final items = await repo.getSaleItems(saleId);
    await accounting.recordSaleReturn(
      saleId: saleId,
      lines: [ReturnLineInput(itemId: items.first.id, quantity: 1)],
    );
    cust = await repo.getCustomerById(custId);
    expect(cust!.balance, 0);

    final ledger = await repo.getCustomerLedger(custId);
    expect(ledger.length, 4); // sale, prepayment, payment, return

    await db.close();
  });

  test('sales filter and sort by payment, query, amount, profit, customer', () {
    final now = DateTime(2026, 12, 22, 12, 0);
    final sales = [
      Sale(
        id: 1,
        invoiceNumber: 'S-1001',
        customerName: 'زهرا',
        customerId: null,
        paymentMethod: 'cash',
        discount: 0,
        paidAmount: 100000,
        totalAmount: 100000,
        totalProfit: 20000,
        dueDate: null,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      Sale(
        id: 2,
        invoiceNumber: 'S-1002',
        customerName: 'امیر',
        customerId: null,
        paymentMethod: 'credit',
        discount: 0,
        paidAmount: 0,
        totalAmount: 300000,
        totalProfit: 80000,
        dueDate: now.add(const Duration(days: 5)),
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      Sale(
        id: 3,
        invoiceNumber: 'S-1003',
        customerName: 'بهرام',
        customerId: null,
        paymentMethod: 'card',
        discount: 0,
        paidAmount: 200000,
        totalAmount: 200000,
        totalProfit: 50000,
        dueDate: null,
        createdAt: now,
      ),
    ];

    final byPayment = SalesQueryService.filterAndSort(
      sales: sales,
      paymentFilter: 'credit',
    );
    expect(byPayment.length, 1);
    expect(byPayment.first.invoiceNumber, 'S-1002');

    final byAmount = SalesQueryService.filterAndSort(
      sales: sales,
      sortField: SalesSortField.amount,
      descending: true,
    );
    expect(byAmount.first.totalAmount, 300000);
    expect(byAmount.last.totalAmount, 100000);

    final byQuery = SalesQueryService.filterAndSort(
      sales: sales,
      query: 'بهرام',
    );
    expect(byQuery.length, 1);
    expect(byQuery.first.id, 3);
  });

  test('excel export writes readable RTL xlsx with Persian headers and numeric values',
      () {
    final now = DateTime(2026, 12, 22, 10, 30);
    final sales = [
      Sale(
        id: 1,
        invoiceNumber: 'S-1001',
        customerName: 'علی رضایی',
        customerId: null,
        paymentMethod: 'cash',
        discount: 5000,
        paidAmount: 245000,
        totalAmount: 245000,
        totalProfit: 60000,
        dueDate: null,
        createdAt: now,
      ),
    ];

    final salesBytes = ExcelExportService.exportSales(sales);
    final decodedSales = Excel.decodeBytes(salesBytes);
    final salesSheet = decodedSales['فروش‌ها'];
    expect(salesSheet, isNotNull);
    expect(salesSheet!.isRTL, isTrue);
    expect(salesSheet.rows[0][0]!.value.toString(), 'شماره فاکتور');
    expect(salesSheet.rows[1][2]!.value.toString(), 'علی رضایی');
    expect(salesSheet.rows[1][5]!.value, isA<IntCellValue>());
    expect((salesSheet.rows[1][5]!.value as IntCellValue).value, 245000);

    final products = [
      Product(
        id: 1,
        name: 'برنج ایرانی',
        code: 'R101',
        barcode: '6260123456789',
        category: 'خواربار',
        unit: 'کیلو',
        buyPrice: 90000,
        sellPrice: 120000,
        stock: 25,
        minStock: 5,
        imagePath: '',
        createdAt: now,
      ),
    ];

    final prodBytes = ExcelExportService.exportProducts(products);
    final decodedProd = Excel.decodeBytes(prodBytes);
    final prodSheet = decodedProd['کالاها'];
    expect(prodSheet!.rows[1][2]!.value, isA<TextCellValue>());
    expect(prodSheet.rows[1][2]!.value.toString(), '6260123456789');
  });

  test('category rename updates products and preserves data', () async {
    final db = AppDatabase.inMemory();
    final repo = HojrehRepository(db);

    final catId = await repo.insertCategory('نوشیدنی');
    await repo.insertProduct(
      ProductsCompanion.insert(
        name: 'چای سبز',
        category: const Value('نوشیدنی'),
      ),
    );
    final cat = (await repo.getAllCategories())
        .firstWhere((c) => c.id == catId);
    await repo.renameCategory(category: cat, newName: 'دمنوش');

    final prods = await repo.getAllProducts();
    expect(prods.first.category, 'دمنوش');

    await db.close();
  });
}
