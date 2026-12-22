import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../../data/db/app_database.dart';
import '../categories/categories_page.dart';

class ProductFormPage extends StatefulWidget {
  final Product? existing;

  const ProductFormPage({super.key, this.existing});

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final HojrehController controller = Get.find<HojrehController>();
  late final TextEditingController nameCtrl;
  late final TextEditingController codeCtrl;
  late final TextEditingController barcodeCtrl;
  late final TextEditingController unitCtrl;
  late final TextEditingController buyCtrl;
  late final TextEditingController sellCtrl;
  late final TextEditingController stockCtrl;
  late final TextEditingController minStockCtrl;
  late String selectedCategory;
  late String imagePath;

  final _moneyFormatter = const ThousandSeparatorInputFormatter();

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    nameCtrl = TextEditingController(text: e?.name ?? '');
    codeCtrl = TextEditingController(text: e?.code ?? '');
    barcodeCtrl = TextEditingController(text: e?.barcode ?? '');
    unitCtrl = TextEditingController(text: e?.unit ?? 'عدد');
    buyCtrl = TextEditingController(
      text: e != null ? formatNumber(e.buyPrice, persianDigits: false) : '',
    );
    sellCtrl = TextEditingController(
      text: e != null ? formatNumber(e.sellPrice, persianDigits: false) : '',
    );
    stockCtrl = TextEditingController(
      text: e != null ? formatNumber(e.stock, persianDigits: false) : '0',
    );
    minStockCtrl = TextEditingController(
      text: e != null ? formatNumber(e.minStock, persianDigits: false) : '5',
    );
    imagePath = e?.imagePath ?? '';

    final cats = controller.categories.map((c) => c.name).toList();
    if (e != null && cats.contains(e.category)) {
      selectedCategory = e.category;
    } else if (cats.isNotEmpty) {
      selectedCategory = cats.first;
    } else {
      selectedCategory = 'عمومی';
    }
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    codeCtrl.dispose();
    barcodeCtrl.dispose();
    unitCtrl.dispose();
    buyCtrl.dispose();
    sellCtrl.dispose();
    stockCtrl.dispose();
    minStockCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: 800,
    );
    if (picked == null) return;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'product_images'));
    if (!await dir.exists()) await dir.create(recursive: true);
    final dest = p.join(
      dir.path,
      'prod_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await File(picked.path).copy(dest);
    setState(() => imagePath = dest);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEdit ? 'ویرایش کالا' : 'افزودن کالای جدید'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Optional photo section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    if (imagePath.isNotEmpty && File(imagePath).existsSync())
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(imagePath),
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Container(
                        height: 90,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppTheme.softGray,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.borderGray),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.image_outlined,
                            size: 36,
                            color: AppTheme.midGray,
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined, size: 18),
                            label: const Text('دوربین'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined,
                                size: 18),
                            label: const Text('گالری'),
                          ),
                        ),
                        if (imagePath.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'حذف عکس',
                            onPressed: () => setState(() => imagePath = ''),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'نام کالا'),
            ),
            const SizedBox(height: 12),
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
                    keyboardType: TextInputType.text,
                    decoration: const InputDecoration(labelText: 'بارکد'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Obx(() {
              final catNames =
                  controller.categories.map((c) => c.name).toList();
              if (catNames.isEmpty) catNames.add('عمومی');
              if (!catNames.contains(selectedCategory)) {
                selectedCategory = catNames.first;
              }
              return Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(labelText: 'دسته‌بندی'),
                      items: catNames
                          .map((name) => DropdownMenuItem(
                                value: name,
                                child: Text(name),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => selectedCategory = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'مدیریت دسته‌بندی‌ها',
                    onPressed: () => Get.to(() => const CategoriesPage()),
                    icon: const Icon(Icons.category_outlined),
                  ),
                ],
              );
            }),
            const SizedBox(height: 12),
            TextField(
              controller: unitCtrl,
              decoration: const InputDecoration(labelText: 'واحد'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: buyCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_moneyFormatter],
                    decoration:
                        const InputDecoration(labelText: 'قیمت خرید (تومان)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: sellCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_moneyFormatter],
                    decoration:
                        const InputDecoration(labelText: 'قیمت فروش (تومان)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: stockCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_moneyFormatter],
                    decoration: const InputDecoration(labelText: 'موجودی'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: minStockCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_moneyFormatter],
                    decoration:
                        const InputDecoration(labelText: 'حداقل موجودی'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await controller.saveProduct(
                  existing: widget.existing,
                  name: nameCtrl.text,
                  code: codeCtrl.text,
                  barcode: barcodeCtrl.text,
                  category: selectedCategory,
                  unit: unitCtrl.text,
                  buyPrice: parseIntInput(buyCtrl.text),
                  sellPrice: parseIntInput(sellCtrl.text),
                  stock: parseIntInput(stockCtrl.text),
                  minStock: parseIntInput(minStockCtrl.text, fallback: 5),
                  imagePath: imagePath,
                );
                if (mounted) Get.back();
              },
              icon: const Icon(Icons.save_outlined),
              label: Text(isEdit ? 'ذخیره تغییرات' : 'ثبت کالا'),
            ),
          ],
        ),
      ),
    );
  }
}
