import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';

class SettingsPage extends GetView<HojrehController> {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = controller.settings.value;
    final nameCtrl = TextEditingController(text: s?.shopName ?? 'فروشگاه حجره');
    final phoneCtrl = TextEditingController(text: s?.phone ?? '');
    final addrCtrl = TextEditingController(text: s?.address ?? '');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'مشخصات مغازه (نمایش روی فاکتور)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'نام مغازه'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'تلفن'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addrCtrl,
                  decoration: const InputDecoration(labelText: 'آدرس'),
                  maxLines: 2,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final result = await FilePicker.platform.pickFiles(
                      type: FileType.image,
                    );
                    if (result != null && result.files.single.path != null) {
                      await controller.saveSettings(
                        shopName: nameCtrl.text,
                        phone: phoneCtrl.text,
                        address: addrCtrl.text,
                        logoPath: result.files.single.path,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('لوگو ذخیره شد.')),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('انتخاب لوگو مغازه'),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    await controller.saveSettings(
                      shopName: nameCtrl.text,
                      phone: phoneCtrl.text,
                      address: addrCtrl.text,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('مشخصات ذخیره شد.')),
                      );
                    }
                  },
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('ذخیره مشخصات'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'پشتیبان‌گیری و بازیابی (آفلاین)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 8),
                const Text(
                  'از تمام کالاها، خریدها، فروش‌ها، مرجوعی‌ها و تنظیمات فایل JSON ساخته می‌شود.',
                  style: TextStyle(fontSize: 12, color: AppTheme.midGray),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final jsonStr = await controller.backup.exportToJson();
                    final dir = await getTemporaryDirectory();
                    final file = File('${dir.path}/hojreh_backup.json');
                    await file.writeAsString(jsonStr);
                    await Share.shareXFiles(
                      [XFile(file.path)],
                      text: 'پشتیبان اپلیکیشن حجره',
                    );
                  },
                  icon: const Icon(Icons.backup_outlined),
                  label: const Text('تهیه و اشتراک فایل پشتیبان'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final result = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['json'],
                    );
                    if (result == null || result.files.single.path == null) {
                      return;
                    }
                    final content =
                        await File(result.files.single.path!).readAsString();
                    await controller.backup.importFromJson(content);
                    await controller.refreshAll();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('اطلاعات با موفقیت بازیابی شد.'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.restore_outlined),
                  label: const Text('بازیابی از فایل JSON'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
