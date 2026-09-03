import 'package:get/get.dart';

import '../controllers/profile_dashboard_controller.dart';
import '../controllers/social_controller.dart';

class SocialBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SocialController>(() => SocialController());
    Get.lazyPut<ProfileDashboardController>(() => ProfileDashboardController());
  }
}
