import 'package:get/get.dart';

import '../../../routes/app_routes.dart';

class AppShellController extends GetxController {
  final pageIndex = 0.obs;

  int pageForRoute(String route) {
    switch (route) {
      case AppRoutes.social:
        return 1;
      case AppRoutes.steps:
        return 2;
      case AppRoutes.profile:
        return 3;
      case AppRoutes.foodLog:
      case AppRoutes.home:
      default:
        return 0;
    }
  }

  int navIndexForPage(int index) {
    switch (index) {
      case 1:
        return 3;
      case 2:
        return 1;
      case 3:
        return 4;
      case 0:
      default:
        return 0;
    }
  }

  int pageForNavIndex(int index) {
    switch (index) {
      case 1:
        return 2;
      case 3:
        return 1;
      case 4:
        return 3;
      case 0:
      default:
        return 0;
    }
  }

  void syncToRoute(String route) {
    pageIndex.value = pageForRoute(route);
  }

  void goToNavIndex(int index) {
    pageIndex.value = pageForNavIndex(index);
  }

  void goToRoute(String route) {
    pageIndex.value = pageForRoute(route);
  }
}
