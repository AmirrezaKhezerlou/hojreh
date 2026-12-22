import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';

class ReportsPage extends GetView<HojrehController> {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final start = controller.reportStart.value;
      final end = controller.reportEnd.value;
      final stats = controller.getProductSalesStats(start, end);
      final products = controller.products;

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'بازه گزارش پرفروش و کم‌فروش',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'از ${formatJalaliDate(start)} تا ${formatJalaliDate(end)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.darkGray,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 1)),
                            initialDateRange:
                                DateTimeRange(start: start, end: end),
                          );
                          if (picked != null) {
                            controller.reportStart.value = picked.start;
                            controller.reportEnd.value = picked.end;
                          }
                        },
                        icon: const Icon(Icons.date_range_outlined, size: 18),
                        label: const Text('تغییر بازه'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'رتبه‌بندی فروش کالاها',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  if (stats.isEmpty)
                    const EmptyState(
                      icon: Icons.bar_chart_outlined,
                      message: 'داده‌ای برای نمایش وجود ندارد.',
                    )
                  else
                    ...stats.map(
                      (s) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(s.product.name),
                        subtitle: Text(
                          'فروش: ${toPersianDigits(s.soldQty)} ${s.product.unit}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Text(
                          formatToman(s.revenue),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'تخمین فروش و زمان اتمام کالا (میانگین متحرک)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  if (products.isEmpty)
                    const Text('کالایی برای تخمین وجود ندارد.')
                  else
                    ...products.map((p) {
                      final f = controller.forecastProduct(p);
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(p.name),
                        subtitle: Text(
                          f.message,
                          style: TextStyle(
                            fontSize: 12,
                            color: f.hasEnoughData
                                ? AppTheme.black
                                : AppTheme.midGray,
                          ),
                        ),
                        trailing: f.hasEnoughData
                            ? Text(
                                '${toPersianDigits(f.averageDailySales.toStringAsFixed(1))}/روز',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : const Icon(
                                Icons.info_outline,
                                size: 18,
                                color: AppTheme.midGray,
                              ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}
