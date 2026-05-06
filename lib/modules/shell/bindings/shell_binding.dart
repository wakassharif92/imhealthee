import 'package:get/get.dart';

import '../../ai/controllers/ai_controller.dart';
import '../../food_log/controllers/food_controller.dart';

import '../../profile/controllers/profile_controller.dart';
import '../../social/controllers/social_controller.dart';
import '../../steps/controllers/steps_controller.dart';
import '../controllers/app_shell_controller.dart';

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AppShellController>(() => AppShellController(), fenix: true);
    Get.lazyPut<StepsController>(() => StepsController(), fenix: true);
    Get.lazyPut<FoodController>(() => FoodController(), fenix: true);
    Get.lazyPut<SocialController>(() => SocialController(), fenix: true);
    Get.lazyPut<AIController>(() => AIController(), fenix: true);
    Get.lazyPut<ProfileController>(() => ProfileController(), fenix: true);
  }
}
