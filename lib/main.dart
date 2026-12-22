import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'dart:convert';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HojrehApp());
}

class HojrehApp extends StatelessWidget {
  const HojrehApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'حجره',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F8F7),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
          backgroundColor: Color(0xFF0F766E),
          foregroundColor: Colors.white,
        ),
        cardTheme: CardTheme(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          color: Colors.white,
        ),
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const HomeShell(),
    );
  }
}

// ---------- Formatters ----------

final _numFormat = NumberFormat('#,###');

String formatMoney(num value) => '${_numFormat.format(value.round())} تومان';

String formatDateShort(DateTime dt) {
  final y = dt.year.toString();
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '$y/$m/$d - $hh:$mm';
}

// ---------- Models ----------

class Product {
  final String id;
  final String name;
  final double buyPrice;
  final double sellPrice;
  final int stock;
  final String unit;
  final int minStock;

  Product({
    required this.id,
    required this.name,
    required this.buyPrice,
    required this.sellPrice,
    required this.stock,
    this.unit = 'عدد',
    this.minStock = 5,
  });

  bool get isLowStock => stock <= minStock;

  Product copyWith({
    String? name,
    double? buyPrice,
    double? sellPrice,
    int? stock,
    String? unit,
    int? minStock,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      buyPrice: buyPrice ?? this.buyPrice,
      sellPrice: sellPrice ?? this.sellPrice,
      stock: stock ?? this.stock,
      unit: unit ?? this.unit,
      minStock: minStock ?? this.minStock,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'buyPrice': buyPrice,
        'sellPrice': sellPrice,
        'stock': stock,
        'unit': unit,
        'minStock': minStock,
      };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as String,
        name: json['name'] as String,
        buyPrice: (json['buyPrice'] as num).toDouble(),
        sellPrice: (json['sellPrice'] as num).toDouble(),
        stock: (json['stock'] as num).toInt(),
        unit: (json['unit'] as String?) ?? 'عدد',
        minStock: (json['minStock'] as num?)?.toInt() ?? 5,
      );
}

enum TransactionType { sale, expense }

class StoreTransaction {
  final String id;
  final TransactionType type;
  final String title;
  final double amount;
  final double profit;
  final int quantity;
  final String? productId;
  final DateTime date;
  final String note;

  StoreTransaction({
    required this.id,
    required this.type,
    required this.title,
    required this.amount,
    this.profit = 0,
    this.quantity = 1,
    this.productId,
    required this.date,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'amount': amount,
        'profit': profit,
        'quantity': quantity,
        'productId': productId,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory StoreTransaction.fromJson(Map<String, dynamic> json) =>
      StoreTransaction(
        id: json['id'] as String,
        type: json['type'] == 'expense'
            ? TransactionType.expense
            : TransactionType.sale,
        title: json['title'] as String,
        amount: (json['amount'] as num).toDouble(),
        profit: (json['profit'] as num?)?.toDouble() ?? 0,
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        productId: json['productId'] as String?,
        date: DateTime.parse(json['date'] as String),
        note: (json['note'] as String?) ?? '',
      );
}

// ---------- Home Shell ----------

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _productsKey = 'hojreh_products_v1';
  static const _txKey = 'hojreh_transactions_v1';

  int _selectedIndex = 0;
  bool _loading = true;
  List<Product> _products = [];
  List<StoreTransaction> _transactions = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final pRaw = prefs.getString(_productsKey);
    final tRaw = prefs.getString(_txKey);

    if (pRaw != null) {
      final list = jsonDecode(pRaw) as List<dynamic>;
      _products = list
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      _products = [
        Product(
          id: 'p1',
          name: 'برنج ایرانی هاشمی',
          buyPrice: 95000,
          sellPrice: 115000,
          stock: 20,
          unit: 'کیلو',
        ),
        Product(
          id: 'p2',
          name: 'روغن سرخ‌کردنی ۱ لیتری',
          buyPrice: 68000,
          sellPrice: 82000,
          stock: 4,
          unit: 'عدد',
        ),
        Product(
          id: 'p3',
          name: 'چای سیاه ممتاز ۵۰۰ گرمی',
          buyPrice: 140000,
          sellPrice: 175000,
          stock: 12,
          unit: 'بسته',
        ),
      ];
    }

    if (tRaw != null) {
      final list = jsonDecode(tRaw) as List<dynamic>;
      _transactions = list
          .map((e) => StoreTransaction.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _productsKey,
      jsonEncode(_products.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _txKey,
      jsonEncode(_transactions.map((e) => e.toJson()).toList()),
    );
  }

  void _addOrUpdateProduct(Product product) {
    setState(() {
      final idx = _products.indexWhere((p) => p.id == product.id);
      if (idx >= 0) {
        _products[idx] = product;
      } else {
        _products.insert(0, product);
      }
    });
    _saveData();
  }

  void _deleteProduct(String id) {
    setState(() {
      _products.removeWhere((p) => p.id == id);
    });
    _saveData();
  }

  void _recordSale(Product product, int qty, String note) {
    final total = product.sellPrice * qty;
    final profit = (product.sellPrice - product.buyPrice) * qty;
    final tx = StoreTransaction(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: TransactionType.sale,
      title: 'فروش ${product.name}',
      amount: total,
      profit: profit,
      quantity: qty,
      productId: product.id,
      date: DateTime.now(),
      note: note,
    );

    setState(() {
      final idx = _products.indexWhere((p) => p.id == product.id);
      if (idx >= 0) {
        final newStock = (_products[idx].stock - qty).clamp(0, 999999);
        _products[idx] = _products[idx].copyWith(stock: newStock);
      }
      _transactions.insert(0, tx);
    });
    _saveData();
  }

  void _recordExpense(String title, double amount, String note) {
    final tx = StoreTransaction(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: TransactionType.expense,
      title: title,
      amount: amount,
      profit: 0,
      quantity: 1,
      date: DateTime.now(),
      note: note,
    );
    setState(() {
      _transactions.insert(0, tx);
    });
    _saveData();
  }

  void _deleteTransaction(String id) {
    setState(() {
      _transactions.removeWhere((t) => t.id == id);
    });
    _saveData();
  }

  Future<void> _clearAllData() async {
    setState(() {
      _products.clear();
      _transactions.clear();
    });
    await _saveData();
  }

  void _openProductDialog([Product? existing]) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final buyCtrl = TextEditingController(
      text: existing != null ? existing.buyPrice.round().toString() : '',
    );
    final sellCtrl = TextEditingController(
      text: existing != null ? existing.sellPrice.round().toString() : '',
    );
    final stockCtrl = TextEditingController(
      text: existing != null ? existing.stock.toString() : '',
    );
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'عدد');
    final minStockCtrl = TextEditingController(
      text: existing != null ? existing.minStock.toString() : '5',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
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
                  existing == null ? 'افزودن کالای جدید' : 'ویرایش کالا',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'نام کالا',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: buyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'قیمت خرید (تومان)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: sellCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'قیمت فروش (تومان)',
                          border: OutlineInputBorder(),
                        ),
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
                        decoration: const InputDecoration(
                          labelText: 'موجودی',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(
                          labelText: 'واحد (عدد/کیلو)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: minStockCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'حداقل موجودی برای هشدار',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final buy = double.tryParse(buyCtrl.text.trim()) ?? 0;
                    final sell = double.tryParse(sellCtrl.text.trim()) ?? 0;
                    final stock = int.tryParse(stockCtrl.text.trim()) ?? 0;
                    final minStock =
                        int.tryParse(minStockCtrl.text.trim()) ?? 5;
                    final unit = unitCtrl.text.trim().isEmpty
                        ? 'عدد'
                        : unitCtrl.text.trim();

                    if (name.isEmpty) return;

                    _addOrUpdateProduct(
                      Product(
                        id: existing?.id ??
                            DateTime.now().microsecondsSinceEpoch.toString(),
                        name: name,
                        buyPrice: buy,
                        sellPrice: sell,
                        stock: stock,
                        unit: unit,
                        minStock: minStock,
                      ),
                    );
                    Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.save),
                  label: Text(existing == null ? 'ثبت کالا' : 'ذخیره تغییرات'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openSaleDialog([Product? preselected]) {
    if (_products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ابتدا حداقل یک کالا اضافه کنید.')),
      );
      return;
    }

    Product selected = preselected ?? _products.first;
    final qtyCtrl = TextEditingController(text: '1');
    final noteCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
            final total = selected.sellPrice * qty;
            return Padding(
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
                  const Text(
                    'ثبت فروش جدید',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<Product>(
                    value: selected,
                    decoration: const InputDecoration(
                      labelText: 'انتخاب کالا',
                      border: OutlineInputBorder(),
                    ),
                    items: _products
                        .map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text('${p.name} (موجودی: ${p.stock})'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setModalState(() => selected = v);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      labelText: 'تعداد (${selected.unit})',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'توضیحات / نام مشتری (اختیاری)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F766E).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'مبلغ قابل پرداخت: ${formatMoney(total)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      final q = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                      if (q <= 0) return;
                      if (q > selected.stock) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('موجودی کالا کافی نیست!'),
                          ),
                        );
                        return;
                      }
                      _recordSale(selected, q, noteCtrl.text.trim());
                      Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.point_of_sale),
                    label: const Text('ثبت فروش'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openExpenseDialog() {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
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
              const Text(
                'ثبت هزینه فروشگاه',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'عنوان هزینه (مثلاً اجاره، برق، خرید)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'مبلغ (تومان)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'توضیحات (اختیاری)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                ),
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                  if (title.isEmpty || amount <= 0) return;
                  _recordExpense(title, amount, noteCtrl.text.trim());
                  Navigator.pop(ctx);
                },
                icon: const Icon(Icons.remove_circle_outline),
                label: const Text('ثبت هزینه'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(
        products: _products,
        transactions: _transactions,
        onAddProduct: () => _openProductDialog(),
        onAddSale: () => _openSaleDialog(),
        onAddExpense: _openExpenseDialog,
      ),
      InventoryPage(
        products: _products,
        onAdd: () => _openProductDialog(),
        onEdit: (p) => _openProductDialog(p),
        onDelete: _deleteProduct,
        onSell: (p) => _openSaleDialog(p),
      ),
      TransactionsPage(
        transactions: _transactions,
        onAddSale: () => _openSaleDialog(),
        onAddExpense: _openExpenseDialog,
        onDelete: _deleteTransaction,
      ),
      ReportsPage(
        products: _products,
        transactions: _transactions,
        onClearAll: _clearAllData,
      ),
    ];

    const titles = [
      'حجره - داشبورد',
      'مدیریت کالاها',
      'فروش و حسابداری',
      'گزارش مالی',
    ];

    return Scaffold(
      appBar: AppBar(title: Text(titles[_selectedIndex])),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'داشبورد',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'کالاها',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'حسابداری',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'گزارش',
          ),
        ],
      ),
    );
  }
}

// ---------- Dashboard Page ----------

class DashboardPage extends StatelessWidget {
  final List<Product> products;
  final List<StoreTransaction> transactions;
  final VoidCallback onAddProduct;
  final VoidCallback onAddSale;
  final VoidCallback onAddExpense;

  const DashboardPage({
    super.key,
    required this.products,
    required this.transactions,
    required this.onAddProduct,
    required this.onAddSale,
    required this.onAddExpense,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todaySales = transactions
        .where(
          (t) =>
              t.type == TransactionType.sale &&
              t.date.year == now.year &&
              t.date.month == now.month &&
              t.date.day == now.day,
        )
        .fold<double>(0, (sum, t) => sum + t.amount);

    final totalProfit = transactions
        .where((t) => t.type == TransactionType.sale)
        .fold<double>(0, (sum, t) => sum + t.profit);

    final totalExpenses = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold<double>(0, (sum, t) => sum + t.amount);

    final lowStockCount = products.where((p) => p.isLowStock).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            _StatCard(
              title: 'فروش امروز',
              value: formatMoney(todaySales),
              icon: Icons.today,
              color: const Color(0xFF0F766E),
            ),
            _StatCard(
              title: 'سود خالص کل',
              value: formatMoney(totalProfit - totalExpenses),
              icon: Icons.trending_up,
              color: Colors.green.shade700,
            ),
            _StatCard(
              title: 'تنوع کالاها',
              value: '${products.length} کالا',
              icon: Icons.inventory_2,
              color: Colors.indigo.shade600,
            ),
            _StatCard(
              title: 'هشدار موجودی کم',
              value: '$lowStockCount کالا',
              icon: Icons.warning_amber_rounded,
              color: lowStockCount > 0 ? Colors.orange.shade800 : Colors.grey,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onAddSale,
                icon: const Icon(Icons.point_of_sale),
                label: const Text('ثبت فروش'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onAddProduct,
                icon: const Icon(Icons.add_box_outlined),
                label: const Text('کالای جدید'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              onPressed: onAddExpense,
              tooltip: 'ثبت هزینه',
              icon: const Icon(Icons.remove_circle_outline),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'آخرین تراکنش‌ها',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (transactions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: const [
                  Icon(Icons.receipt_long, size: 40, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('هنوز تراکنشی ثبت نشده است.'),
                ],
              ),
            ),
          )
        else
          ...transactions.take(5).map((t) => _TransactionTile(tx: t)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final StoreTransaction tx;
  final VoidCallback? onDelete;

  const _TransactionTile({required this.tx, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isSale = tx.type == TransactionType.sale;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              (isSale ? Colors.green : Colors.red).withOpacity(0.12),
          child: Icon(
            isSale ? Icons.arrow_downward : Icons.arrow_upward,
            color: isSale ? Colors.green.shade700 : Colors.red.shade700,
          ),
        ),
        title: Text(tx.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${formatDateShort(tx.date)}${tx.note.isNotEmpty ? ' • ${tx.note}' : ''}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${isSale ? '+' : '-'}${formatMoney(tx.amount)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSale ? Colors.green.shade700 : Colors.red.shade700,
              ),
            ),
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

// ---------- Inventory Page ----------

class InventoryPage extends StatefulWidget {
  final List<Product> products;
  final VoidCallback onAdd;
  final ValueChanged<Product> onEdit;
  final ValueChanged<String> onDelete;
  final ValueChanged<Product> onSell;

  const InventoryPage({
    super.key,
    required this.products,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onSell,
  });

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.products
        .where((p) => p.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'جستجوی کالا...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('کالایی یافت نشد.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final p = filtered[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(
                            p.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'خرید: ${formatMoney(p.buyPrice)} | فروش: ${formatMoney(p.sellPrice)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'موجودی: ${p.stock} ${p.unit}${p.isLowStock ? ' (کم!)' : ''}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: p.isLowStock
                                      ? Colors.orange.shade800
                                      : const Color(0xFF0F766E),
                                ),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'فروش',
                                icon: const Icon(
                                  Icons.point_of_sale,
                                  color: Color(0xFF0F766E),
                                ),
                                onPressed: () => widget.onSell(p),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (v) {
                                  if (v == 'edit') widget.onEdit(p);
                                  if (v == 'delete') widget.onDelete(p.id);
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
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onAdd,
        icon: const Icon(Icons.add),
        label: const Text('افزودن کالا'),
      ),
    );
  }
}

// ---------- Transactions Page ----------

class TransactionsPage extends StatefulWidget {
  final List<StoreTransaction> transactions;
  final VoidCallback onAddSale;
  final VoidCallback onAddExpense;
  final ValueChanged<String> onDelete;

  const TransactionsPage({
    super.key,
    required this.transactions,
    required this.onAddSale,
    required this.onAddExpense,
    required this.onDelete,
  });

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final list = widget.transactions.where((t) {
      if (_filter == 'sale') return t.type == TransactionType.sale;
      if (_filter == 'expense') return t.type == TransactionType.expense;
      return true;
    }).toList();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('همه'),
                  selected: _filter == 'all',
                  onSelected: (_) => setState(() => _filter = 'all'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('فروش‌ها'),
                  selected: _filter == 'sale',
                  onSelected: (_) => setState(() => _filter = 'sale'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('هزینه‌ها'),
                  selected: _filter == 'expense',
                  onSelected: (_) => setState(() => _filter = 'expense'),
                ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('تراکنشی در این دسته وجود ندارد.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: list.length,
                    itemBuilder: (ctx, i) {
                      final tx = list[i];
                      return _TransactionTile(
                        tx: tx,
                        onDelete: () => widget.onDelete(tx.id),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'expense_fab',
            onPressed: widget.onAddExpense,
            backgroundColor: Colors.red.shade700,
            foregroundColor: Colors.white,
            tooltip: 'ثبت هزینه',
            child: const Icon(Icons.remove),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'sale_fab',
            onPressed: widget.onAddSale,
            icon: const Icon(Icons.add),
            label: const Text('ثبت فروش'),
          ),
        ],
      ),
    );
  }
}

// ---------- Reports Page ----------

class ReportsPage extends StatelessWidget {
  final List<Product> products;
  final List<StoreTransaction> transactions;
  final Future<void> Function() onClearAll;

  const ReportsPage({
    super.key,
    required this.products,
    required this.transactions,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final totalSales = transactions
        .where((t) => t.type == TransactionType.sale)
        .fold<double>(0, (s, t) => s + t.amount);
    final totalProfit = transactions
        .where((t) => t.type == TransactionType.sale)
        .fold<double>(0, (s, t) => s + t.profit);
    final totalExpenses = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold<double>(0, (s, t) => s + t.amount);
    final netProfit = totalProfit - totalExpenses;
    final inventoryValue = products.fold<double>(
      0,
      (s, p) => s + (p.buyPrice * p.stock),
    );

    final lowStock = products.where((p) => p.isLowStock).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'خلاصه مالی فروشگاه',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Divider(height: 24),
                _ReportRow('مجموع فروش', formatMoney(totalSales), Colors.teal),
                _ReportRow(
                  'سود ناخالص فروش',
                  formatMoney(totalProfit),
                  Colors.green.shade700,
                ),
                _ReportRow(
                  'مجموع هزینه‌ها',
                  formatMoney(totalExpenses),
                  Colors.red.shade700,
                ),
                const Divider(height: 20),
                _ReportRow(
                  'سود خالص',
                  formatMoney(netProfit),
                  netProfit >= 0 ? Colors.green.shade800 : Colors.red.shade800,
                  bold: true,
                ),
                _ReportRow(
                  'ارزش ریالی موجودی انبار',
                  formatMoney(inventoryValue),
                  Colors.indigo.shade700,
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'کالاهای با موجودی کم (${lowStock.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                if (lowStock.isEmpty)
                  const Text('همه کالاها موجودی کافی دارند.')
                else
                  ...lowStock.map(
                    (p) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.warning_amber,
                        color: Colors.orange.shade800,
                      ),
                      title: Text(p.name),
                      trailing: Text('${p.stock} ${p.unit}'),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('پاک کردن اطلاعات'),
                content: const Text(
                  'آیا مطمئن هستید که می‌خواهید تمام کالاها و تراکنش‌ها حذف شوند؟',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('انصراف'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('حذف همه'),
                  ),
                ],
              ),
            );
            if (confirm == true) {
              await onClearAll();
            }
          },
          icon: const Icon(Icons.delete_forever),
          label: const Text('پاک کردن کل اطلاعات'),
        ),
      ],
    );
  }
}

class _ReportRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool bold;

  const _ReportRow(this.label, this.value, this.color, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: bold ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }
}
