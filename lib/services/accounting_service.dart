import 'package:drift/drift.dart';

import '../data/db/app_database.dart';
import '../data/repositories/hojreh_repository.dart';

class CartLineInput {
  final int productId;
  final int quantity;
  final int unitPrice;

  const CartLineInput({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });
}

class ReturnLineInput {
  final int itemId;
  final int quantity;

  const ReturnLineInput({
    required this.itemId,
    required this.quantity,
  });
}

class AccountingException implements Exception {
  final String message;
  const AccountingException(this.message);

  @override
  String toString() => message;
}

class AccountingService {
  final HojrehRepository repo;

  AccountingService(this.repo);

  /// Weighted average cost formula, rounded to nearest integer Toman.
  static int calculateWeightedAverageCost({
    required int oldStock,
    required int oldCost,
    required int addedQty,
    required int addedCost,
  }) {
    if (addedQty <= 0) return oldCost;
    final safeOldStock = oldStock < 0 ? 0 : oldStock;
    final totalQty = safeOldStock + addedQty;
    if (totalQty <= 0) return addedCost;
    final totalValue = (safeOldStock * oldCost) + (addedQty * addedCost);
    return (totalValue / totalQty).round();
  }

  /// Gross profit for a single sale line using the snapshotted cost at sale time.
  static int calculateLineProfit({
    required int unitPrice,
    required int unitCostAtSale,
    required int quantity,
  }) {
    return (unitPrice - unitCostAtSale) * quantity;
  }

  /// Record a purchase (ورود کالا) with weighted average cost update.
  Future<int> recordPurchase({
    required List<CartLineInput> lines,
    String supplierName = '',
    int discount = 0,
    DateTime? createdAt,
  }) async {
    if (lines.isEmpty) {
      throw const AccountingException('هیچ کالایی برای خرید انتخاب نشده است.');
    }
    if (discount < 0) {
      throw const AccountingException('تخفیف نمی‌تواند منفی باشد.');
    }

    return repo.db.transaction(() async {
      final settings = await repo.getSettings();
      final invoiceNumber = 'P-${settings.nextPurchaseNumber}';

      var grossTotal = 0;
      for (final line in lines) {
        if (line.quantity <= 0) {
          throw const AccountingException('تعداد کالا باید بیشتر از صفر باشد.');
        }
        if (line.unitPrice < 0) {
          throw const AccountingException('قیمت خرید نمی‌تواند منفی باشد.');
        }
        grossTotal += line.quantity * line.unitPrice;
      }

      final netTotal = (grossTotal - discount).clamp(0, grossTotal);
      final purchaseId = await repo.db.into(repo.db.purchases).insert(
            PurchasesCompanion.insert(
              invoiceNumber: invoiceNumber,
              supplierName: Value(supplierName.trim()),
              discount: Value(discount),
              totalAmount: netTotal,
              createdAt: Value(createdAt ?? DateTime.now()),
            ),
          );

      for (final line in lines) {
        final product = await repo.getProductById(line.productId);
        if (product == null) {
          throw const AccountingException('کالای انتخاب‌شده یافت نشد.');
        }

        final newCost = calculateWeightedAverageCost(
          oldStock: product.stock,
          oldCost: product.buyPrice,
          addedQty: line.quantity,
          addedCost: line.unitPrice,
        );
        final newStock = product.stock + line.quantity;

        await repo.updateProduct(
          product.copyWith(buyPrice: newCost, stock: newStock),
        );

        await repo.db.into(repo.db.purchaseItems).insert(
              PurchaseItemsCompanion.insert(
                purchaseId: purchaseId,
                productId: product.id,
                productName: product.name,
                quantity: line.quantity,
                unitCost: line.unitPrice,
              ),
            );
      }

      await repo.updateSettings(
        settings.copyWith(nextPurchaseNumber: settings.nextPurchaseNumber + 1),
      );

      return purchaseId;
    });
  }

  /// Record a sale (فروش), snapshotting unitCostAtSale on every line.
  /// If [paymentMethod] is 'credit' and [customerId] is provided, updates customer debt & ledger.
  Future<int> recordSale({
    required List<CartLineInput> lines,
    String customerName = 'مشتری',
    int? customerId,
    String paymentMethod = 'cash',
    int discount = 0,
    int paidAmount = 0,
    DateTime? dueDate,
    DateTime? createdAt,
  }) async {
    if (lines.isEmpty) {
      throw const AccountingException('سبد فروش خالی است.');
    }
    if (discount < 0) {
      throw const AccountingException('تخفیف نمی‌تواند منفی باشد.');
    }
    if (paidAmount < 0) {
      throw const AccountingException('مبلغ پیش‌پرداخت نمی‌تواند منفی باشد.');
    }

    return repo.db.transaction(() async {
      final settings = await repo.getSettings();
      final invoiceNumber = 'S-${settings.nextSaleNumber}';

      var grossTotal = 0;
      var grossProfit = 0;
      final preparedProducts = <int, Product>{};

      for (final line in lines) {
        if (line.quantity <= 0) {
          throw const AccountingException('تعداد فروش باید بیشتر از صفر باشد.');
        }
        final product = await repo.getProductById(line.productId);
        if (product == null) {
          throw const AccountingException('کالای انتخاب‌شده یافت نشد.');
        }
        if (product.stock < line.quantity) {
          throw AccountingException(
            'موجودی کالای «${product.name}» کافی نیست.',
          );
        }
        preparedProducts[product.id] = product;
        grossTotal += line.unitPrice * line.quantity;
        grossProfit += calculateLineProfit(
          unitPrice: line.unitPrice,
          unitCostAtSale: product.buyPrice,
          quantity: line.quantity,
        );
      }

      final netTotal = (grossTotal - discount).clamp(0, grossTotal);
      final netProfit = grossProfit - discount;
      final effectivePaid = paymentMethod == 'credit'
          ? paidAmount.clamp(0, netTotal)
          : netTotal;
      final now = createdAt ?? DateTime.now();

      final saleId = await repo.db.into(repo.db.sales).insert(
            SalesCompanion.insert(
              invoiceNumber: invoiceNumber,
              customerName: Value(
                customerName.trim().isEmpty ? 'مشتری' : customerName.trim(),
              ),
              customerId: Value(customerId),
              paymentMethod: Value(paymentMethod),
              discount: Value(discount),
              paidAmount: Value(effectivePaid),
              totalAmount: netTotal,
              totalProfit: netProfit,
              dueDate: Value(dueDate),
              createdAt: Value(now),
            ),
          );

      for (final line in lines) {
        final product = preparedProducts[line.productId]!;
        final newStock = product.stock - line.quantity;
        await repo.updateProduct(product.copyWith(stock: newStock));
        preparedProducts[line.productId] = product.copyWith(stock: newStock);

        await repo.db.into(repo.db.saleItems).insert(
              SaleItemsCompanion.insert(
                saleId: saleId,
                productId: product.id,
                productName: product.name,
                quantity: line.quantity,
                unitPrice: line.unitPrice,
                unitCostAtSale: product.buyPrice,
              ),
            );
      }

      // Credit sale ledger update
      if (paymentMethod == 'credit' && customerId != null) {
        final customer = await repo.getCustomerById(customerId);
        if (customer != null) {
          final remainingDebt = netTotal - effectivePaid;
          await repo.db.into(repo.db.customerLedgerEntries).insert(
                CustomerLedgerEntriesCompanion.insert(
                  customerId: customerId,
                  type: 'sale',
                  amount: netTotal,
                  description: Value('فاکتور نسیه $invoiceNumber'),
                  referenceSaleId: Value(saleId),
                  createdAt: Value(now),
                ),
              );
          if (effectivePaid > 0) {
            await repo.db.into(repo.db.customerLedgerEntries).insert(
                  CustomerLedgerEntriesCompanion.insert(
                    customerId: customerId,
                    type: 'prepayment',
                    amount: -effectivePaid,
                    description: Value('پیش‌پرداخت فاکتور $invoiceNumber'),
                    referenceSaleId: Value(saleId),
                    createdAt: Value(now),
                  ),
                );
          }
          await repo.updateCustomer(
            customer.copyWith(
              balance: customer.balance + remainingDebt,
              dueDate: Value(dueDate ?? customer.dueDate),
            ),
          );
        }
      }

      await repo.updateSettings(
        settings.copyWith(nextSaleNumber: settings.nextSaleNumber + 1),
      );

      return saleId;
    });
  }

  /// Record a partial or full payment from a credit customer (تسویه نسیه).
  Future<void> recordCustomerPayment({
    required int customerId,
    required int amount,
    String description = 'دریافت وجه / تسویه نسیه',
    DateTime? createdAt,
  }) async {
    if (amount <= 0) {
      throw const AccountingException('مبلغ پرداخت باید بیشتر از صفر باشد.');
    }
    await repo.db.transaction(() async {
      final customer = await repo.getCustomerById(customerId);
      if (customer == null) {
        throw const AccountingException('مشتری یافت نشد.');
      }
      await repo.db.into(repo.db.customerLedgerEntries).insert(
            CustomerLedgerEntriesCompanion.insert(
              customerId: customerId,
              type: 'payment',
              amount: -amount,
              description: Value(description.trim()),
              createdAt: Value(createdAt ?? DateTime.now()),
            ),
          );
      final newBalance = customer.balance - amount;
      await repo.updateCustomer(customer.copyWith(balance: newBalance));
    });
  }

  /// Record a full or partial sale return (مرجوعی فروش).
  /// Also reduces customer debt if the sale was a credit sale linked to a customer.
  Future<int> recordSaleReturn({
    required int saleId,
    required List<ReturnLineInput> lines,
    DateTime? createdAt,
  }) async {
    if (lines.isEmpty) {
      throw const AccountingException('هیچ ردیفی برای مرجوعی انتخاب نشده است.');
    }

    return repo.db.transaction(() async {
      final sale = await (repo.db.select(repo.db.sales)
            ..where((t) => t.id.equals(saleId)))
          .getSingleOrNull();
      if (sale == null) {
        throw const AccountingException('فاکتور فروش یافت نشد.');
      }

      final saleItems = await repo.getSaleItems(saleId);
      final itemMap = {for (final i in saleItems) i.id: i};

      var totalRefund = 0;
      var profitReduction = 0;

      for (final line in lines) {
        if (line.quantity <= 0) {
          throw const AccountingException('تعداد مرجوعی باید بیشتر از صفر باشد.');
        }
        final item = itemMap[line.itemId];
        if (item == null) {
          throw const AccountingException('ردیف فاکتور فروش یافت نشد.');
        }
        final remaining = item.quantity - item.returnedQty;
        if (line.quantity > remaining) {
          throw AccountingException(
            'تعداد مرجوعی «${item.productName}» از مقدار قابل مرجوع ($remaining) بیشتر است.',
          );
        }
        totalRefund += item.unitPrice * line.quantity;
        profitReduction += calculateLineProfit(
          unitPrice: item.unitPrice,
          unitCostAtSale: item.unitCostAtSale,
          quantity: line.quantity,
        );
      }

      final now = createdAt ?? DateTime.now();
      final returnId = await repo.db.into(repo.db.returns).insert(
            ReturnsCompanion.insert(
              type: 'sale',
              referenceId: saleId,
              totalRefund: totalRefund,
              profitAdjustment: Value(-profitReduction),
              createdAt: Value(now),
            ),
          );

      for (final line in lines) {
        final item = itemMap[line.itemId]!;
        await repo.db.into(repo.db.returnItems).insert(
              ReturnItemsCompanion.insert(
                returnId: returnId,
                productId: item.productId,
                quantity: line.quantity,
                unitAmount: item.unitPrice,
                unitCostSnapshot: item.unitCostAtSale,
              ),
            );

        await (repo.db.update(repo.db.saleItems)
              ..where((t) => t.id.equals(item.id)))
            .write(
          SaleItemsCompanion(returnedQty: Value(item.returnedQty + line.quantity)),
        );

        final product = await repo.getProductById(item.productId);
        if (product != null) {
          await repo.updateProduct(
            product.copyWith(stock: product.stock + line.quantity),
          );
        }
      }

      await (repo.db.update(repo.db.sales)..where((t) => t.id.equals(saleId)))
          .write(
        SalesCompanion(
          totalAmount:
              Value((sale.totalAmount - totalRefund).clamp(0, sale.totalAmount)),
          totalProfit: Value(sale.totalProfit - profitReduction),
        ),
      );

      // Reduce credit customer balance on return
      if (sale.paymentMethod == 'credit' && sale.customerId != null) {
        final customer = await repo.getCustomerById(sale.customerId!);
        if (customer != null) {
          await repo.db.into(repo.db.customerLedgerEntries).insert(
                CustomerLedgerEntriesCompanion.insert(
                  customerId: customer.id,
                  type: 'return',
                  amount: -totalRefund,
                  description: Value('مرجوعی فاکتور ${sale.invoiceNumber}'),
                  referenceSaleId: Value(saleId),
                  createdAt: Value(now),
                ),
              );
          await repo.updateCustomer(
            customer.copyWith(balance: customer.balance - totalRefund),
          );
        }
      }

      return returnId;
    });
  }

  /// Record a full or partial purchase return (مرجوعی خرید).
  Future<int> recordPurchaseReturn({
    required int purchaseId,
    required List<ReturnLineInput> lines,
    DateTime? createdAt,
  }) async {
    if (lines.isEmpty) {
      throw const AccountingException('هیچ ردیفی برای مرجوعی انتخاب نشده است.');
    }

    return repo.db.transaction(() async {
      final purchase = await (repo.db.select(repo.db.purchases)
            ..where((t) => t.id.equals(purchaseId)))
          .getSingleOrNull();
      if (purchase == null) {
        throw const AccountingException('فاکتور خرید یافت نشد.');
      }

      final purchaseItems = await repo.getPurchaseItems(purchaseId);
      final itemMap = {for (final i in purchaseItems) i.id: i};

      var totalRefund = 0;

      for (final line in lines) {
        if (line.quantity <= 0) {
          throw const AccountingException('تعداد مرجوعی باید بیشتر از صفر باشد.');
        }
        final item = itemMap[line.itemId];
        if (item == null) {
          throw const AccountingException('ردیف فاکتور خرید یافت نشد.');
        }
        final remaining = item.quantity - item.returnedQty;
        if (line.quantity > remaining) {
          throw AccountingException(
            'تعداد مرجوعی «${item.productName}» از مقدار قابل مرجوع ($remaining) بیشتر است.',
          );
        }
        final product = await repo.getProductById(item.productId);
        if (product == null || product.stock < line.quantity) {
          throw AccountingException(
            'موجودی فعلی «${item.productName}» برای مرجوعی خرید کافی نیست.',
          );
        }
        totalRefund += item.unitCost * line.quantity;
      }

      final returnId = await repo.db.into(repo.db.returns).insert(
            ReturnsCompanion.insert(
              type: 'purchase',
              referenceId: purchaseId,
              totalRefund: totalRefund,
              profitAdjustment: const Value(0),
              createdAt: Value(createdAt ?? DateTime.now()),
            ),
          );

      for (final line in lines) {
        final item = itemMap[line.itemId]!;
        await repo.db.into(repo.db.returnItems).insert(
              ReturnItemsCompanion.insert(
                returnId: returnId,
                productId: item.productId,
                quantity: line.quantity,
                unitAmount: item.unitCost,
                unitCostSnapshot: item.unitCost,
              ),
            );

        await (repo.db.update(repo.db.purchaseItems)
              ..where((t) => t.id.equals(item.id)))
            .write(
          PurchaseItemsCompanion(
            returnedQty: Value(item.returnedQty + line.quantity),
          ),
        );

        final product = await repo.getProductById(item.productId);
        if (product != null) {
          await repo.updateProduct(
            product.copyWith(stock: product.stock - line.quantity),
          );
        }
      }

      await (repo.db.update(repo.db.purchases)
            ..where((t) => t.id.equals(purchaseId)))
          .write(
        PurchasesCompanion(
          totalAmount: Value(
            (purchase.totalAmount - totalRefund).clamp(0, purchase.totalAmount),
          ),
        ),
      );

      return returnId;
    });
  }
}
