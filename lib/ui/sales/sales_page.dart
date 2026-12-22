import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/db/app_database.dart';
import '../../services/pdf_invoice_service.dart';

class SalesPage extends GetView<HojrehController> {
  const SalesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final discountCtrl = TextEditingController();
    final customerCtrl = TextEditingController();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const Material(
            color: AppTheme.white,
            child: TabBar(
              labelColor: AppTheme.black,
              unselectedLabelColor: AppTheme.midGray,
              indicatorColor: AppTheme.black,
              tabs: [
                Tab(text: 'ثبت فروش جدید'),
                Tab(text: 'فاکتورها و مرجوعی'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                // Tab 1: Cart & Checkout
                Obx(() {
                  final products = controller.products;
                  final cart = controller.saleCart;

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text(
                        'انتخاب کالا برای افزودن به سبد',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (products.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('ابتدا از تب کالاها، کالا اضافه کنید.'),
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: products.map((p) {
                            return ActionChip(
                              key: ValueKey('add_product_${p.id}'),
                              backgroundColor: AppTheme.white,
                              side: const BorderSide(color: AppTheme.borderGray),
                              label: Text(
                                '${p.name} (${toPersianDigits(p.stock)})',
                                style: const TextStyle(color: AppTheme.black),
                              ),
                              onPressed: p.stock > 0
                                  ? () => controller.addToCart(p)
                                  : null,
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 16),
                      const Text(
                        'سبد فروش',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (cart.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('سبد فروش خالی است.'),
                          ),
                        )
                      else
                        ...cart.map((entry) {
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(entry.product.name),
                              subtitle: Text(
                                '${formatToman(entry.unitPrice)} × ${toPersianDigits(entry.quantity)} = ${formatToman(entry.lineTotal)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove),
                                    onPressed: () => controller.updateCartQty(
                                      entry.product.id,
                                      entry.quantity - 1,
                                    ),
                                  ),
                                  Text(toPersianDigits(entry.quantity)),
                                  IconButton(
                                    icon: const Icon(Icons.add),
                                    onPressed: () => controller.updateCartQty(
                                      entry.product.id,
                                      entry.quantity + 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('customer_name_field'),
                        controller: customerCtrl,
                        onChanged: (v) => controller.saleCustomerName.value = v,
                        decoration: const InputDecoration(
                          labelText: 'نام مشتری',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const ValueKey('discount_field'),
                        controller: discountCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (v) =>
                            controller.saleDiscount.value = parseIntInput(v),
                        decoration: const InputDecoration(
                          labelText: 'تخفیف (تومان)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (final method in const ['cash', 'card', 'credit'])
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                child: ChoiceChip(
                                  label: Center(
                                    child: Text(paymentMethodLabel(method)),
                                  ),
                                  selected:
                                      controller.salePaymentMethod.value ==
                                          method,
                                  selectedColor: AppTheme.black,
                                  labelStyle: TextStyle(
                                    color: controller.salePaymentMethod.value ==
                                            method
                                        ? AppTheme.white
                                        : AppTheme.black,
                                  ),
                                  onSelected: (_) => controller
                                      .salePaymentMethod.value = method,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'مبلغ قابل پرداخت:',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                formatToman(controller.cartNetTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        key: const ValueKey('checkout_button'),
                        onPressed: cart.isEmpty
                            ? null
                            : () async {
                                try {
                                  await controller.checkoutSale();
                                  discountCtrl.clear();
                                  customerCtrl.clear();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('فاکتور فروش ثبت شد.'),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.toString())),
                                    );
                                  }
                                }
                              },
                        icon: const Icon(Icons.check),
                        label: const Text('ثبت نهایی فروش'),
                      ),
                    ],
                  );
                }),

                // Tab 2: Sales History + PDF + Returns
                Obx(() {
                  final sales = controller.sales;
                  if (sales.isEmpty) {
                    return const EmptyState(
                      icon: Icons.receipt_long_outlined,
                      message: 'هنوز فاکتور فروشی ثبت نشده است.',
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: sales.length,
                    itemBuilder: (ctx, i) {
                      final s = sales[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(
                            '${s.invoiceNumber} - ${s.customerName}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${formatJalaliDateTime(s.createdAt)} | ${paymentMethodLabel(s.paymentMethod)}\nمبلغ: ${formatToman(s.totalAmount)} | سود: ${formatToman(s.totalProfit)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'چاپ فاکتور PDF',
                                icon: const Icon(Icons.picture_as_pdf_outlined),
                                onPressed: () => _openPdfOptions(context, s),
                              ),
                              IconButton(
                                tooltip: 'مرجوعی فروش',
                                icon: const Icon(Icons.undo_outlined),
                                onPressed: () =>
                                    _openReturnDialog(context, s),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPdfOptions(BuildContext context, Sale sale) async {
    final format = await showDialog<PdfPageFormat>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('انتخاب اندازه فاکتور'),
        content: const Text('قالب PDF مورد نظر را انتخاب کنید:'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, PdfPageFormat.a5),
            child: const Text('A5'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, PdfPageFormat.a4),
            child: const Text('A4'),
          ),
        ],
      ),
    );
    if (format == null) return;

    final items = await controller.repo.getSaleItems(sale.id);
    final settings = await controller.repo.getSettings();
    final bytes = await PdfInvoiceService.buildSaleInvoice(
      sale: sale,
      items: items,
      settings: settings,
      format: format,
    );

    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text('پیش‌نمایش فاکتور ${sale.invoiceNumber}')),
          body: PdfPreview(
            build: (_) async => bytes,
            allowSharing: true,
            allowPrinting: true,
            canChangePageFormat: false,
          ),
        ),
      ),
    );
  }

  Future<void> _openReturnDialog(BuildContext context, Sale sale) async {
    final items = await controller.repo.getSaleItems(sale.id);
    final returnable =
        items.where((i) => i.quantity - i.returnedQty > 0).toList();

    if (!context.mounted) return;
    if (returnable.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تمام اقلام این فاکتور مرجوع شده‌اند.')),
      );
      return;
    }

    var selected = returnable.first;
    final qtyCtrl = TextEditingController(text: '1');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('مرجوعی فاکتور ${sale.invoiceNumber}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<SaleItem>(
                value: selected,
                items: returnable
                    .map(
                      (i) => DropdownMenuItem(
                        value: i,
                        child: Text(
                          '${i.productName} (قابل مرجوع: ${toPersianDigits(i.quantity - i.returnedQty)})',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => selected = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'تعداد مرجوعی'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () async {
                final q = parseIntInput(qtyCtrl.text);
                try {
                  await controller.submitSaleReturn(
                    saleId: sale.id,
                    saleItemId: selected.id,
                    quantity: q,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.toString())),
                    );
                  }
                }
              },
              child: const Text('ثبت مرجوعی'),
            ),
          ],
        ),
      ),
    );
  }
}
