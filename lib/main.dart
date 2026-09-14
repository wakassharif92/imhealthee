import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'bindings/initial_binding.dart';
import 'core/config/app_config.dart';
import 'core/services/analytics_service.dart';
import 'core/services/app_review_service.dart';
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
  // Registered before Firebase so every later Get.find succeeds whether or
  // not Firebase came up; the service simply stays inert if it did not.
  final analytics =
      Get.put<AnalyticsService>(AnalyticsService(), permanent: true);
  try {
    await Firebase.initializeApp();
    analytics.attach(FirebaseAnalytics.instance);
  } catch (_) {
    // Analytics is never worth blocking a launch for — a missing or broken
    // Firebase config leaves the app fully working with reporting disabled.
  }

  final prefs = await SharedPreferences.getInstance();
  Get.put<SessionService>(SessionService(prefs), permanent: true);
  Get.put<UserProvider>(UserProvider(prefs), permanent: true);
  Get.put<ThemeService>(ThemeService(), permanent: true);
  Get.put<AppReviewService>(AppReviewService(prefs), permanent: true);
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
    // Attached to every GetMaterialApp below, not just the main one: the
    // maintenance and force-update gates are separate app roots, and they are
    // precisely the screens where you most need to know how many people
    // arrived and left.
    final analyticsObserver = Get.find<AnalyticsService>().observer;
    final observers = <NavigatorObserver>[
      if (analyticsObserver != null) analyticsObserver,
    ];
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
          navigatorObservers: observers,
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
          navigatorObservers: observers,
          home: const ForceUpdateView(),
        );
      }
      return GetMaterialApp(
        title: 'ImHealthee',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeService.themeMode.value,
        navigatorObservers: observers,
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
