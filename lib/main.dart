import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'bindings/initial_binding.dart';
import 'core/config/app_config.dart';
import 'core/services/theme_service.dart';
import 'core/services/session_service.dart';
import 'core/theme/app_theme.dart';
import 'data/providers/user_provider.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.hasSupabaseConfig) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  }
  final prefs = await SharedPreferences.getInstance();
  Get.put<SessionService>(SessionService(prefs), permanent: true);
  Get.put<UserProvider>(UserProvider(prefs), permanent: true);
  Get.put<ThemeService>(ThemeService(), permanent: true);
  runApp(const ImHealtheeApp());
}

class ImHealtheeApp extends StatelessWidget {
  const ImHealtheeApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeService = Get.isRegistered<ThemeService>()
        ? Get.find<ThemeService>()
        : Get.put<ThemeService>(ThemeService(), permanent: true);
    final session = Get.find<SessionService>();
    return Obx(
      () => GetMaterialApp(
        title: 'ImHealthee',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeService.themeMode.value,
        initialBinding: InitialBinding(),
        initialRoute: session.isLoggedIn.value
            ? AppRoutes.selectProfile
            : session.hasSeenWelcome.value
                ? AppRoutes.login
                : AppRoutes.welcome,
        getPages: AppPages.pages,
      ),
    );
  }
}
