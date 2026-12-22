import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/db/app_database.dart';
import '../../services/excel_export_service.dart';
import '../../services/pdf_invoice_service.dart';
import '../../services/sales_query_service.dart';
import '../customers/customers_page.dart';
import 'return_form_page.dart';

class SalesPage extends GetView<HojrehController> {
  const SalesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final discountCtrl = TextEditingController();
    final paidCtrl = TextEditingController();
    final customerCtrl = TextEditingController();
    final productSearch = ''.obs;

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
                  final isCredit =
                      controller.salePaymentMethod.value == 'credit';
                  final customers = controller.customers;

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
                      TextField(
                        onChanged: (v) => productSearch.value = v.trim(),
                        decoration: const InputDecoration(
                          hintText: 'جست‌وجوی کالا با نام، کد یا بارکد...',
                          prefixIcon: Icon(Icons.search),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Builder(
                        builder: (ctx) {
                          final q = productSearch.value.toLowerCase();
                          final filteredProducts = products.where((p) {
                            if (q.isEmpty) return true;
                            return p.name.toLowerCase().contains(q) ||
                                p.code.toLowerCase().contains(q) ||
                                p.barcode.toLowerCase().contains(q);
                          }).toList();

                          if (filteredProducts.isEmpty) {
                            return const Card(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('کالایی مطابق جست‌وجو یافت نشد.'),
                              ),
                            );
                          }

                          return SizedBox(
                            height: 180,
                            child: Card(
                              child: ListView.separated(
                                itemCount: filteredProducts.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (ctx, i) {
                                  final p = filteredProducts[i];
                                  return ListTile(
                                    key: ValueKey('add_product_${p.id}'),
                                    dense: true,
                                    title: Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    subtitle: Text(
                                      'موجودی: ${formatNumber(p.stock)} | ${formatToman(p.sellPrice)}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    trailing: const Icon(
                                      Icons.add_circle_outline,
                                      size: 20,
                                    ),
                                    enabled: p.stock > 0,
                                    onTap: p.stock > 0
                                        ? () => controller.addToCart(p)
                                        : null,
                                  );
                                },
                              ),
                            ),
                          );
                        },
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
                      const SizedBox(height: 10),
                      if (isCredit) ...[
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int?>(
                                value: controller.saleCustomerId.value,
                                decoration: const InputDecoration(
                                  labelText: 'انتخاب مشتری نسیه',
                                ),
                                items: [
                                  const DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text('مشتری جدید / ثبت دستی'),
                                  ),
                                  ...customers.map(
                                    (c) => DropdownMenuItem<int?>(
                                      value: c.id,
                                      child: Text(
                                        '${c.name} (بدهی: ${formatNumber(c.balance)})',
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (v) {
                                  controller.saleCustomerId.value = v;
                                  final match = customers
                                      .firstWhereOrNull((c) => c.id == v);
                                  if (match != null) {
                                    customerCtrl.text = match.name;
                                    controller.saleCustomerName.value =
                                        match.name;
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.outlined(
                              tooltip: 'مدیریت نسیه‌ها',
                              onPressed: () =>
                                  Get.to(() => const CustomersPage()),
                              icon: const Icon(Icons.people_outline),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: paidCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: const [
                            ThousandSeparatorInputFormatter(),
                          ],
                          onChanged: (v) =>
                              controller.salePaidAmount.value = parseIntInput(v),
                          decoration: const InputDecoration(
                            labelText: 'پیش‌پرداخت (تومان)',
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: controller.saleDueDate.value ??
                                  DateTime.now().add(const Duration(days: 7)),
                              firstDate: DateTime(2020),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 3650)),
                            );
                            if (picked != null) {
                              controller.saleDueDate.value = picked;
                            }
                          },
                          icon: const Icon(Icons.event_outlined),
                          label: Text(
                            controller.saleDueDate.value == null
                                ? 'انتخاب تاریخ سررسید نسیه'
                                : 'سررسید: ${formatJalaliDate(controller.saleDueDate.value!)}',
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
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
                        inputFormatters: const [
                          ThousandSeparatorInputFormatter(),
                        ],
                        onChanged: (v) =>
                            controller.saleDiscount.value = parseIntInput(v),
                        decoration: const InputDecoration(
                          labelText: 'تخفیف (تومان)',
                        ),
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
                                  paidCtrl.clear();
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

                // Tab 2: Sales History with search, filters, sort, Excel export, PDF, full-page return
                Obx(() {
                  final list = controller.filteredSales;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                onChanged: (v) =>
                                    controller.salesQuery.value = v,
                                decoration: const InputDecoration(
                                  hintText: 'جست‌وجوی فاکتور یا مشتری...',
                                  prefixIcon: Icon(Icons.search),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton.outlined(
                              tooltip: 'خروجی Excel (مطابق فیلتر)',
                              icon: const Icon(Icons.table_view_outlined),
                              onPressed: () async {
                                final bytes =
                                    ExcelExportService.exportSales(list);
                                final dir = await getTemporaryDirectory();
                                final file =
                                    File('${dir.path}/hojreh_sales.xlsx');
                                await file.writeAsBytes(bytes);
                                await Share.shareXFiles(
                                  [XFile(file.path)],
                                  text: 'گزارش فروش حجره',
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            for (final m in const [
                              ('all', 'همه'),
                              ('cash', 'نقد'),
                              ('card', 'کارت'),
                              ('credit', 'نسیه'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: ChoiceChip(
                                  label: Text(m.$2),
                                  selected:
                                      controller.salesPaymentFilter.value ==
                                          m.$1,
                                  selectedColor: AppTheme.black,
                                  labelStyle: TextStyle(
                                    fontSize: 11,
                                    color: controller
                                                .salesPaymentFilter.value ==
                                            m.$1
                                        ? AppTheme.white
                                        : AppTheme.black,
                                  ),
                                  onSelected: (_) => controller
                                      .salesPaymentFilter.value = m.$1,
                                ),
                              ),
                            const SizedBox(width: 6),
                            DropdownButton<SalesSortField>(
                              value: controller.salesSortField.value,
                              underline: const SizedBox.shrink(),
                              items: const [
                                DropdownMenuItem(
                                  value: SalesSortField.date,
                                  child: Text('مرتب: تاریخ',
                                      style: TextStyle(fontSize: 12)),
                                ),
                                DropdownMenuItem(
                                  value: SalesSortField.amount,
                                  child: Text('مرتب: مبلغ',
                                      style: TextStyle(fontSize: 12)),
                                ),
                                DropdownMenuItem(
                                  value: SalesSortField.profit,
                                  child: Text('مرتب: سود',
                                      style: TextStyle(fontSize: 12)),
                                ),
                                DropdownMenuItem(
                                  value: SalesSortField.customer,
                                  child: Text('مرتب: مشتری',
                                      style: TextStyle(fontSize: 12)),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  controller.salesSortField.value = v;
                                }
                              },
                            ),
                            IconButton(
                              tooltip: 'معکوس کردن ترتیب',
                              icon: Icon(
                                controller.salesSortDesc.value
                                    ? Icons.arrow_downward
                                    : Icons.arrow_upward,
                                size: 18,
                              ),
                              onPressed: () => controller.salesSortDesc.value =
                                  !controller.salesSortDesc.value,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: list.isEmpty
                            ? const EmptyState(
                                icon: Icons.receipt_long_outlined,
                                message: 'فاکتوری مطابق فیلتر یافت نشد.',
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(12),
                                itemCount: list.length,
                                itemBuilder: (ctx, i) {
                                  final s = list[i];
                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    child: ListTile(
                                      title: Text(
                                        '${s.invoiceNumber} - ${s.customerName}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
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
                                            icon: const Icon(
                                              Icons.picture_as_pdf_outlined,
                                            ),
                                            onPressed: () =>
                                                _openPdfOptions(context, s),
                                          ),
                                          IconButton(
                                            tooltip: 'مرجوعی فروش',
                                            icon:
                                                const Icon(Icons.undo_outlined),
                                            onPressed: () => Get.to(
                                              () => ReturnFormPage(sale: s),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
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
}
