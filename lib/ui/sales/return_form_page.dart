import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../../data/db/app_database.dart';

class ReturnFormPage extends StatefulWidget {
  final Sale sale;

  const ReturnFormPage({super.key, required this.sale});

  @override
  State<ReturnFormPage> createState() => _ReturnFormPageState();
}

class _ReturnFormPageState extends State<ReturnFormPage> {
  final HojrehController controller = Get.find<HojrehController>();
  List<SaleItem> _returnable = [];
  SaleItem? _selected;
  final _qtyCtrl = TextEditingController(text: '1');
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await controller.repo.getSaleItems(widget.sale.id);
    final list = items.where((i) => i.quantity - i.returnedQty > 0).toList();
    setState(() {
      _returnable = list;
      _selected = list.isNotEmpty ? list.first : null;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('مرجوعی فاکتور ${widget.sale.invoiceNumber}'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _returnable.isEmpty
                ? const Center(
                    child: Text('تمام اقلام این فاکتور قبلاً مرجوع شده‌اند.'),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'مشتری: ${widget.sale.customerName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'تاریخ: ${formatJalaliDateTime(widget.sale.createdAt)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.midGray,
                                ),
                              ),
                              Text(
                                'روش پرداخت: ${paymentMethodLabel(widget.sale.paymentMethod)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.midGray,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<SaleItem>(
                        value: _selected,
                        decoration:
                            const InputDecoration(labelText: 'انتخاب قلم'),
                        items: _returnable
                            .map(
                              (i) => DropdownMenuItem(
                                value: i,
                                child: Text(
                                  '${i.productName} (قابل مرجوع: ${toPersianDigits(i.quantity - i.returnedQty)})',
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _selected = v),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _qtyCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: const [
                          ThousandSeparatorInputFormatter(),
                        ],
                        decoration:
                            const InputDecoration(labelText: 'تعداد مرجوعی'),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () async {
                          if (_selected == null) return;
                          final q = parseIntInput(_qtyCtrl.text);
                          try {
                            await controller.submitSaleReturn(
                              saleId: widget.sale.id,
                              saleItemId: _selected!.id,
                              quantity: q,
                            );
                            if (mounted) {
                              Get.back();
                              Get.snackbar('ثبت شد', 'مرجوعی با موفقیت انجام شد.');
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.toString())),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.undo_outlined),
                        label: const Text('ثبت نهایی مرجوعی'),
                      ),
                    ],
                  ),
      ),
    );
  }
}
