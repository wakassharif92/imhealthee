import 'dart:async';

import 'package:get/get.dart';

import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/utils/wellness_scoring.dart';
import '../../../data/models/account_profile_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/health_hub_models.dart';
import '../../../data/models/meal_plan_model.dart';
import '../../../data/models/nutrition_totals_model.dart';
import '../../../data/models/routine_plan_model.dart';
import '../../../data/models/step_entry_model.dart';
import '../../../data/repositories/food_repository.dart';
import '../../../data/repositories/health_hub_repository.dart';
import '../../../data/repositories/meal_plan_repository.dart';
import '../../../data/repositories/routine_plan_repository.dart';
import '../../../data/repositories/step_repository.dart';
import '../../../data/repositories/user_repository.dart';

/// A quick weekly snapshot for one of the account's own profiles, used to
/// rank the profile list itself ("which profile is doing best overall").
class ProfileSummary {
  const ProfileSummary({
    required this.profile,
    required this.weeklySteps,
    required this.weeklyWaterMl,
    required this.healthyNutritionDays,
    required this.mealPlan,
    required this.routinePlan,
    required this.compositeScore,
  });

  final AccountProfileModel profile;
  final int weeklySteps;
  final int weeklyWaterMl;
  final int healthyNutritionDays;
  final PlanAdherence mealPlan;
  final PlanAdherence routinePlan;
  final double compositeScore;
}

/// Read-only dashboard for the current account's own sub-profiles. Unlike
/// the rest of the app, every load here takes an explicit profileId and
/// never touches [SessionService.activeProfileId] — viewing another of your
/// profiles must never switch which profile the rest of the app is using.
class ProfileDashboardController extends GetxController {
  final _userRepository = Get.find<UserRepository>();
  final _foodRepository = Get.find<FoodRepository>();
  final _healthHubRepository = Get.find<HealthHubRepository>();
  final _mealPlanRepository = Get.find<MealPlanRepository>();
  final _routinePlanRepository = Get.find<RoutinePlanRepository>();
  final _stepRepository = Get.find<StepRepository>();
  final _session = Get.find<SessionService>();
  final _developerGallery = Get.find<DeveloperGalleryService>();

  final profiles = <AccountProfileModel>[].obs;
  final isLoadingProfiles = false.obs;
  final profileSummaries = <ProfileSummary>[].obs;
  final isLoadingSummaries = false.obs;

  final selectedProfile = Rxn<AccountProfileModel>();
  final isLoadingDetail = false.obs;
  final hasLoadedDetailOnce = false.obs;

  final foodEntries = <FoodEntryModel>[].obs;
  final medicines = <MedicineReminderModel>[].obs;
  final medicineIntakeLogs = <MedicineIntakeLogModel>[].obs;
  final mealPlans = <MealPlanModel>[].obs;
  final mealPlanLogs = <MealPlanItemLogModel>[].obs;
  final routinePlans = <RoutinePlanModel>[].obs;
  final routinePlanLogs = <RoutineItemLogModel>[].obs;
  final stepLogs = <StepEntryModel>[].obs;

  static const _historyDays = 29;
  static const _weekDays = 6;

  @override
  void onInit() {
    super.onInit();
    loadProfiles();
  }

  Future<void> loadProfiles() async {
    if (_developerGallery.isPreviewing.value) return;
    final userId = _session.userId.value;
    if (userId.isEmpty) {
      profiles.clear();
      profileSummaries.clear();
      return;
    }
    isLoadingProfiles.value = true;
    try {
      final user = await _userRepository.getCurrentUser(userId);
      profiles.assignAll(user.profiles);
      unawaited(_loadSummaries(userId));
    } catch (error) {
      Get.snackbar('Your Profiles', '$error');
    } finally {
      isLoadingProfiles.value = false;
    }
  }

  Future<void> _loadSummaries(String userId) async {
    if (profiles.isEmpty) {
      profileSummaries.clear();
      return;
    }
    isLoadingSummaries.value = true;
    try {
      final today = _dateOnly(DateTime.now());
      final windowStart = today.subtract(const Duration(days: _weekDays));

      final summaries = await Future.wait(
        profiles.map((profile) async {
          final results = await Future.wait<dynamic>([
            _foodRepository.getFoodLogs(userId: userId, profileId: profile.id),
            _stepRepository.getStoredStepLogs(
              userId: userId,
              profileId: profile.id,
            ),
            _mealPlanRepository.getMealPlans(
              userId: userId,
              profileId: profile.id,
            ),
            _mealPlanRepository.getItemLogs(
              userId: userId,
              profileId: profile.id,
              start: windowStart,
              end: today,
            ),
            _routinePlanRepository.getRoutinePlans(
              userId: userId,
              profileId: profile.id,
            ),
            _routinePlanRepository.getItemLogs(
              userId: userId,
              profileId: profile.id,
              start: windowStart,
              end: today,
            ),
          ]);

          final weekFood = (results[0] as List<FoodEntryModel>)
              .where((entry) => !_dateOnly(entry.createdAt).isBefore(windowStart))
              .toList();
          final weekSteps = (results[1] as List<StepEntryModel>)
              .where((entry) => !_dateOnly(entry.date).isBefore(windowStart))
              .toList();
          final mealPlanAdherence = WellnessScoring.mealPlanAdherence(
            plans: results[2] as List<MealPlanModel>,
            logs: results[3] as List<MealPlanItemLogModel>,
            windowStart: windowStart,
            today: today,
          );
          final routinePlanAdherence = WellnessScoring.routinePlanAdherence(
            plans: results[4] as List<RoutinePlanModel>,
            logs: results[5] as List<RoutineItemLogModel>,
            windowStart: windowStart,
            today: today,
          );

          final totals = NutritionTotalsEstimator.fromEntries(weekFood);
          final weeklySteps =
              weekSteps.fold<int>(0, (sum, entry) => sum + entry.steps);
          final healthyDays =
              WellnessScoring.healthyNutritionDays(profile, weekFood);

          return ProfileSummary(
            profile: profile,
            weeklySteps: weeklySteps,
            weeklyWaterMl: totals.waterMl,
            healthyNutritionDays: healthyDays,
            mealPlan: mealPlanAdherence,
            routinePlan: routinePlanAdherence,
            compositeScore: WellnessScoring.compositeWeeklyScore(
              weeklySteps: weeklySteps,
              weeklyWaterMl: totals.waterMl,
              healthyNutritionDays: healthyDays,
              mealPlan: mealPlanAdherence,
              routinePlan: routinePlanAdherence,
            ),
          );
        }),
      );

      summaries.sort((a, b) => b.compositeScore.compareTo(a.compositeScore));
      profileSummaries.assignAll(summaries);
    } catch (error) {
      Get.snackbar('Your Profiles', '$error');
    } finally {
      isLoadingSummaries.value = false;
    }
  }

  Future<void> openProfile(AccountProfileModel profile) async {
    selectedProfile.value = profile;
    hasLoadedDetailOnce.value = false;
    await loadProfileDetail(profile);
  }

  void closeProfile() {
    selectedProfile.value = null;
    hasLoadedDetailOnce.value = false;
    foodEntries.clear();
    medicines.clear();
    medicineIntakeLogs.clear();
    mealPlans.clear();
    mealPlanLogs.clear();
    routinePlans.clear();
    routinePlanLogs.clear();
    stepLogs.clear();
  }

  Future<void> loadProfileDetail(AccountProfileModel profile) async {
    if (_developerGallery.isPreviewing.value) {
      // Mock data for the selected profile is pre-populated by the
      // Developer Gallery before navigation; just mark it as loaded so the
      // detail view renders instead of spinning forever.
      isLoadingDetail.value = false;
      hasLoadedDetailOnce.value = true;
      return;
    }
    final userId = _session.userId.value;
    if (userId.isEmpty) {
      return;
    }

    isLoadingDetail.value = true;
    final today = _dateOnly(DateTime.now());
    final rangeStart = today.subtract(const Duration(days: _historyDays));

    try {
      final results = await Future.wait<dynamic>([
        _foodRepository.getFoodLogs(userId: userId, profileId: profile.id),
        _healthHubRepository.fetchAll(userId: userId, profileId: profile.id),
        _healthHubRepository.getIntakeLogs(
          userId: userId,
          profileId: profile.id,
          start: rangeStart,
          end: today,
        ),
        _mealPlanRepository.getMealPlans(userId: userId, profileId: profile.id),
        _mealPlanRepository.getItemLogs(
          userId: userId,
          profileId: profile.id,
          start: rangeStart,
          end: today,
        ),
        _routinePlanRepository.getRoutinePlans(
          userId: userId,
          profileId: profile.id,
        ),
        _routinePlanRepository.getItemLogs(
          userId: userId,
          profileId: profile.id,
          start: rangeStart,
          end: today,
        ),
        _stepRepository.getStoredStepLogs(userId: userId, profileId: profile.id),
      ]);

      foodEntries.assignAll(results[0] as List<FoodEntryModel>);
      final bundle = results[1] as HealthHubBundle;
      medicines.assignAll(bundle.medicines);
      medicineIntakeLogs.assignAll(results[2] as List<MedicineIntakeLogModel>);
      mealPlans.assignAll(results[3] as List<MealPlanModel>);
      mealPlanLogs.assignAll(results[4] as List<MealPlanItemLogModel>);
      routinePlans.assignAll(results[5] as List<RoutinePlanModel>);
      routinePlanLogs.assignAll(results[6] as List<RoutineItemLogModel>);
      stepLogs.assignAll(results[7] as List<StepEntryModel>);
    } catch (error) {
      Get.snackbar('Your Profiles', '$error');
    } finally {
      isLoadingDetail.value = false;
      hasLoadedDetailOnce.value = true;
    }
  }

  List<MedicineReminderModel> get todaysMedicines {
    final today = DateTime.now();
    return medicines.where((medicine) => medicine.isActiveOn(today)).toList();
  }

  List<MedicineReminderModel> get tomorrowsMedicines {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return medicines
        .where((medicine) => medicine.isActiveOn(tomorrow))
        .toList();
  }

  String doseStatusFor({
    required MedicineReminderModel medicine,
    required MedicineDoseModel dose,
    required DateTime date,
  }) {
    final targetDate = _dateOnly(date);
    final log = medicineIntakeLogs.firstWhereOrNull(
      (item) =>
          item.medicineId == medicine.id &&
          item.doseId == dose.id &&
          WellnessScoring.isSameDay(item.logDate, targetDate),
    );
    return log?.status ?? 'pending';
  }

  /// Null when there are no medicines at all — distinct from a real 0%.
  int? get medicineAdherencePercent {
    if (medicines.isEmpty) {
      return null;
    }
    var total = 0;
    var taken = 0;
    final today = _dateOnly(DateTime.now());
    final windowStart = today.subtract(const Duration(days: _historyDays));

    for (final medicine in medicines) {
      final createdDay = _dateOnly(medicine.createdAt);
      final start = createdDay.isAfter(windowStart) ? createdDay : windowStart;
      var day = start;
      while (!day.isAfter(today)) {
        if (medicine.isActiveOn(day)) {
          for (final dose in medicine.doses) {
            total++;
            if (doseStatusFor(medicine: medicine, dose: dose, date: day) ==
                'taken') {
              taken++;
            }
          }
        }
        day = day.add(const Duration(days: 1));
      }
    }
    return total == 0 ? null : ((taken / total) * 100).round();
  }

  /// Null when there's no meal plan scheduled in the window — distinct from
  /// a real 0% adherence.
  int? get mealPlanAdherencePercent {
    final today = _dateOnly(DateTime.now());
    final windowStart = today.subtract(const Duration(days: _historyDays));
    return WellnessScoring.mealPlanAdherence(
      plans: mealPlans,
      logs: mealPlanLogs,
      windowStart: windowStart,
      today: today,
    ).percent;
  }

  /// Null when there's no routine plan scheduled in the window.
  int? get routineAdherencePercent {
    final today = _dateOnly(DateTime.now());
    final windowStart = today.subtract(const Duration(days: _historyDays));
    return WellnessScoring.routinePlanAdherence(
      plans: routinePlans,
      logs: routinePlanLogs,
      windowStart: windowStart,
      today: today,
    ).percent;
  }

  Map<DateTime, NutritionTotalsModel> get nutritionByDay {
    final today = _dateOnly(DateTime.now());
    final cutoff = today.subtract(const Duration(days: _weekDays));
    final groups = <DateTime, List<FoodEntryModel>>{};
    for (final entry in foodEntries) {
      final day = _dateOnly(entry.createdAt);
      if (day.isBefore(cutoff)) {
        continue;
      }
      groups.putIfAbsent(day, () => <FoodEntryModel>[]).add(entry);
    }
    final sortedKeys = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return {
      for (final key in sortedKeys)
        key: NutritionTotalsEstimator.fromEntries(groups[key]!),
    };
  }

  int get waterMlToday {
    final today = DateTime.now();
    final entries =
        foodEntries.where((entry) => WellnessScoring.isSameDay(entry.createdAt, today));
    return NutritionTotalsEstimator.fromEntries(entries.toList()).waterMl;
  }

  int get waterMlThisWeek {
    final today = _dateOnly(DateTime.now());
    final cutoff = today.subtract(const Duration(days: _weekDays));
    final entries =
        foodEntries.where((entry) => !_dateOnly(entry.createdAt).isBefore(cutoff));
    return NutritionTotalsEstimator.fromEntries(entries.toList()).waterMl;
  }

  int get stepsToday {
    final today = DateTime.now();
    final entry =
        stepLogs.firstWhereOrNull((item) => WellnessScoring.isSameDay(item.date, today));
    return entry?.steps ?? 0;
  }

  int get stepsThisWeek {
    final today = _dateOnly(DateTime.now());
    final cutoff = today.subtract(const Duration(days: _weekDays));
    return stepLogs
        .where((entry) => !_dateOnly(entry.date).isBefore(cutoff))
        .fold<int>(0, (sum, entry) => sum + entry.steps);
  }

  MealPlanModel? get activeMealPlan => mealPlans.isEmpty ? null : mealPlans.first;

  RoutinePlanModel? get activeRoutinePlan =>
      routinePlans.isEmpty ? null : routinePlans.first;

  DateTime _dateOnly(DateTime date) => WellnessScoring.dateOnly(date);
}
