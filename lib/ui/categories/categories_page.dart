import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../../data/db/app_database.dart';

class CategoriesPage extends GetView<HojrehController> {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final nameCtrl = TextEditingController();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('مدیریت دسته‌بندی‌ها')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: nameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'نام دسته‌بندی جدید'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) return;
                      await controller.addCategory(name);
                      nameCtrl.clear();
                    },
                    child: const Text('افزودن'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                final cats = controller.categories;
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: cats.length,
                  itemBuilder: (ctx, i) {
                    final cat = cats[i];
                    final count = controller.products
                        .where((p) => p.category == cat.name)
                        .length;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(
                          cat.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${toPersianDigits(count)} کالا',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.midGray,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'ویرایش نام',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _renameDialog(context, cat),
                            ),
                            IconButton(
                              tooltip: 'حذف',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () =>
                                  _deleteWithTransfer(context, cat, count),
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
      ),
    );
  }

  void _renameDialog(BuildContext context, Category cat) {
    final ctrl = TextEditingController(text: cat.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ویرایش نام دسته‌بندی'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'نام جدید'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () async {
              await controller.renameCategory(cat, ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteWithTransfer(
    BuildContext context,
    Category cat,
    int productCount,
  ) async {
    if (productCount == 0) {
      await controller.deleteCategory(cat);
      return;
    }

    final others = controller.categories
        .where((c) => c.id != cat.id)
        .map((c) => c.name)
        .toList();

    if (!context.mounted) return;
    if (others.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'این دسته دارای کالا است و دسته دیگری برای انتقال وجود ندارد.',
          ),
        ),
      );
      return;
    }

    var target = others.first;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('انتقال کالاهای «${cat.name}»'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'این دسته دارای ${toPersianDigits(productCount)} کالا است. برای حذف، ابتدا دسته مقصد را انتخاب کنید:',
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: target,
                items: others
                    .map((n) => DropdownMenuItem(value: n, child: Text(n)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => target = v);
                },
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
                await controller.deleteCategory(cat, moveToCategory: target);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('انتقال و حذف'),
            ),
          ],
        ),
      ),
    );
  }
}
