import 'package:drift/drift.dart' show Value;
import 'package:get/get.dart' hide Value;

import '../data/db/app_database.dart';
import '../data/repositories/hojreh_repository.dart';
import '../services/accounting_service.dart';
import '../services/backup_service.dart';
import '../services/forecast_service.dart';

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

  final products = <Product>[].obs;
  final sales = <Sale>[].obs;
  final purchases = <Purchase>[].obs;
  final returnsList = <Return>[].obs;
  final allSaleItems = <SaleItem>[].obs;
  final settings = Rxn<ShopSetting>();

  // Sale cart state
  final saleCart = <CartEntry>[].obs;
  final saleDiscount = 0.obs;
  final salePaymentMethod = 'cash'.obs;
  final saleCustomerName = ''.obs;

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
      products.assignAll(await repo.getAllProducts());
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

  /// Last 7 days daily sales totals for fl_chart.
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
  }) async {
    if (existing == null) {
      await repo.insertProduct(
        ProductsCompanion.insert(
          name: name.trim(),
          code: Value(code.trim()),
          barcode: Value(barcode.trim()),
          category: Value(category.trim().isEmpty ? 'عمومی' : category.trim()),
          unit: Value(unit.trim().isEmpty ? 'عدد' : unit.trim()),
          buyPrice: Value(buyPrice),
          sellPrice: Value(sellPrice),
          stock: Value(stock),
          minStock: Value(minStock),
        ),
      );
    } else {
      await repo.updateProduct(
        existing.copyWith(
          name: name.trim(),
          code: code.trim(),
          barcode: barcode.trim(),
          category: category.trim().isEmpty ? 'عمومی' : category.trim(),
          unit: unit.trim().isEmpty ? 'عدد' : unit.trim(),
          buyPrice: buyPrice,
          sellPrice: sellPrice,
          stock: stock,
          minStock: minStock,
        ),
      );
    }
    await refreshAll();
  }

  Future<void> deleteProduct(int id) async {
    await repo.deleteProduct(id);
    await refreshAll();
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
    salePaymentMethod.value = 'cash';
    saleCustomerName.value = '';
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
      paymentMethod: salePaymentMethod.value,
      discount: saleDiscount.value,
    );
    clearCart();
    await refreshAll();
    return saleId;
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
