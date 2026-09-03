import '../../data/models/account_profile_model.dart';
import '../../data/models/food_entry_model.dart';
import '../../data/models/meal_plan_model.dart';
import '../../data/models/nutrition_targets_model.dart';
import '../../data/models/nutrition_totals_model.dart';
import '../../data/models/routine_plan_model.dart';

/// How many scheduled items were matched against how many were scheduled,
/// for a meal or routine plan over some date window. [total] is 0 when the
/// profile has no plan (or nothing scheduled) in the window — callers should
/// treat that as "no plan", not "0% adherence".
class PlanAdherence {
  const PlanAdherence({required this.total, required this.matched});

  final int total;
  final int matched;

  bool get hasPlan => total > 0;

  int? get percent => total == 0 ? null : ((matched / total) * 100).round();
}

/// Shared definitions for "how healthy/consistent is this profile" so the
/// Social Rank tab and the Your Profiles dashboard always agree.
class WellnessScoring {
  const WellnessScoring._();

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Days (out of the entries given) where logged calories fall within the
  /// profile's nutrition target band (or a generic band if no target can be
  /// computed for the profile yet). Days with no calories logged don't count
  /// either way.
  static int healthyNutritionDays(
    AccountProfileModel profile,
    List<FoodEntryModel> entries,
  ) {
    final targets = NutritionTargetsCalculator.forProfile(profile);
    final byDay = <DateTime, List<FoodEntryModel>>{};
    for (final entry in entries) {
      final day = dateOnly(entry.createdAt);
      byDay.putIfAbsent(day, () => <FoodEntryModel>[]).add(entry);
    }

    var healthyDays = 0;
    for (final dayEntries in byDay.values) {
      final totals = NutritionTotalsEstimator.fromEntries(dayEntries);
      if (totals.caloriesKcal == 0) {
        continue;
      }
      if (targets == null) {
        if (totals.caloriesKcal >= 1400 && totals.caloriesKcal <= 2800) {
          healthyDays++;
        }
        continue;
      }
      final low = targets.caloriesKcal * 0.85;
      final high = targets.caloriesKcal * 1.15;
      if (totals.caloriesKcal >= low && totals.caloriesKcal <= high) {
        healthyDays++;
      }
    }
    return healthyDays;
  }

  static PlanAdherence mealPlanAdherence({
    required List<MealPlanModel> plans,
    required List<MealPlanItemLogModel> logs,
    required DateTime windowStart,
    required DateTime today,
  }) {
    var total = 0;
    var matched = 0;
    for (final plan in plans) {
      final createdDay = dateOnly(plan.createdAt);
      var day = createdDay.isAfter(windowStart) ? createdDay : windowStart;
      while (!day.isAfter(today)) {
        for (final item in plan.items) {
          if (item.appliesOn(day)) {
            total++;
            final log = logs.where(
              (entry) =>
                  entry.planId == plan.id &&
                  entry.itemId == item.id &&
                  isSameDay(entry.logDate, day),
            );
            if (log.isNotEmpty && log.first.status == 'followed') {
              matched++;
            }
          }
        }
        day = day.add(const Duration(days: 1));
      }
    }
    return PlanAdherence(total: total, matched: matched);
  }

  static PlanAdherence routinePlanAdherence({
    required List<RoutinePlanModel> plans,
    required List<RoutineItemLogModel> logs,
    required DateTime windowStart,
    required DateTime today,
  }) {
    var total = 0;
    var matched = 0;
    for (final plan in plans) {
      final createdDay = dateOnly(plan.createdAt);
      var day = createdDay.isAfter(windowStart) ? createdDay : windowStart;
      while (!day.isAfter(today)) {
        for (final item in plan.items) {
          total++;
          final log = logs.where(
            (entry) =>
                entry.planId == plan.id &&
                entry.itemId == item.id &&
                isSameDay(entry.logDate, day),
          );
          if (log.isNotEmpty && log.first.status == 'done') {
            matched++;
          }
        }
        day = day.add(const Duration(days: 1));
      }
    }
    return PlanAdherence(total: total, matched: matched);
  }

  /// 0-100 composite "how well is this profile doing overall this week",
  /// averaging normalized steps/water/nutrition/meal-plan/routine-plan
  /// scores. A missing plan contributes 0 rather than being excluded, so a
  /// profile with real plans it's following outranks one with none.
  static double compositeWeeklyScore({
    required int weeklySteps,
    required int weeklyWaterMl,
    required int healthyNutritionDays,
    required PlanAdherence mealPlan,
    required PlanAdherence routinePlan,
  }) {
    final stepsScore = (weeklySteps / 70000 * 100).clamp(0, 100);
    final waterScore = (weeklyWaterMl / 14000 * 100).clamp(0, 100);
    final nutritionScore = (healthyNutritionDays / 7 * 100).clamp(0, 100);
    final mealScore = (mealPlan.percent ?? 0).clamp(0, 100);
    final routineScore = (routinePlan.percent ?? 0).clamp(0, 100);
    return (stepsScore + waterScore + nutritionScore + mealScore + routineScore) /
        5;
  }
}
