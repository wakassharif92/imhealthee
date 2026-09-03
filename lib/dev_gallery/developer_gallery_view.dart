import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/services/developer_gallery_service.dart';
import '../core/services/session_service.dart';
import '../core/widgets/app_gradient_background.dart';
import '../modules/ai/views/ai_summary_view.dart';
import '../modules/auth/views/welcome_view.dart';
import '../modules/emotions/controllers/emotions_controller.dart';
import '../modules/emotions/views/emotions_hub_view.dart';
import '../modules/food_log/controllers/food_controller.dart';
import '../modules/food_log/views/food_log_view.dart';
import '../modules/health_hub/controllers/health_hub_controller.dart';
import '../modules/health_hub/views/health_hub_view.dart';
import '../modules/meal_plan/controllers/meal_plan_controller.dart';
import '../modules/meal_plan/views/meal_plan_view.dart';
import '../modules/profile/controllers/profile_picker_controller.dart';
import '../modules/profile/views/profile_picker_view.dart';
import '../modules/routine_plan/controllers/routine_plan_controller.dart';
import '../modules/routine_plan/views/routine_plan_view.dart';
import '../modules/shell/views/more_stats_sheets.dart';
import '../modules/social/controllers/profile_dashboard_controller.dart';
import '../modules/social/controllers/social_controller.dart';
import '../modules/social/views/shared_feed_view.dart';
import '../modules/steps/controllers/steps_controller.dart';
import '../modules/steps/views/steps_view.dart';
import '../routes/app_routes.dart';
import 'gallery_fixtures.dart' as fixtures;

/// Screenshot mode home screen. Lists every core feature screen; tapping
/// one populates its controller with realistic mock data (never touching
/// Supabase) and opens the real production screen for a clean screenshot.
class DeveloperGalleryView extends StatelessWidget {
  const DeveloperGalleryView({super.key});

  @override
  Widget build(BuildContext context) {
    // Marks every controller's real data-fetch as "skip me" for as long as
    // the user is browsing gallery-opened screens, so a background Supabase
    // call can't race in and silently overwrite the mock data. Reset by
    // "Use app" below.
    Get.find<DeveloperGalleryService>().isPreviewing.value = true;

    final colors = Theme.of(context).colorScheme;
    final entries = _buildEntries(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.photo_camera_outlined,
                        color: colors.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Developer Gallery',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Screenshot mode — every screen below opens with '
                            'realistic mock data for store listings.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: colors.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return Container(
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: colors.primary.withValues(
                            alpha: 0.12,
                          ),
                          child: Icon(entry.icon, color: colors.primary),
                        ),
                        title: Text(
                          entry.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(entry.subtitle),
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                        ),
                        onTap: entry.onTap,
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _useApp(),
                    icon: const Icon(Icons.rocket_launch_outlined),
                    label: const Text('Use app'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _useApp() {
    Get.find<DeveloperGalleryService>().isPreviewing.value = false;

    // A couple of controllers (Social, Your Profiles) only fetch once in
    // onInit with no reactive re-fetch on login, so if they were first
    // touched while previewing, nudge them to load real data now.
    if (Get.isRegistered<SocialController>()) {
      Get.find<SocialController>().loadSocial();
    }
    if (Get.isRegistered<ProfileDashboardController>()) {
      Get.find<ProfileDashboardController>().loadProfiles();
    }

    final session = Get.find<SessionService>();
    if (session.isLoggedIn.value) {
      Get.offAllNamed(AppRoutes.selectProfile);
    } else if (session.hasSeenWelcome.value) {
      Get.offAllNamed(AppRoutes.login);
    } else {
      Get.offAllNamed(AppRoutes.welcome);
    }
  }

  List<_GalleryEntry> _buildEntries(BuildContext context) {
    return [
      _GalleryEntry(
        icon: Icons.auto_stories_outlined,
        title: 'Welcome Carousel',
        subtitle: 'Onboarding slides, first screen a new user sees',
        onTap: () => Get.to(() => const WelcomeView()),
      ),
      _GalleryEntry(
        icon: Icons.switch_account_outlined,
        title: 'Choose Profile',
        subtitle: 'Family profile picker',
        onTap: () {
          final controller = Get.find<ProfilePickerController>();
          controller.isLoading.value = false;
          controller.user.value = fixtures.buildSocialFixture().currentUser;
          Get.to(() => const ProfilePickerView());
        },
      ),
      _GalleryEntry(
        icon: Icons.restaurant_menu_rounded,
        title: 'Food Log',
        subtitle: 'Daily meals, drinks and nutrition',
        onTap: () {
          final controller = Get.find<FoodController>();
          final data = fixtures.buildFoodLogFixture();
          controller.isLoading.value = false;
          controller.activeProfile.value = data.profile;
          controller.nutritionTargets.value = data.targets;
          controller.foodList.assignAll(data.entries);
          Get.to(
            () => const AppGradientBackground(child: FoodLogView()),
          );
        },
      ),
      _GalleryEntry(
        icon: Icons.directions_walk_rounded,
        title: 'Steps',
        subtitle: 'Activity trends and weekly history',
        onTap: () {
          final controller = Get.find<StepsController>();
          final data = fixtures.buildStepsFixture();
          controller.isLoading.value = false;
          controller.hasHealthAccess.value = true;
          controller.history.assignAll(data.history);
          controller.todaySteps.value = data.todaySteps;
          controller.distanceKm.value = data.distanceKm;
          controller.activeMinutes.value = data.activeMinutes;
          controller.caloriesBurned.value = data.caloriesBurned;
          Get.to(() => const AppGradientBackground(child: StepsView()));
        },
      ),
      _GalleryEntry(
        icon: Icons.dynamic_feed_outlined,
        title: 'Social — Feed',
        subtitle: "Your circle's shared meals",
        onTap: () => _openSocial(initialTabIndex: 1),
      ),
      _GalleryEntry(
        icon: Icons.diversity_3_outlined,
        title: 'Social — Your Profiles',
        subtitle: 'Per-profile stats across the family',
        onTap: () => _openSocial(initialTabIndex: 0),
      ),
      _GalleryEntry(
        icon: Icons.leaderboard_outlined,
        title: 'Rank',
        subtitle: 'Weekly leaderboard across the circle',
        onTap: () => _openSocial(initialTabIndex: 3),
      ),
      _GalleryEntry(
        icon: Icons.water_drop_outlined,
        title: 'Water Log',
        subtitle: 'Hydration breakdown sheet',
        onTap: () {
          final controller = Get.find<FoodController>();
          final data = fixtures.buildFoodLogFixture();
          controller.isLoading.value = false;
          controller.activeProfile.value = data.profile;
          controller.nutritionTargets.value = data.targets;
          controller.foodList.assignAll(data.entries);
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const WaterLogStatsSheet(),
          );
        },
      ),
      _GalleryEntry(
        icon: Icons.health_and_safety_outlined,
        title: 'Health Hub',
        subtitle: 'Medicines, vitals and appointments',
        onTap: () {
          final controller = Get.find<HealthHubController>();
          final data = fixtures.buildHealthHubFixture();
          controller.isLoading.value = false;
          controller.medicines.assignAll(data.medicines);
          controller.vitals.assignAll(data.vitals);
          controller.appointments.assignAll(data.appointments);
          controller.notes.assignAll(data.notes);
          controller.medicineIntakeLogs.assignAll(data.intakeLogs);
          Get.to(
            () => const AppGradientBackground(child: HealthHubView()),
          );
        },
      ),
      _GalleryEntry(
        icon: Icons.calendar_month_outlined,
        title: 'Meal Plan',
        subtitle: 'Weekly plan with adherence tracking',
        onTap: () {
          final controller = Get.find<MealPlanController>();
          final data = fixtures.buildMealPlanFixture();
          controller.isLoading.value = false;
          controller.plans.assignAll(data.plans);
          controller.itemLogs.assignAll(data.itemLogs);
          Get.to(
            () => const AppGradientBackground(child: MealPlanView()),
          );
        },
      ),
      _GalleryEntry(
        icon: Icons.event_repeat_rounded,
        title: 'Routine Plan',
        subtitle: 'Daily routine with checked-off activities',
        onTap: () {
          final controller = Get.find<RoutinePlanController>();
          final data = fixtures.buildRoutinePlanFixture();
          controller.isLoading.value = false;
          controller.plans.assignAll(data.plans);
          controller.itemLogs.assignAll(data.itemLogs);
          Get.to(
            () => const AppGradientBackground(child: RoutinePlanView()),
          );
        },
      ),
      _GalleryEntry(
        icon: Icons.favorite_border_rounded,
        title: 'Emotions Hub',
        subtitle: 'Check-ins with AI support',
        onTap: () {
          final controller = Get.find<EmotionsController>();
          controller.isLoading.value = false;
          controller.checkIns.assignAll(fixtures.buildEmotionsFixture());
          Get.to(
            () => const AppGradientBackground(child: EmotionsHubView()),
          );
        },
      ),
      _GalleryEntry(
        icon: Icons.auto_awesome_rounded,
        title: 'AI Insights',
        subtitle: "AI's daily analysis result",
        onTap: () {
          final analysis = fixtures.buildAiInsightFixture();
          Get.to(
            () => AppGradientBackground(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                    child: AISummaryView(analysis: analysis),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ];
  }

  void _openSocial({required int initialTabIndex}) {
    final social = Get.find<SocialController>();
    final dashboard = Get.find<ProfileDashboardController>();
    final data = fixtures.buildSocialFixture();

    social.isLoading.value = false;
    social.isLoadingRank.value = false;
    social.currentUser.value = data.currentUser;
    social.connections.assignAll(data.connections);
    social.sharedFeed.assignAll(data.sharedFeed);
    social.rankItems.assignAll(data.rankItems);

    dashboard.isLoadingProfiles.value = false;
    dashboard.isLoadingSummaries.value = false;
    dashboard.selectedProfile.value = null;
    dashboard.profiles.assignAll(data.profiles);
    dashboard.profileSummaries.assignAll(data.profileSummaries);

    // Pre-populate the self profile's detail lists too, so drilling into
    // "Your Profiles" -> self from the list also shows mock data instead
    // of an empty state.
    final food = fixtures.buildFoodLogFixture();
    final health = fixtures.buildHealthHubFixture();
    final mealPlan = fixtures.buildMealPlanFixture();
    final routinePlan = fixtures.buildRoutinePlanFixture();
    final steps = fixtures.buildStepsFixture();
    dashboard.foodEntries.assignAll(food.entries);
    dashboard.medicines.assignAll(health.medicines);
    dashboard.medicineIntakeLogs.assignAll(health.intakeLogs);
    dashboard.mealPlans.assignAll(mealPlan.plans);
    dashboard.mealPlanLogs.assignAll(mealPlan.itemLogs);
    dashboard.routinePlans.assignAll(routinePlan.plans);
    dashboard.routinePlanLogs.assignAll(routinePlan.itemLogs);
    dashboard.stepLogs.assignAll(steps.history);

    Get.to(
      () => AppGradientBackground(
        child: SharedFeedView(initialTabIndex: initialTabIndex),
      ),
    );
  }
}

class _GalleryEntry {
  const _GalleryEntry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}
