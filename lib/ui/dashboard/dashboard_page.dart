import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../app/theme/app_theme.dart';
import '../../controllers/hojreh_controller.dart';
import '../../core/utils/formatters.dart';
import '../customers/customers_page.dart';
import '../reminders/reminders_page.dart';

class DashboardPage extends GetView<HojrehController> {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final dailySales = controller.dailySalesTotal;
      final dailyProfit = controller.dailyProfitTotal;
      final monthlySales = controller.monthlySalesTotal;
      final monthlyProfit = controller.monthlyProfitTotal;
      final invValue = controller.inventoryValue;
      final lowStock = controller.lowStockProducts;
      final weekTotals = controller.last7DaysSalesTotals;
      final selectedDay = controller.selectedCalendarDay.value;

      final dayReminders = controller.remindersForDay(selectedDay);
      final dayDueCustomers = controller.dueCustomersForDay(selectedDay);

      final maxVal = weekTotals.fold<int>(0, (m, v) => v > m ? v : m);
      final maxY = maxVal == 0 ? 100000.0 : maxVal * 1.25;

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final days7 = List.generate(
        7,
        (i) => today.add(Duration(days: i - 3)),
      );

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Compact 7-day Jalali calendar (3 days before, today in center, 3 days after)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'تقویم ۷ روزه',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      Row(
                        children: [
                          TextButton(
                            style: TextButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(0, 28),
                            ),
                            onPressed: () => Get.to(() => const RemindersPage()),
                            child: const Text(
                              'یادآورها',
                              style: TextStyle(
                                color: AppTheme.black,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(0, 28),
                            ),
                            onPressed: () => Get.to(() => const CustomersPage()),
                            child: const Text(
                              'نسیه‌ها',
                              style: TextStyle(
                                color: AppTheme.black,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: days7.map((d) {
                      final j = Jalali.fromDateTime(d);
                      final isToday = d.year == today.year &&
                          d.month == today.month &&
                          d.day == today.day;
                      final isSelected = d.year == selectedDay.year &&
                          d.month == selectedDay.month &&
                          d.day == selectedDay.day;
                      final hasMarker = controller.dayHasMarker(d);

                      return Expanded(
                        child: GestureDetector(
                          onTap: () => controller.selectedCalendarDay.value = d,
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.black
                                  : isToday
                                      ? const Color(0xFFE5E5E5)
                                      : AppTheme.softGray,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isToday
                                    ? AppTheme.black
                                    : AppTheme.borderGray,
                                width: isToday ? 1.2 : 0.7,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  j.formatter.wN.substring(0, 1),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isSelected
                                        ? AppTheme.white
                                        : AppTheme.midGray,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  toPersianDigits(j.day),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? AppTheme.white
                                        : AppTheme.black,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hasMarker
                                        ? (isSelected
                                            ? AppTheme.white
                                            : AppTheme.black)
                                        : Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (dayReminders.isNotEmpty || dayDueCustomers.isNotEmpty) ...[
                    const Divider(height: 16),
                    ...dayReminders.map(
                      (r) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          'یادآور: ${r.title}${r.isDone ? ' (انجام‌شد)' : ''}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    ...dayDueCustomers.map(
                      (c) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          'سررسید نسیه: ${c.name} (${formatToman(c.balance)})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.5,
            children: [
              _MetricCard(
                label: 'فروش امروز',
                value: formatToman(dailySales),
                icon: Icons.today_outlined,
              ),
              _MetricCard(
                label: 'سود امروز',
                value: formatToman(dailyProfit),
                icon: Icons.trending_up_outlined,
              ),
              _MetricCard(
                label: 'فروش ماه',
                value: formatToman(monthlySales),
                icon: Icons.calendar_month_outlined,
              ),
              _MetricCard(
                label: 'سود ماه',
                value: formatToman(monthlyProfit),
                icon: Icons.account_balance_wallet_outlined,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.inventory_2_outlined,
                color: AppTheme.black,
              ),
              title: const Text(
                'ارزش موجودی انبار (بر اساس قیمت خرید)',
                style: TextStyle(fontSize: 13),
              ),
              subtitle: Text(
                formatToman(invValue),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.black,
                ),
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
                  const Text(
                    'نمودار فروش ۷ روز گذشته',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 180,
                    child: BarChart(
                      BarChartData(
                        maxY: maxY,
                        gridData: const FlGridData(
                          show: true,
                          drawVerticalLine: false,
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, meta) {
                                final idx = val.toInt();
                                return Text(
                                  toPersianDigits('${7 - idx}ر'),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.darkGray,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: weekTotals.asMap().entries.map((entry) {
                          return BarChartGroupData(
                            x: entry.key,
                            barRods: [
                              BarChartRodData(
                                toY: entry.value.toDouble(),
                                color: AppTheme.black,
                                width: 16,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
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
                    'هشدار کمبود موجودی (${toPersianDigits(lowStock.length)})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (lowStock.isEmpty)
                    const Text(
                      'همه کالاها موجودی کافی دارند.',
                      style: TextStyle(color: AppTheme.darkGray, fontSize: 13),
                    )
                  else
                    ...lowStock.map(
                      (p) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.warning_amber_outlined,
                          color: AppTheme.black,
                        ),
                        title: Text(p.name),
                        trailing: Text(
                          '${toPersianDigits(p.stock)} ${p.unit}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, size: 20, color: AppTheme.darkGray),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.midGray,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.black,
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
