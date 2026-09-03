import 'package:get/get.dart';

import '../../ai/controllers/ai_controller.dart';
import '../../book_reading/controllers/book_reading_controller.dart';
import '../../emotions/controllers/emotions_controller.dart';
import '../../food_log/controllers/food_controller.dart';
import '../../health_hub/controllers/health_hub_controller.dart';
import '../../meal_plan/controllers/meal_plan_controller.dart';

import '../../profile/controllers/profile_controller.dart';
import '../../routine_plan/controllers/routine_plan_controller.dart';
import '../../social/controllers/profile_dashboard_controller.dart';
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
    Get.lazyPut<ProfileDashboardController>(
      () => ProfileDashboardController(),
      fenix: true,
    );
    Get.lazyPut<AIController>(() => AIController(), fenix: true);
    Get.lazyPut<ProfileController>(() => ProfileController(), fenix: true);
    Get.lazyPut<HealthHubController>(
      () => HealthHubController(),
      fenix: true,
    );
    Get.lazyPut<MealPlanController>(
      () => MealPlanController(),
      fenix: true,
    );
    Get.lazyPut<RoutinePlanController>(
      () => RoutinePlanController(),
      fenix: true,
    );
    Get.lazyPut<EmotionsController>(
      () => EmotionsController(),
      fenix: true,
    );
    Get.lazyPut<BookReadingController>(
      () => BookReadingController(),
      fenix: true,
    );
  }
}
