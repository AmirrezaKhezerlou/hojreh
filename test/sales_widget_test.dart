import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Value;
import 'package:hojreh/controllers/hojreh_controller.dart';
import 'package:hojreh/data/db/app_database.dart';
import 'package:hojreh/data/repositories/hojreh_repository.dart';
import 'package:hojreh/services/accounting_service.dart';
import 'package:hojreh/services/backup_service.dart';
import 'package:hojreh/ui/sales/sales_page.dart';

void main() {
  testWidgets('record a sale via SalesPage updates cart and saves invoice',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.reset();
    final db = AppDatabase.inMemory();
    final repo = HojrehRepository(db);
    final accounting = AccountingService(repo);
    final backup = BackupService(db);

    await repo.insertProduct(
      ProductsCompanion.insert(
        name: 'دفتر خط‌دار',
        buyPrice: const Value(20000),
        sellPrice: const Value(35000),
        stock: const Value(10),
      ),
    );

    final ctrl = Get.put<HojrehController>(
      HojrehController(repo: repo, accounting: accounting, backup: backup),
    );
    await ctrl.refreshAll();

    await tester.pumpWidget(
      const GetMaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: SalesPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final productId = ctrl.products.first.id;
    await tester.tap(find.byKey(ValueKey('add_product_$productId')));
    await tester.pumpAndSettle();

    expect(ctrl.saleCart.length, 1);

    await tester.enterText(
      find.byKey(const ValueKey('customer_name_field')),
      'رضا محمدی',
    );
    final checkoutBtn = find.byKey(const ValueKey('checkout_button'));
    await tester.tap(checkoutBtn);
    await tester.pumpAndSettle();

    expect(ctrl.sales.length, 1);
    expect(ctrl.sales.first.customerName, 'رضا محمدی');
    expect(ctrl.sales.first.totalAmount, 35000);
    expect(ctrl.products.first.stock, 9);

    await db.close();
    Get.reset();
  });
}
