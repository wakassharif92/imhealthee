import 'package:get/get.dart';
import 'package:imhealthee/modules/steps/bindings/home_binding.dart';

import '../dev_gallery/developer_gallery_view.dart';
import '../modules/ai/bindings/ai_binding.dart';
import '../modules/ai/views/ai_analysis_view.dart';
import '../modules/auth/bindings/auth_binding.dart';
import '../modules/auth/bindings/welcome_binding.dart';
import '../modules/auth/views/login_view.dart';
import '../modules/auth/views/welcome_view.dart';
import '../modules/food_log/bindings/food_binding.dart';
import '../modules/food_log/views/add_food_view.dart';

import '../modules/profile/bindings/profile_binding.dart';
import '../modules/profile/bindings/profile_picker_binding.dart';
import '../modules/profile/views/profile_picker_view.dart';
import '../modules/shell/bindings/shell_binding.dart';
import '../modules/shell/views/app_shell_view.dart';
import '../modules/social/bindings/social_binding.dart';
import 'app_routes.dart';

class AppPages {
  const AppPages._();

  static final pages = <GetPage<dynamic>>[
    GetPage(
      name: AppRoutes.welcome,
      page: () => const WelcomeView(),
      binding: WelcomeBinding(),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.selectProfile,
      page: () => const ProfilePickerView(),
      binding: ProfilePickerBinding(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const AppShellView(initialRoute: AppRoutes.home),
      bindings: [
        ShellBinding(),
        StepsBinding(),
        FoodBinding(),
        SocialBinding(),
        AIBinding(),
        ProfileBinding(),
      ],
    ),
    GetPage(
      name: AppRoutes.addFood,
      page: () => const AddFoodView(),
      binding: FoodBinding(),
    ),
    GetPage(
      name: AppRoutes.foodLog,
      page: () => const AppShellView(initialRoute: AppRoutes.foodLog),
      bindings: [
        ShellBinding(),
        StepsBinding(),
        FoodBinding(),
        SocialBinding(),
        AIBinding(),
        ProfileBinding(),
      ],
    ),
    GetPage(
      name: AppRoutes.social,
      page: () => const AppShellView(initialRoute: AppRoutes.social),
      bindings: [
        ShellBinding(),
        StepsBinding(),
        FoodBinding(),
        SocialBinding(),
        AIBinding(),
        ProfileBinding(),
      ],
    ),
    GetPage(
      name: AppRoutes.ai,
      page: () => const AIAnalysisView(),
      binding: AIBinding(),
    ),
    GetPage(
      name: AppRoutes.steps,
      page: () => const AppShellView(initialRoute: AppRoutes.steps),
      bindings: [
        ShellBinding(),
        StepsBinding(),
        FoodBinding(),
        SocialBinding(),
        AIBinding(),
        ProfileBinding(),
      ],
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const AppShellView(initialRoute: AppRoutes.profile),
      bindings: [
        ShellBinding(),
        StepsBinding(),
        FoodBinding(),
        SocialBinding(),
        AIBinding(),
        ProfileBinding(),
      ],
    ),
    GetPage(
      name: AppRoutes.developerGallery,
      page: () => const DeveloperGalleryView(),
      bindings: [
        ShellBinding(),
        StepsBinding(),
        FoodBinding(),
        SocialBinding(),
        AIBinding(),
        ProfileBinding(),
        ProfilePickerBinding(),
        WelcomeBinding(),
      ],
    ),
  ];
}
