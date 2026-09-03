import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'bindings/initial_binding.dart';
import 'core/config/app_config.dart';
import 'core/services/developer_gallery_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/remote_config_service.dart';
import 'core/services/theme_service.dart';
import 'core/services/session_service.dart';
import 'core/theme/app_theme.dart';
import 'data/providers/user_provider.dart';
import 'modules/app_gate/views/force_update_view.dart';
import 'modules/app_gate/views/maintenance_view.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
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
  Get.put<DeveloperGalleryService>(
    DeveloperGalleryService(prefs),
    permanent: true,
  );
  await Get.put<NotificationService>(NotificationService(prefs), permanent: true)
      .init();
  await Get.put<RemoteConfigService>(RemoteConfigService(), permanent: true)
      .load();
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
    final developerGallery = Get.find<DeveloperGalleryService>();
    final remoteConfig = Get.find<RemoteConfigService>();
    return Obx(() {
      // Maintenance and forced updates take priority over everything else,
      // including the developer gallery — neither can be bypassed.
      if (remoteConfig.maintenanceMode.value) {
        return GetMaterialApp(
          title: 'ImHealthee',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeService.themeMode.value,
          home: const MaintenanceView(),
        );
      }
      if (remoteConfig.forceUpdateRequired.value) {
        return GetMaterialApp(
          title: 'ImHealthee',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeService.themeMode.value,
          home: const ForceUpdateView(),
        );
      }
      return GetMaterialApp(
        title: 'ImHealthee',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeService.themeMode.value,
        initialBinding: InitialBinding(),
        initialRoute: developerGallery.enabled.value
            ? AppRoutes.developerGallery
            : session.isLoggedIn.value
                ? AppRoutes.selectProfile
                : session.hasSeenWelcome.value
                    ? AppRoutes.login
                    : AppRoutes.welcome,
        getPages: AppPages.pages,
      );
    });
  }
}
