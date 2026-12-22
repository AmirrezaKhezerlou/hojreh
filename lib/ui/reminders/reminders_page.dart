import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';

class RemindersPage extends GetView<HojrehController> {
  final String? prefillTitle;
  final int? prefillCustomerId;

  const RemindersPage({
    super.key,
    this.prefillTitle,
    this.prefillCustomerId,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('یادآورها')),
        body: Obx(() {
          final list = controller.reminders;
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none_outlined,
              message: 'یادآوری ثبت نشده است.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (ctx, i) {
              final r = list[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: Checkbox(
                    value: r.isDone,
                    activeColor: AppTheme.black,
                    onChanged: (_) => controller.toggleReminderDone(r),
                  ),
                  title: Text(
                    r.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      decoration: r.isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: Text(
                    '${formatJalaliDateTime(r.scheduledAt)} | ${repeatTypeLabel(r.repeatType)}${r.description.isNotEmpty ? '\n${r.description}' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.darkGray,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => controller.deleteReminder(r.id),
                  ),
                ),
              );
            },
          );
        }),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Get.to(
            () => ReminderFormPage(
              prefillTitle: prefillTitle,
              prefillCustomerId: prefillCustomerId,
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text('یادآور جدید'),
        ),
      ),
    );
  }
}

class ReminderFormPage extends StatefulWidget {
  final String? prefillTitle;
  final int? prefillCustomerId;

  const ReminderFormPage({
    super.key,
    this.prefillTitle,
    this.prefillCustomerId,
  });

  @override
  State<ReminderFormPage> createState() => _ReminderFormPageState();
}

class _ReminderFormPageState extends State<ReminderFormPage> {
  final HojrehController controller = Get.find<HojrehController>();
  late final TextEditingController titleCtrl;
  final descCtrl = TextEditingController();
  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay selectedTime = const TimeOfDay(hour: 10, minute: 0);
  String repeatType = 'none';

  @override
  void initState() {
    super.initState();
    titleCtrl = TextEditingController(text: widget.prefillTitle ?? '');
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final combined = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('افزودن یادآور')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'عنوان یادآور'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'توضیحات'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 3650)),
                      );
                      if (picked != null) {
                        setState(() => selectedDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(formatJalaliDate(selectedDate)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: selectedTime,
                      );
                      if (picked != null) {
                        setState(() => selectedTime = picked);
                      }
                    },
                    icon: const Icon(Icons.access_time_outlined, size: 18),
                    label: Text(
                      toPersianDigits(
                        '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: repeatType,
              decoration: const InputDecoration(labelText: 'تکرار'),
              items: const [
                DropdownMenuItem(value: 'none', child: Text('بدون تکرار')),
                DropdownMenuItem(value: 'daily', child: Text('روزانه')),
                DropdownMenuItem(value: 'weekly', child: Text('هفتگی')),
                DropdownMenuItem(value: 'monthly', child: Text('ماهانه')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => repeatType = v);
              },
            ),
            const SizedBox(height: 8),
            Text(
              'زمان اعلان: ${formatJalaliDateTime(combined)}',
              style: const TextStyle(fontSize: 12, color: AppTheme.midGray),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await controller.addReminder(
                  title: titleCtrl.text,
                  description: descCtrl.text,
                  scheduledAt: combined,
                  repeatType: repeatType,
                  customerId: widget.prefillCustomerId,
                );
                if (mounted) Get.back();
              },
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('ذخیره یادآور'),
            ),
          ],
        ),
      ),
    );
  }
}
