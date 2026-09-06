import '../models/meal_plan_model.dart';
import '../providers/meal_plan_provider.dart';

class MealPlanRepository {
  MealPlanRepository(this._provider);

  final MealPlanProvider _provider;

  Future<List<MealPlanModel>> getMealPlans({
    required String userId,
    required String profileId,
  }) {
    return _provider.fetchMealPlans(userId: userId, profileId: profileId);
  }

  Future<MealPlanModel> addMealPlan({
    required String userId,
    required String profileId,
    required String title,
    required String purpose,
    required String source,
    required String notes,
    required String aiReview,
    required List<MealPlanItemModel> items,
  }) {
    final now = DateTime.now();
    return _provider.addMealPlan(
      MealPlanModel(
        id: '',
        userId: userId,
        profileId: profileId,
        title: title,
        purpose: purpose,
        source: source,
        notes: notes,
        aiReview: aiReview,
        items: items,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<MealPlanModel> updateMealPlan({
    required String id,
    required String userId,
    required String profileId,
    required String title,
    required String purpose,
    required String source,
    required String notes,
    required String aiReview,
    required List<MealPlanItemModel> items,
    required DateTime createdAt,
  }) {
    // Deliberately rebuilt without aiScore/aiTag/aiChecks: a saved edit means
    // the meals are no longer the ones that were scored, so the previous
    // checks are cleared rather than left showing against changed meals.
    // Per-meal macro estimates ride along inside `items`, so untouched meals
    // keep theirs while an edited meal comes back with none.
    return _provider.updateMealPlan(
      MealPlanModel(
        id: id,
        userId: userId,
        profileId: profileId,
        title: title,
        purpose: purpose,
        source: source,
        notes: notes,
        aiReview: aiReview,
        items: items,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  /// Persists an already-built plan as-is. Used after an AI check, which
  /// writes the score, tag and per-meal macro estimates back onto the plan
  /// in one go rather than through the field-by-field update path.
  Future<MealPlanModel> savePlan(MealPlanModel plan) {
    return _provider.updateMealPlan(plan);
  }

  Future<void> deleteMealPlan(String id) {
    return _provider.deleteMealPlan(id);
  }

  Future<List<MealPlanItemLogModel>> getItemLogs({
    required String userId,
    required String profileId,
    required DateTime start,
    required DateTime end,
  }) {
    return _provider.fetchItemLogs(
      userId: userId,
      profileId: profileId,
      start: start,
      end: end,
    );
  }

  Future<MealPlanItemLogModel> markItemStatus({
    required String userId,
    required String profileId,
    required String planId,
    required String itemId,
    required DateTime logDate,
    required String status,
  }) {
    final now = DateTime.now();
    return _provider.upsertItemLog(
      MealPlanItemLogModel(
        id: '',
        userId: userId,
        profileId: profileId,
        planId: planId,
        itemId: itemId,
        logDate: DateTime(logDate.year, logDate.month, logDate.day),
        status: status,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }
}
