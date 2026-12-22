import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/hojreh_controller.dart';
import '../dashboard/dashboard_page.dart';
import '../products/products_page.dart';
import '../reports/reports_page.dart';
import '../sales/sales_page.dart';
import '../settings/settings_page.dart';

class HomePage extends GetView<HojrehController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final pages = const [
      DashboardPage(),
      SalesPage(),
      ProductsPage(),
      ReportsPage(),
      SettingsPage(),
    ];

    const titles = [
      'حجره - داشبورد',
      'فروش و فاکتور',
      'کالا و خرید',
      'گزارش و تخمین',
      'تنظیمات و پشتیبان',
    ];

    return Obx(() {
      final idx = controller.selectedTab.value;
      return Scaffold(
        appBar: AppBar(
          title: Text(titles[idx]),
        ),
        body: controller.isLoading.value
            ? const Center(child: CircularProgressIndicator())
            : pages[idx],
        bottomNavigationBar: NavigationBar(
          selectedIndex: idx,
          onDestinationSelected: (i) => controller.selectedTab.value = i,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'داشبورد',
            ),
            NavigationDestination(
              icon: Icon(Icons.point_of_sale_outlined),
              selectedIcon: Icon(Icons.point_of_sale),
              label: 'فروش',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'کالاها',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'گزارش',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'تنظیمات',
            ),
          ],
        ),
      );
    });
  }
}
