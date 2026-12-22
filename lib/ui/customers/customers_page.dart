import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/db/app_database.dart';
import '../../services/excel_export_service.dart';
import '../reminders/reminders_page.dart';

class CustomersPage extends GetView<HojrehController> {
  const CustomersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final onlyOverdue = false.obs;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مدیریت نسیه و مشتریان'),
          actions: [
            IconButton(
              tooltip: 'خروجی Excel نسیه',
              icon: const Icon(Icons.table_view_outlined),
              onPressed: () async {
                final list = onlyOverdue.value
                    ? controller.overdueCustomers
                    : controller.customers.toList();
                final bytes = ExcelExportService.exportCreditCustomers(list);
                final dir = await getTemporaryDirectory();
                final file = File('${dir.path}/hojreh_credit.xlsx');
                await file.writeAsBytes(bytes);
                await Share.shareXFiles(
                  [XFile(file.path)],
                  text: 'گزارش نسیه حجره',
                );
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Obx(
              () => Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('همه (مرتب بر اساس بدهی)'),
                      selected: !onlyOverdue.value,
                      selectedColor: AppTheme.black,
                      labelStyle: TextStyle(
                        color:
                            !onlyOverdue.value ? AppTheme.white : AppTheme.black,
                      ),
                      onSelected: (_) => onlyOverdue.value = false,
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(
                        'سررسیدگذشته‌ها (${toPersianDigits(controller.overdueCustomers.length)})',
                      ),
                      selected: onlyOverdue.value,
                      selectedColor: AppTheme.black,
                      labelStyle: TextStyle(
                        color:
                            onlyOverdue.value ? AppTheme.white : AppTheme.black,
                      ),
                      onSelected: (_) => onlyOverdue.value = true,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Obx(() {
                final list = onlyOverdue.value
                    ? controller.overdueCustomers
                    : controller.customers.toList();
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.people_outline,
                    message: 'مشتری‌ای در این لیست وجود ندارد.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: list.length,
                  itemBuilder: (ctx, i) {
                    final c = list[i];
                    final overLimit =
                        c.creditLimit > 0 && c.balance > c.creditLimit;
                    final now = DateTime.now();
                    final isOverdue = c.balance > 0 &&
                        c.dueDate != null &&
                        c.dueDate!
                            .isBefore(DateTime(now.year, now.month, now.day));

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(
                          c.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'تلفن: ${c.phone.isEmpty ? '-' : c.phone}\n'
                          'بدهی: ${formatToman(c.balance)}'
                          '${c.dueDate != null ? ' | سررسید: ${formatJalaliDate(c.dueDate!)}' : ''}'
                          '${overLimit ? '\nهشدار: بیش از سقف اعتبار' : ''}'
                          '${isOverdue ? '\nهشدار: سررسید گذشته' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.darkGray,
                          ),
                        ),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_left),
                        onTap: () =>
                            Get.to(() => CustomerDetailPage(customerId: c.id)),
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Get.to(() => const CustomerFormPage()),
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('مشتری جدید'),
        ),
      ),
    );
  }
}

class CustomerFormPage extends StatefulWidget {
  final Customer? existing;

  const CustomerFormPage({super.key, this.existing});

  @override
  State<CustomerFormPage> createState() => _CustomerFormPageState();
}

class _CustomerFormPageState extends State<CustomerFormPage> {
  final HojrehController controller = Get.find<HojrehController>();
  late final TextEditingController nameCtrl;
  late final TextEditingController phoneCtrl;
  late final TextEditingController addrCtrl;
  late final TextEditingController limitCtrl;
  DateTime? dueDate;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    nameCtrl = TextEditingController(text: e?.name ?? '');
    phoneCtrl = TextEditingController(text: e?.phone ?? '');
    addrCtrl = TextEditingController(text: e?.address ?? '');
    limitCtrl = TextEditingController(
      text: e != null && e.creditLimit > 0
          ? formatNumber(e.creditLimit, persianDigits: false)
          : '',
    );
    dueDate = e?.dueDate;
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    phoneCtrl.dispose();
    addrCtrl.dispose();
    limitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.existing == null ? 'مشتری جدید' : 'ویرایش مشتری'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'نام مشتری'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'شماره تلفن'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: addrCtrl,
              decoration: const InputDecoration(labelText: 'آدرس'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: limitCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: const [ThousandSeparatorInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'سقف اعتبار (تومان - ۰ یعنی بدون سقف)',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: dueDate ?? DateTime.now().add(const Duration(days: 7)),
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 3650)),
                );
                if (picked != null) setState(() => dueDate = picked);
              },
              icon: const Icon(Icons.event_outlined),
              label: Text(
                dueDate == null
                    ? 'انتخاب تاریخ سررسید'
                    : 'سررسید: ${formatJalaliDate(dueDate!)}',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await controller.saveCustomer(
                  existing: widget.existing,
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
                  address: addrCtrl.text,
                  creditLimit: parseIntInput(limitCtrl.text),
                  dueDate: dueDate,
                );
                if (mounted) Get.back();
              },
              icon: const Icon(Icons.save_outlined),
              label: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
  }
}

class CustomerDetailPage extends StatefulWidget {
  final int customerId;

  const CustomerDetailPage({super.key, required this.customerId});

  @override
  State<CustomerDetailPage> createState() => _CustomerDetailPageState();
}

class _CustomerDetailPageState extends State<CustomerDetailPage> {
  final HojrehController controller = Get.find<HojrehController>();
  List<CustomerLedgerEntry> _ledger = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLedger();
  }

  Future<void> _loadLedger() async {
    final entries = await controller.repo.getCustomerLedger(widget.customerId);
    setState(() {
      _ledger = entries;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final customer = controller.customers
          .firstWhereOrNull((c) => c.id == widget.customerId);
      if (customer == null) {
        return const Scaffold(body: Center(child: Text('مشتری یافت نشد.')));
      }

      final smsText =
          'سلام ${customer.name} عزیز،\nمانده حساب نسیه شما نزد ${controller.settings.value?.shopName ?? 'فروشگاه حجره'} برابر با ${formatToman(customer.balance)} است.'
          '${customer.dueDate != null ? '\nتاریخ سررسید: ${formatJalaliDate(customer.dueDate!)}' : ''}'
          '\nبا سپاس.';

      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: Text(customer.name),
            actions: [
              IconButton(
                tooltip: 'ویرایش مشتری',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () =>
                    Get.to(() => CustomerFormPage(existing: customer)),
              ),
            ],
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'مانده بدهی: ${formatToman(customer.balance)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (customer.creditLimit > 0)
                              Text(
                                'سقف اعتبار: ${formatToman(customer.creditLimit)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.midGray,
                                ),
                              ),
                            if (customer.creditLimit > 0 &&
                                customer.balance > customer.creditLimit)
                              const Padding(
                                padding: EdgeInsets.only(top: 6),
                                child: Text(
                                  'هشدار: بدهی از سقف اعتبار بیشتر است.',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            if (customer.dueDate != null)
                              Text(
                                'سررسید: ${formatJalaliDate(customer.dueDate!)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.darkGray,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _openPaymentDialog(context, customer),
                            icon: const Icon(Icons.payments_outlined),
                            label: const Text('تسویه جزئی / کامل'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Get.to(
                              () => ReminderFormPage(
                                prefillTitle: 'پیگیری نسیه ${customer.name}',
                                prefillCustomerId: customer.id,
                              ),
                            ),
                            icon: const Icon(Icons.notifications_outlined),
                            label: const Text('اتصال به یادآور'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: smsText),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'متن پیامک یادآوری کپی شد.',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.sms_outlined),
                            label: const Text('کپی متن پیامک'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Share.share(smsText),
                            icon: const Icon(Icons.share_outlined),
                            label: const Text('اشتراک صورت‌حساب'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'گردش حساب',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    if (_ledger.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('گردشی ثبت نشده است.'),
                        ),
                      )
                    else
                      ..._ledger.map((e) {
                        final isDebt = e.amount > 0;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(e.description),
                            subtitle: Text(
                              formatJalaliDateTime(e.createdAt),
                              style: const TextStyle(fontSize: 11),
                            ),
                            trailing: Text(
                              '${isDebt ? '+' : ''}${formatToman(e.amount)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
        ),
      );
    });
  }

  void _openPaymentDialog(BuildContext context, Customer customer) {
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController(text: 'دریافت وجه / تسویه نسیه');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ثبت پرداخت / تسویه'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: const [ThousandSeparatorInputFormatter()],
              decoration: const InputDecoration(labelText: 'مبلغ (تومان)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'توضیح'),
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
              final amt = parseIntInput(amountCtrl.text);
              if (amt <= 0) return;
              await controller.recordCustomerPayment(
                customerId: customer.id,
                amount: amt,
                description: descCtrl.text,
              );
              await _loadLedger();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
  }
}
