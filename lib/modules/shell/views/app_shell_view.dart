import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/subscription_service.dart';
import '../../../core/widgets/ai_consent_dialog.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/notification_permission_dialog.dart';
import '../../../core/widgets/app_gradient_background.dart';
import '../../../core/widgets/in_app_webview_view.dart';
import '../../../data/providers/social_provider.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../routes/app_routes.dart';
import '../../emotions/views/emotions_hub_view.dart';
import '../../food_log/controllers/food_controller.dart';
import '../../food_log/views/add_food_view.dart';
import '../../food_log/views/food_log_view.dart';
import '../../health_hub/views/health_hub_view.dart';
import '../../meal_plan/views/meal_plan_view.dart';

import '../../profile/views/profile_view.dart';
import '../../profile/views/offer_modal_view.dart';
import '../../profile/controllers/subscription_controller.dart';
import '../../profile/views/subscription_view.dart';
import '../../routine_plan/views/routine_plan_view.dart';
import '../../social/views/shared_feed_view.dart';
import '../../steps/views/steps_view.dart';
import '../controllers/app_shell_controller.dart';
import 'more_stats_sheets.dart';

class AppShellView extends StatefulWidget {
  const AppShellView({
    Key? key,
    this.initialRoute = AppRoutes.home,
  }) : super(key: key);

  final String initialRoute;

  @override
  State<AppShellView> createState() => _AppShellViewState();
}

class _AppShellViewState extends State<AppShellView> {
  late final AppShellController controller;
  late final SessionService _session;
  late final SubscriptionService _subscriptionService;
  late final UserRepository _userRepository;
  late final SocialProvider _socialProvider;
  final _isMoreMenuOpen = false.obs;
  Worker? _screenWorker;

  @override
  void initState() {
    super.initState();
    controller = Get.find<AppShellController>();
    _session = Get.find<SessionService>();
    _subscriptionService = Get.find<SubscriptionService>();
    _userRepository = Get.find<UserRepository>();
    _socialProvider = Get.find<SocialProvider>();
    controller.syncToRoute(widget.initialRoute);
    // The main tabs live in an IndexedStack, so switching between them never
    // changes the route and the navigator observer sees nothing. Without this
    // every session would look like the user only ever opened Home.
    //
    // Deliberately only on change, never for the starting tab: arriving here
    // is a real route change, so the navigator observer has already reported
    // it. Logging the initial tab too would count every entry twice.
    final analytics = Get.find<AnalyticsService>();
    _screenWorker = ever<int>(controller.pageIndex, (index) {
      analytics.logScreen(_shellScreenName(index));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showStartupDialogs();
    });
  }

  static String _shellScreenName(int pageIndex) {
    switch (pageIndex) {
      case 1:
        return AppRoutes.social;
      case 2:
        return AppRoutes.steps;
      case 3:
        return AppRoutes.profile;
      case 0:
      default:
        return AppRoutes.home;
    }
  }

  @override
  void dispose() {
    _screenWorker?.dispose();
    super.dispose();
  }

  Future<void> _showStartupDialogs() async {
    await _showAiConsentIfNeeded();
    await _showNotificationPermissionIfNeeded();
    await _showOfferIfNeeded();
  }

  Future<void> _showNotificationPermissionIfNeeded() async {
    if (!mounted || !Get.isRegistered<NotificationService>()) return;
    final granted = await NotificationPermissionDialog.showIfNeeded(
      Get.find<NotificationService>(),
    );
    // null means the primer was not shown at all, so there is no answer to
    // record — logging one would invent a refusal the user never gave.
    if (granted != null) {
      Get.find<AnalyticsService>().notificationPermission(granted);
    }
  }

  Future<void> _showAiConsentIfNeeded() async {
    if (!mounted || _session.hasGrantedAiConsent.value) {
      return;
    }

    final agreed = await AIConsentDialog.show();
    if (!mounted || !agreed) {
      return;
    }

    await _grantAiConsent();
  }

  Future<void> _showOfferIfNeeded() async {
    if (!mounted ||
        _session.hasShownOfferThisLaunch ||
        !_session.hasGrantedAiConsent.value) {
      return;
    }

    final status = await _subscriptionService.loadStatus();
    if (!mounted || status.isPremium) {
      return;
    }

    _session.markOfferShown();

    if (!Get.isRegistered<SubscriptionController>()) {
      Get.put<SubscriptionController>(SubscriptionController());
    }
    final subscriptionController = Get.find<SubscriptionController>();
    subscriptionController.status.value = status;

    Get.find<AnalyticsService>().paywallViewed('startup_offer');
    await Get.dialog<void>(
      const OfferModalView(),
      barrierDismissible: true,
      useSafeArea: false,
      barrierColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    const pages = [
      FoodLogView(),
      SharedFeedView(),
      StepsView(),
      ProfileView(),
    ];

    return Scaffold(
      extendBody: true,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 30),
        child: FloatingActionButton(
          onPressed: _openAiScreen,
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF3D5308),
          shape: const CircleBorder(),
          child: const Icon(
            Icons.auto_awesome_rounded,
            size: 28,
          ),
        ),
      ),
      body: AppGradientBackground(
        child: Stack(
          children: [
            Positioned(
              top: -120,
              left: -80,
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFDFDF8).withValues(alpha: 0.28),
                ),
              ),
            ),
            Positioned(
              bottom: 120,
              right: -90,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFD7DFC2).withValues(alpha: 0.2),
                ),
              ),
            ),
            Obx(
              () => IndexedStack(
                index: controller.pageIndex.value,
                children: pages,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Obx(
        () => AppBottomNav(
          currentIndex: controller.navIndexForPage(controller.pageIndex.value),
          isMoreOpen: _isMoreMenuOpen.value,
          onTap: (index) {
            if (index == 4) {
              _openMoreMenu();
              return;
            }
            controller.goToNavIndex(index);
          },
          onAddTap: _openAddSheet,
        ),
      ),
    );
  }

  Future<void> _openAddSheet() async {
    // Guard against leftover state from an edit sheet that was dismissed
    // via swipe/backdrop rather than its save/cancel button.
    await Get.find<FoodController>().cancelEdit();
    if (!mounted) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AddLogTypeSheet(
        onFoodTap: () async {
          Navigator.of(sheetContext).pop();
          await Future<void>.delayed(const Duration(milliseconds: 120));
          if (!mounted) {
            return;
          }
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const AddFoodSheet(),
          );
        },
        onQuickCheckTap: () async {
          Navigator.of(sheetContext).pop();
          await Future<void>.delayed(const Duration(milliseconds: 120));
          if (!mounted) {
            return;
          }
          final foodController = Get.find<FoodController>();
          final photoPath = await foodController.pickQuickCheckPhoto();
          if (photoPath == null || !mounted) {
            return;
          }
          // Opened as soon as the photo exists, before the upload and scan
          // start, so the wait happens inside a sheet showing progress rather
          // than on a frozen screen with nothing to explain the delay. The
          // sheet locks itself shut while that work runs.
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: Colors.transparent,
            isDismissible: false,
            enableDrag: false,
            builder: (_) => QuickCheckResultSheet(
              photoPath: photoPath,
              controller: foodController,
            ),
          );
        },
        onDrinkTap: () async {
          Navigator.of(sheetContext).pop();
          await Future<void>.delayed(const Duration(milliseconds: 120));
          if (!mounted) {
            return;
          }
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const AddDrinkSheet(),
          );
        },
      ),
    );
  }

  Future<void> _openAiScreen() async {
    if (!_session.hasGrantedAiConsent.value) {
      final agreed = await AIConsentDialog.show();
      if (!agreed) {
        return;
      }
      await _grantAiConsent();
    }

    if (!mounted) {
      return;
    }
    Get.toNamed(AppRoutes.ai);
  }

  Future<void> _openMoreMenu() async {
    _isMoreMenuOpen.value = true;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'More menu',
      barrierColor: Colors.black.withValues(alpha: 0.16),
      // showGeneralDialog uses this for both directions, so opening and
      // closing share one duration; the easeOut/easeIn curve pair below is
      // what keeps them from feeling identical.
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return _MoreGlassDrawer(
          onWaterLogTap: () async {
            Navigator.of(dialogContext).pop();
            await Future<void>.delayed(const Duration(milliseconds: 120));
            if (!mounted) {
              return;
            }
            await showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const WaterLogStatsSheet(),
            );
          },
          onStatisticsTap: () async {
            Navigator.of(dialogContext).pop();
            await Future<void>.delayed(const Duration(milliseconds: 120));
            if (!mounted) {
              return;
            }
            await showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const NutritionStatsSheet(),
            );
          },
          onPillReminderTap: () {
            Navigator.of(dialogContext).pop();
            Get.to(() => const HealthHubView());
          },
          onMealPlanTap: () {
            Navigator.of(dialogContext).pop();
            Get.to(() => const MealPlanView());
          },
          onRoutinePlanTap: () {
            Navigator.of(dialogContext).pop();
            Get.to(() => const RoutinePlanView());
          },
          onEmotionsHubTap: () {
            Navigator.of(dialogContext).pop();
            Get.to(() => const EmotionsHubView());
          },
          onMembershipTap: () {
            Navigator.of(dialogContext).pop();
            Get.find<SubscriptionController>().loadState();
            Get.to(() => const SubscriptionView());
          },
          onSettingsTap: () {
            Navigator.of(dialogContext).pop();
            controller.goToRoute(AppRoutes.profile);
          },
          onSupportTap: () async {
            Navigator.of(dialogContext).pop();
            await _openSupportLink();
          },
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.18),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    ).whenComplete(() {
      _isMoreMenuOpen.value = false;
    });
  }

  Future<void> _openSupportLink() async {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';
    final url = AppConfig.supportUrlFor(email);
    Get.to(() => InAppWebViewView(url: url, title: 'Support'));
  }

  Future<void> _grantAiConsent() async {
    final userId = _session.userId.value;
    if (userId.isEmpty) {
      return;
    }

    final grantedAt = DateTime.now();
    await _session.grantAiConsent();
    Get.find<AnalyticsService>().aiConsentGranted();

    try {
      final updatedUser = await _userRepository.updateAiConsent(
        userId: userId,
        hasAiConsent: true,
        grantedAt: grantedAt,
      );
      await _socialProvider.upsertAppUser(updatedUser);
    } catch (_) {
      // Local consent should still unblock the user even if remote sync is delayed.
    }
  }
}

class _MoreGlassDrawer extends StatelessWidget {
  const _MoreGlassDrawer({
    required this.onWaterLogTap,
    required this.onStatisticsTap,
    required this.onPillReminderTap,
    required this.onMealPlanTap,
    required this.onRoutinePlanTap,
    required this.onEmotionsHubTap,
    required this.onMembershipTap,
    required this.onSettingsTap,
    required this.onSupportTap,
  });

  final VoidCallback onWaterLogTap;
  final VoidCallback onStatisticsTap;
  final VoidCallback onPillReminderTap;
  final VoidCallback onMealPlanTap;
  final VoidCallback onRoutinePlanTap;
  final VoidCallback onEmotionsHubTap;
  final VoidCallback onMembershipTap;
  final VoidCallback onSettingsTap;
  final VoidCallback onSupportTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.of(context).size.width;
    final drawerWidth = (width * 0.62).clamp(248.0, 340.0).toDouble();

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 14, 14, 96),
          child: SizedBox(
            width: drawerWidth,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.14)
                        : Colors.white.withValues(alpha: 0.66),
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.24)
                          : colors.primary.withValues(alpha: 0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.28 : 0.12),
                        blurRadius: 32,
                        offset: const Offset(0, 18),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: colors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.keyboard_arrow_up_rounded,
                                    color: colors.onPrimary,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'More',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            _MoreMenuItem(
                              icon: Icons.water_drop_outlined,
                              label: 'Water Log',
                              onTap: onWaterLogTap,
                            ),
                            _MoreMenuItem(
                              icon: Icons.health_and_safety_outlined,
                              label: 'Health Hub',
                              onTap: onPillReminderTap,
                            ),
                            _MoreMenuItem(
                              icon: Icons.calendar_month_outlined,
                              label: 'Meal Plan',
                              onTap: onMealPlanTap,
                            ),
                            // Routine Plan is hidden from the menu while it is
                            // being replaced by the Habits module in Phase 2
                            // (see pending.md). Nothing is deleted — existing
                            // plans and their logs stay in the database and
                            // come back the moment this entry is restored.
                            // _MoreMenuItem(
                            //   icon: Icons.event_repeat_rounded,
                            //   label: 'Routine Plan',
                            //   onTap: onRoutinePlanTap,
                            // ),
                            _MoreMenuItem(
                              icon: Icons.favorite_border_rounded,
                              label: 'Emotions Hub',
                              onTap: onEmotionsHubTap,
                            ),
                            _MoreMenuItem(
                              icon: Icons.query_stats_rounded,
                              label: 'Statistics',
                              onTap: onStatisticsTap,
                            ),
                            _MoreMenuItem(
                              icon: Icons.workspace_premium_outlined,
                              label: 'Memberships',
                              onTap: onMembershipTap,
                            ),
                            const SizedBox(height: 8),
                            Divider(color: colors.outlineVariant),
                            const SizedBox(height: 8),
                            _MoreMenuItem(
                              icon: Icons.settings_outlined,
                              label: 'Settings',
                              onTap: onSettingsTap,
                            ),
                            _MoreMenuItem(
                              icon: Icons.support_agent_outlined,
                              label: 'Support',
                              onTap: onSupportTap,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreMenuItem extends StatelessWidget {
  const _MoreMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surface.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: colors.primary, size: 21),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: colors.primary,
                  size: 14,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
