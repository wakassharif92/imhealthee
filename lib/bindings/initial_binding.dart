import 'package:get/get.dart';

import '../core/network/api_client.dart';
import '../core/services/hydration_environment_service.dart';
import '../core/services/subscription_service.dart';
import '../core/services/theme_service.dart';
import '../data/providers/ai_provider.dart';
import '../data/providers/book_reading_provider.dart';
import '../data/providers/emotions_provider.dart';
import '../data/providers/food_provider.dart';
import '../data/providers/health_hub_provider.dart';
import '../data/providers/meal_plan_provider.dart';
import '../data/providers/routine_plan_provider.dart';
import '../data/providers/social_provider.dart';
import '../data/providers/step_provider.dart';
import '../data/providers/user_provider.dart';
import '../data/repositories/ai_repository.dart';
import '../data/repositories/book_reading_repository.dart';
import '../data/repositories/emotions_repository.dart';
import '../data/repositories/food_repository.dart';
import '../data/repositories/health_hub_repository.dart';
import '../data/repositories/meal_plan_repository.dart';
import '../data/repositories/routine_plan_repository.dart';
import '../data/repositories/social_repository.dart';
import '../data/repositories/step_repository.dart';
import '../data/repositories/user_repository.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<ApiClient>(const ApiClient(), permanent: true);
    if (!Get.isRegistered<ThemeService>()) {
      Get.put<ThemeService>(ThemeService(), permanent: true);
    }
    if (!Get.isRegistered<HydrationEnvironmentService>()) {
      final userProvider = Get.find<UserProvider>();
      Get.put<HydrationEnvironmentService>(
        HydrationEnvironmentService(userProvider.prefs),
        permanent: true,
      );
    }
    if (!Get.isRegistered<SubscriptionService>()) {
      final userProvider = Get.find<UserProvider>();
      Get.put<SubscriptionService>(
        SubscriptionService(userProvider.prefs),
        permanent: true,
      );
    }

    Get.put<FoodProvider>(FoodProvider(), permanent: true);
    Get.put<SocialProvider>(SocialProvider(), permanent: true);
    Get.put<AIProvider>(AIProvider(), permanent: true);
    Get.put<StepProvider>(StepProvider(), permanent: true);
    Get.put<HealthHubProvider>(HealthHubProvider(), permanent: true);
    Get.put<MealPlanProvider>(MealPlanProvider(), permanent: true);
    Get.put<RoutinePlanProvider>(RoutinePlanProvider(), permanent: true);
    Get.put<EmotionsProvider>(EmotionsProvider(), permanent: true);
    Get.put<BookReadingProvider>(BookReadingProvider(), permanent: true);

    Get.put<FoodRepository>(
      FoodRepository(Get.find<FoodProvider>()),
      permanent: true,
    );
    Get.put<UserRepository>(
      UserRepository(Get.find<UserProvider>()),
      permanent: true,
    );
    Get.put<SocialRepository>(
      SocialRepository(
        Get.find<SocialProvider>(),
        Get.find<FoodProvider>(),
        Get.find<StepProvider>(),
      ),
      permanent: true,
    );
    Get.put<AIRepository>(
      AIRepository(
        Get.find<AIProvider>(),
        Get.find<FoodProvider>(),
        userRepository: Get.find<UserRepository>(),
      ),
      permanent: true,
    );
    Get.put<StepRepository>(
      StepRepository(Get.find<StepProvider>()),
      permanent: true,
    );
    Get.put<HealthHubRepository>(
      HealthHubRepository(Get.find<HealthHubProvider>()),
      permanent: true,
    );
    Get.put<MealPlanRepository>(
      MealPlanRepository(Get.find<MealPlanProvider>()),
      permanent: true,
    );
    Get.put<RoutinePlanRepository>(
      RoutinePlanRepository(Get.find<RoutinePlanProvider>()),
      permanent: true,
    );
    Get.put<EmotionsRepository>(
      EmotionsRepository(Get.find<EmotionsProvider>()),
      permanent: true,
    );
    Get.put<BookReadingRepository>(
      BookReadingRepository(Get.find<BookReadingProvider>()),
      permanent: true,
    );
  }
}
