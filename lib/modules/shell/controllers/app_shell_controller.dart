import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../steps/controllers/steps_controller.dart';

class AppShellController extends GetxController {
  final pageIndex = 0.obs;
  static const _stepsPageIndex = 2;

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
    _refreshStepsIfNeeded();
  }

  void goToNavIndex(int index) {
    pageIndex.value = pageForNavIndex(index);
    _refreshStepsIfNeeded();
  }

  void goToRoute(String route) {
    pageIndex.value = pageForRoute(route);
    _refreshStepsIfNeeded();
  }

  // Tab pages are kept alive in an IndexedStack, so switching to the Steps
  // tab doesn't naturally re-fetch — without this, it can keep showing
  // whatever was last loaded (e.g. stale "0 steps") even after a sync or a
  // remote update happened elsewhere.
  void _refreshStepsIfNeeded() {
    if (pageIndex.value == _stepsPageIndex &&
        Get.isRegistered<StepsController>()) {
      Get.find<StepsController>().loadSteps();
    }
  }
}
