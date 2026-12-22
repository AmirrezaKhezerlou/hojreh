import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/db/app_database.dart';

class ProductsPage extends GetView<HojrehController> {
  const ProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final query = ''.obs;

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (v) => query.value = v.trim(),
              decoration: const InputDecoration(
                hintText: 'جستجو با نام، کد یا بارکد...',
                prefixIcon: Icon(Icons.search),
              ),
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
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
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
                            'موجودی: ${toPersianDigits(p.stock)} ${p.unit}${isLow ? ' (کمبود)' : ''}',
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
                                _openProductSheet(context, existing: p);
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
        onPressed: () => _openProductSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('کالای جدید'),
      ),
    );
  }

  void _openProductSheet(BuildContext context, {Product? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');
    final catCtrl = TextEditingController(text: existing?.category ?? 'عمومی');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'عدد');
    final buyCtrl = TextEditingController(
      text: existing != null ? existing.buyPrice.toString() : '',
    );
    final sellCtrl = TextEditingController(
      text: existing != null ? existing.sellPrice.toString() : '',
    );
    final stockCtrl = TextEditingController(
      text: existing != null ? existing.stock.toString() : '0',
    );
    final minStockCtrl = TextEditingController(
      text: existing != null ? existing.minStock.toString() : '5',
    );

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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing == null ? 'افزودن کالا' : 'ویرایش کالا',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'نام کالا'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: codeCtrl,
                      decoration: const InputDecoration(labelText: 'کد کالا'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: barcodeCtrl,
                      decoration: const InputDecoration(labelText: 'بارکد'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: catCtrl,
                      decoration: const InputDecoration(labelText: 'دسته'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: unitCtrl,
                      decoration: const InputDecoration(labelText: 'واحد'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: buyCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'قیمت خرید (تومان)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: sellCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'قیمت فروش (تومان)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'موجودی'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: minStockCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'حداقل موجودی'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  await controller.saveProduct(
                    existing: existing,
                    name: nameCtrl.text,
                    code: codeCtrl.text,
                    barcode: barcodeCtrl.text,
                    category: catCtrl.text,
                    unit: unitCtrl.text,
                    buyPrice: parseIntInput(buyCtrl.text),
                    sellPrice: parseIntInput(sellCtrl.text),
                    stock: parseIntInput(stockCtrl.text),
                    minStock: parseIntInput(minStockCtrl.text, fallback: 5),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('ذخیره'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPurchaseSheet(BuildContext context, Product product) {
    final qtyCtrl = TextEditingController(text: '1');
    final costCtrl =
        TextEditingController(text: product.buyPrice.toString());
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
              decoration:
                  InputDecoration(labelText: 'تعداد ورودی (${product.unit})'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: costCtrl,
              keyboardType: TextInputType.number,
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
