import 'package:get/get.dart';
import '../../ui/home/home_page.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = <GetPage<dynamic>>[
    GetPage(
      name: AppRoutes.home,
      page: () => const HomePage(),
    ),
  ];
}
