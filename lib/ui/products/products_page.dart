import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/db/app_database.dart';
import '../../services/excel_export_service.dart';
import '../categories/categories_page.dart';
import 'product_form_page.dart';

class ProductsPage extends GetView<HojrehController> {
  const ProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final query = ''.obs;

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => query.value = v.trim(),
                    decoration: const InputDecoration(
                      hintText: 'جستجو با نام، کد یا بارکد...',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: 'مدیریت دسته‌بندی‌ها',
                  onPressed: () => Get.to(() => const CategoriesPage()),
                  icon: const Icon(Icons.category_outlined),
                ),
                const SizedBox(width: 4),
                IconButton.outlined(
                  tooltip: 'خروجی Excel کالاها',
                  onPressed: () async {
                    final bytes = ExcelExportService.exportProducts(
                      controller.products.toList(),
                    );
                    final dir = await getTemporaryDirectory();
                    final file = File('${dir.path}/hojreh_products.xlsx');
                    await file.writeAsBytes(bytes);
                    await Share.shareXFiles(
                      [XFile(file.path)],
                      text: 'گزارش کالاهای حجره',
                    );
                  },
                  icon: const Icon(Icons.table_view_outlined),
                ),
              ],
            ),
          ),
          Expanded(
            child: Obx(() {
              final q = query.value.toLowerCase();
              final list = controller.products.where((p) {
                if (q.isEmpty) return true;
                return p.name.toLowerCase().contains(q) ||
                    p.code.toLowerCase().contains(q) ||
                    p.barcode.toLowerCase().contains(q);
              }).toList();

              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.inventory_2_outlined,
                  message: 'کالایی ثبت نشده است.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: list.length,
                itemBuilder: (ctx, i) {
                  final p = list[i];
                  final isLow = p.stock <= p.minStock;
                  final hasImg =
                      p.imagePath.isNotEmpty && File(p.imagePath).existsSync();

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: hasImg
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                File(p.imagePath),
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(
                              Icons.inventory_2_outlined,
                              color: AppTheme.midGray,
                            ),
                      title: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'دسته: ${p.category}${p.code.isNotEmpty ? ' | کد: ${p.code}' : ''}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.midGray,
                            ),
                          ),
                          Text(
                            'خرید: ${formatToman(p.buyPrice)} | فروش: ${formatToman(p.sellPrice)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'موجودی: ${formatNumber(p.stock)} ${p.unit}${isLow ? ' (کمبود)' : ''}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isLow ? AppTheme.black : AppTheme.darkGray,
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'خرید / ورود کالا',
                            icon: const Icon(Icons.add_shopping_cart_outlined),
                            onPressed: () => _openPurchaseSheet(context, p),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'edit') {
                                Get.to(() => ProductFormPage(existing: p));
                              } else if (v == 'delete') {
                                controller.deleteProduct(p.id);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('ویرایش'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('حذف'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.to(() => const ProductFormPage()),
        icon: const Icon(Icons.add),
        label: const Text('کالای جدید'),
      ),
    );
  }

  void _openPurchaseSheet(BuildContext context, Product product) {
    final qtyCtrl = TextEditingController(text: '1');
    final costCtrl = TextEditingController(
      text: formatNumber(product.buyPrice, persianDigits: false),
    );
    final supplierCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          right: 20,
          left: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'خرید و ورود کالا: ${product.name}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'قیمت خرید فعلی (میانگین موزون): ${formatToman(product.buyPrice)}',
              style: const TextStyle(fontSize: 12, color: AppTheme.midGray),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: qtyCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: const [ThousandSeparatorInputFormatter()],
              decoration:
                  InputDecoration(labelText: 'تعداد ورودی (${product.unit})'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: costCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: const [ThousandSeparatorInputFormatter()],
              decoration:
                  const InputDecoration(labelText: 'قیمت خرید واحد (تومان)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: supplierCtrl,
              decoration: const InputDecoration(
                labelText: 'نام تامین‌کننده (اختیاری)',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                final qty = parseIntInput(qtyCtrl.text);
                final cost = parseIntInput(costCtrl.text);
                if (qty <= 0 || cost < 0) return;
                await controller.submitPurchase(
                  product: product,
                  quantity: qty,
                  unitCost: cost,
                  supplierName: supplierCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('ثبت خرید و به‌روزرسانی میانگین موزون'),
            ),
          ],
        ),
      ),
    );
  }
}
