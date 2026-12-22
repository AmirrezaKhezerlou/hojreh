import 'package:drift/drift.dart' show Value;
import 'package:get/get.dart' hide Value;

import '../data/db/app_database.dart';
import '../data/repositories/hojreh_repository.dart';
import '../services/accounting_service.dart';
import '../services/backup_service.dart';
import '../services/forecast_service.dart';
import '../services/notification_service.dart';
import '../services/sales_query_service.dart';

class CartEntry {
  final Product product;
  final int quantity;
  final int unitPrice;

  const CartEntry({
    required this.product,
    required this.quantity,
    required this.unitPrice,
  });

  int get lineTotal => quantity * unitPrice;

  CartEntry copyWith({int? quantity, int? unitPrice}) {
    return CartEntry(
      product: product,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }
}

class ProductSalesStat {
  final Product product;
  final int soldQty;
  final int revenue;

  const ProductSalesStat({
    required this.product,
    required this.soldQty,
    required this.revenue,
  });
}

class HojrehController extends GetxController {
  final HojrehRepository repo;
  final AccountingService accounting;
  final BackupService backup;

  HojrehController({
    required this.repo,
    required this.accounting,
    required this.backup,
  });

  final isLoading = true.obs;
  final selectedTab = 0.obs;

  final categories = <Category>[].obs;
  final products = <Product>[].obs;
  final customers = <Customer>[].obs;
  final reminders = <Reminder>[].obs;
  final sales = <Sale>[].obs;
  final purchases = <Purchase>[].obs;
  final returnsList = <Return>[].obs;
  final allSaleItems = <SaleItem>[].obs;
  final settings = Rxn<ShopSetting>();

  // Dashboard 7-day calendar selection
  final selectedCalendarDay = DateTime.now().obs;

  // Sale cart state
  final saleCart = <CartEntry>[].obs;
  final saleDiscount = 0.obs;
  final salePaidAmount = 0.obs;
  final salePaymentMethod = 'cash'.obs;
  final saleCustomerName = ''.obs;
  final saleCustomerId = RxnInt();
  final saleDueDate = Rxn<DateTime>();

  // Sales history filter & sort state
  final salesQuery = ''.obs;
  final salesPaymentFilter = 'all'.obs;
  final salesFilterStart = Rxn<DateTime>();
  final salesFilterEnd = Rxn<DateTime>();
  final salesSortField = SalesSortField.date.obs;
  final salesSortDesc = true.obs;

  // Report date range (default last 30 days)
  final reportStart = DateTime.now().subtract(const Duration(days: 30)).obs;
  final reportEnd = DateTime.now().obs;

  @override
  void onInit() {
    super.onInit();
    refreshAll();
  }

  Future<void> refreshAll() async {
    isLoading.value = true;
    try {
      settings.value = await repo.getSettings();
      categories.assignAll(await repo.getAllCategories());
      products.assignAll(await repo.getAllProducts());
      customers.assignAll(await repo.getAllCustomers());
      reminders.assignAll(await repo.getAllReminders());
      sales.assignAll(await repo.getAllSales());
      purchases.assignAll(await repo.getAllPurchases());
      returnsList.assignAll(await repo.getAllReturns());
      allSaleItems.assignAll(await repo.getAllSaleItems());
    } finally {
      isLoading.value = false;
    }
  }

  // ---------- Computed Dashboard Metrics ----------

  int get dailySalesTotal {
    final now = DateTime.now();
    return sales
        .where(
          (s) =>
              s.createdAt.year == now.year &&
              s.createdAt.month == now.month &&
              s.createdAt.day == now.day,
        )
        .fold<int>(0, (sum, s) => sum + s.totalAmount);
  }

  int get dailyProfitTotal {
    final now = DateTime.now();
    return sales
        .where(
          (s) =>
              s.createdAt.year == now.year &&
              s.createdAt.month == now.month &&
              s.createdAt.day == now.day,
        )
        .fold<int>(0, (sum, s) => sum + s.totalProfit);
  }

  int get monthlySalesTotal {
    final now = DateTime.now();
    return sales
        .where(
          (s) => s.createdAt.year == now.year && s.createdAt.month == now.month,
        )
        .fold<int>(0, (sum, s) => sum + s.totalAmount);
  }

  int get monthlyProfitTotal {
    final now = DateTime.now();
    return sales
        .where(
          (s) => s.createdAt.year == now.year && s.createdAt.month == now.month,
        )
        .fold<int>(0, (sum, s) => sum + s.totalProfit);
  }

  int get inventoryValue {
    return products.fold<int>(0, (sum, p) => sum + (p.buyPrice * p.stock));
  }

  List<Product> get lowStockProducts {
    return products.where((p) => p.stock <= p.minStock).toList();
  }

  List<int> get last7DaysSalesTotals {
    final now = DateTime.now();
    final result = <int>[];
    for (var i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final total = sales
          .where(
            (s) =>
                s.createdAt.year == day.year &&
                s.createdAt.month == day.month &&
                s.createdAt.day == day.day,
          )
          .fold<int>(0, (sum, s) => sum + s.totalAmount);
      result.add(total);
    }
    return result;
  }

  List<Reminder> remindersForDay(DateTime day) {
    return reminders
        .where(
          (r) =>
              r.scheduledAt.year == day.year &&
              r.scheduledAt.month == day.month &&
              r.scheduledAt.day == day.day,
        )
        .toList();
  }

  List<Customer> dueCustomersForDay(DateTime day) {
    return customers
        .where(
          (c) =>
              c.balance > 0 &&
              c.dueDate != null &&
              c.dueDate!.year == day.year &&
              c.dueDate!.month == day.month &&
              c.dueDate!.day == day.day,
        )
        .toList();
  }

  bool dayHasMarker(DateTime day) {
    return remindersForDay(day).isNotEmpty || dueCustomersForDay(day).isNotEmpty;
  }

  // ---------- Categories ----------

  Future<void> addCategory(String name) async {
    if (name.trim().isEmpty) return;
    await repo.insertCategory(name.trim());
    await refreshAll();
  }

  Future<void> renameCategory(Category category, String newName) async {
    if (newName.trim().isEmpty) return;
    await repo.renameCategory(category: category, newName: newName.trim());
    await refreshAll();
  }

  Future<int> countProductsInCategory(String name) {
    return repo.countProductsInCategory(name);
  }

  Future<void> deleteCategory(Category category, {String? moveToCategory}) async {
    await repo.deleteCategory(category, moveToCategory: moveToCategory);
    await refreshAll();
  }

  // ---------- Products ----------

  Future<void> saveProduct({
    Product? existing,
    required String name,
    required String code,
    required String barcode,
    required String category,
    required String unit,
    required int buyPrice,
    required int sellPrice,
    required int stock,
    required int minStock,
    String imagePath = '',
  }) async {
    final finalCategory = category.trim().isEmpty ? 'عمومی' : category.trim();
    if (existing == null) {
      await repo.insertProduct(
        ProductsCompanion.insert(
          name: name.trim(),
          code: Value(code.trim()),
          barcode: Value(barcode.trim()),
          category: Value(finalCategory),
          unit: Value(unit.trim().isEmpty ? 'عدد' : unit.trim()),
          buyPrice: Value(buyPrice),
          sellPrice: Value(sellPrice),
          stock: Value(stock),
          minStock: Value(minStock),
          imagePath: Value(imagePath),
        ),
      );
    } else {
      await repo.updateProduct(
        existing.copyWith(
          name: name.trim(),
          code: code.trim(),
          barcode: barcode.trim(),
          category: finalCategory,
          unit: unit.trim().isEmpty ? 'عدد' : unit.trim(),
          buyPrice: buyPrice,
          sellPrice: sellPrice,
          stock: stock,
          minStock: minStock,
          imagePath: imagePath,
        ),
      );
    }
    await refreshAll();
  }

  Future<void> deleteProduct(int id) async {
    await repo.deleteProduct(id);
    await refreshAll();
  }

  // ---------- Reminders ----------

  Future<int> addReminder({
    required String title,
    String description = '',
    required DateTime scheduledAt,
    String repeatType = 'none',
    int? customerId,
  }) async {
    final id = await repo.insertReminder(
      RemindersCompanion.insert(
        title: title.trim(),
        description: Value(description.trim()),
        scheduledAt: scheduledAt,
        repeatType: Value(repeatType),
        customerId: Value(customerId),
      ),
    );
    await NotificationService.scheduleReminder(
      id: id,
      title: title.trim(),
      body: description.trim(),
      scheduledAt: scheduledAt,
      repeatType: repeatType,
    );
    await refreshAll();
    return id;
  }

  Future<void> toggleReminderDone(Reminder reminder) async {
    final nextDone = !reminder.isDone;
    await repo.updateReminder(reminder.copyWith(isDone: nextDone));
    if (nextDone) {
      await NotificationService.cancelReminder(reminder.id);
    } else {
      await NotificationService.scheduleReminder(
        id: reminder.id,
        title: reminder.title,
        body: reminder.description,
        scheduledAt: reminder.scheduledAt,
        repeatType: reminder.repeatType,
      );
    }
    await refreshAll();
  }

  Future<void> deleteReminder(int id) async {
    await repo.deleteReminder(id);
    await NotificationService.cancelReminder(id);
    await refreshAll();
  }

  // ---------- Customers & Credit ----------

  Future<int> saveCustomer({
    Customer? existing,
    required String name,
    String phone = '',
    String address = '',
    int creditLimit = 0,
    DateTime? dueDate,
  }) async {
    int id;
    if (existing == null) {
      id = await repo.insertCustomer(
        CustomersCompanion.insert(
          name: name.trim(),
          phone: Value(phone.trim()),
          address: Value(address.trim()),
          creditLimit: Value(creditLimit),
          dueDate: Value(dueDate),
        ),
      );
    } else {
      await repo.updateCustomer(
        existing.copyWith(
          name: name.trim(),
          phone: phone.trim(),
          address: address.trim(),
          creditLimit: creditLimit,
          dueDate: Value(dueDate),
        ),
      );
      id = existing.id;
    }
    await refreshAll();
    return id;
  }

  Future<void> recordCustomerPayment({
    required int customerId,
    required int amount,
    String description = 'دریافت وجه / تسویه نسیه',
  }) async {
    await accounting.recordCustomerPayment(
      customerId: customerId,
      amount: amount,
      description: description,
    );
    await refreshAll();
  }

  List<Customer> get overdueCustomers {
    final now = DateTime.now();
    return customers
        .where(
          (c) =>
              c.balance > 0 &&
              c.dueDate != null &&
              c.dueDate!.isBefore(DateTime(now.year, now.month, now.day)),
        )
        .toList();
  }

  // ---------- Purchases ----------

  Future<int> submitPurchase({
    required Product product,
    required int quantity,
    required int unitCost,
    String supplierName = '',
    int discount = 0,
  }) async {
    final id = await accounting.recordPurchase(
      lines: [
        CartLineInput(
          productId: product.id,
          quantity: quantity,
          unitPrice: unitCost,
        ),
      ],
      supplierName: supplierName,
      discount: discount,
    );
    await refreshAll();
    return id;
  }

  // ---------- Sale Cart ----------

  void addToCart(Product product, {int quantity = 1}) {
    final idx = saleCart.indexWhere((e) => e.product.id == product.id);
    if (idx >= 0) {
      final current = saleCart[idx];
      final nextQty = current.quantity + quantity;
      if (nextQty > product.stock) return;
      saleCart[idx] = current.copyWith(quantity: nextQty);
    } else {
      if (product.stock < quantity) return;
      saleCart.add(
        CartEntry(
          product: product,
          quantity: quantity,
          unitPrice: product.sellPrice,
        ),
      );
    }
  }

  void updateCartQty(int productId, int qty) {
    final idx = saleCart.indexWhere((e) => e.product.id == productId);
    if (idx < 0) return;
    if (qty <= 0) {
      saleCart.removeAt(idx);
      return;
    }
    final maxStock = saleCart[idx].product.stock;
    final clamped = qty > maxStock ? maxStock : qty;
    saleCart[idx] = saleCart[idx].copyWith(quantity: clamped);
  }

  void removeFromCart(int productId) {
    saleCart.removeWhere((e) => e.product.id == productId);
  }

  void clearCart() {
    saleCart.clear();
    saleDiscount.value = 0;
    salePaidAmount.value = 0;
    salePaymentMethod.value = 'cash';
    saleCustomerName.value = '';
    saleCustomerId.value = null;
    saleDueDate.value = null;
  }

  int get cartGrossTotal =>
      saleCart.fold<int>(0, (sum, e) => sum + e.lineTotal);

  int get cartNetTotal =>
      (cartGrossTotal - saleDiscount.value).clamp(0, cartGrossTotal);

  Future<int> checkoutSale() async {
    final lines = saleCart
        .map(
          (e) => CartLineInput(
            productId: e.product.id,
            quantity: e.quantity,
            unitPrice: e.unitPrice,
          ),
        )
        .toList();

    final saleId = await accounting.recordSale(
      lines: lines,
      customerName: saleCustomerName.value.trim().isEmpty
          ? 'مشتری'
          : saleCustomerName.value.trim(),
      customerId: saleCustomerId.value,
      paymentMethod: salePaymentMethod.value,
      discount: saleDiscount.value,
      paidAmount: salePaidAmount.value,
      dueDate: saleDueDate.value,
    );
    clearCart();
    await refreshAll();
    return saleId;
  }

  List<Sale> get filteredSales {
    return SalesQueryService.filterAndSort(
      sales: sales,
      query: salesQuery.value,
      paymentFilter: salesPaymentFilter.value,
      start: salesFilterStart.value,
      end: salesFilterEnd.value,
      sortField: salesSortField.value,
      descending: salesSortDesc.value,
    );
  }

  // ---------- Returns ----------

  Future<void> submitSaleReturn({
    required int saleId,
    required int saleItemId,
    required int quantity,
  }) async {
    await accounting.recordSaleReturn(
      saleId: saleId,
      lines: [ReturnLineInput(itemId: saleItemId, quantity: quantity)],
    );
    await refreshAll();
  }

  Future<void> submitPurchaseReturn({
    required int purchaseId,
    required int purchaseItemId,
    required int quantity,
  }) async {
    await accounting.recordPurchaseReturn(
      purchaseId: purchaseId,
      lines: [ReturnLineInput(itemId: purchaseItemId, quantity: quantity)],
    );
    await refreshAll();
  }

  // ---------- Reports & Forecast ----------

  List<ProductSalesStat> getProductSalesStats(DateTime start, DateTime end) {
    final rangeStart = DateTime(start.year, start.month, start.day);
    final rangeEnd = DateTime(end.year, end.month, end.day, 23, 59, 59);

    final validSaleIds = sales
        .where(
          (s) =>
              !s.createdAt.isBefore(rangeStart) &&
              !s.createdAt.isAfter(rangeEnd),
        )
        .map((s) => s.id)
        .toSet();

    final qtyMap = <int, int>{};
    final revMap = <int, int>{};

    for (final item in allSaleItems) {
      if (!validSaleIds.contains(item.saleId)) continue;
      final netQty = item.quantity - item.returnedQty;
      if (netQty <= 0) continue;
      qtyMap[item.productId] = (qtyMap[item.productId] ?? 0) + netQty;
      revMap[item.productId] =
          (revMap[item.productId] ?? 0) + (netQty * item.unitPrice);
    }

    final stats = products
        .map(
          (p) => ProductSalesStat(
            product: p,
            soldQty: qtyMap[p.id] ?? 0,
            revenue: revMap[p.id] ?? 0,
          ),
        )
        .toList();

    stats.sort((a, b) => b.soldQty.compareTo(a.soldQty));
    return stats;
  }

  ForecastResult forecastProduct(Product product, {int windowDays = 14}) {
    final now = DateTime.now();
    final dailyMap = <String, int>{};

    for (final sale in sales) {
      final diff = now.difference(sale.createdAt).inDays;
      if (diff < 0 || diff >= windowDays) continue;
      final key =
          '${sale.createdAt.year}-${sale.createdAt.month}-${sale.createdAt.day}';
      final items = allSaleItems.where(
        (i) => i.saleId == sale.id && i.productId == product.id,
      );
      for (final i in items) {
        final netQty = i.quantity - i.returnedQty;
        if (netQty > 0) {
          dailyMap[key] = (dailyMap[key] ?? 0) + netQty;
        }
      }
    }

    final dailyList = dailyMap.values.toList();
    return ForecastService.forecastStockout(
      dailyQuantities: dailyList,
      currentStock: product.stock,
      windowDays: 7,
      minDataDays: 3,
    );
  }

  // ---------- Settings ----------

  Future<void> saveSettings({
    required String shopName,
    required String phone,
    required String address,
    String? logoPath,
  }) async {
    final current = settings.value ?? await repo.getSettings();
    await repo.updateSettings(
      current.copyWith(
        shopName: shopName.trim().isEmpty ? 'فروشگاه حجره' : shopName.trim(),
        phone: phone.trim(),
        address: address.trim(),
        logoPath: logoPath ?? current.logoPath,
      ),
    );
    await refreshAll();
  }
}
