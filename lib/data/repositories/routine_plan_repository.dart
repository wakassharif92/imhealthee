import '../models/routine_plan_model.dart';
import '../providers/routine_plan_provider.dart';

class RoutinePlanRepository {
  RoutinePlanRepository(this._provider);

  final RoutinePlanProvider _provider;

  Future<List<RoutinePlanModel>> getRoutinePlans({
    required String userId,
    required String profileId,
  }) {
    return _provider.fetchRoutinePlans(userId: userId, profileId: profileId);
  }

  Future<RoutinePlanModel> addRoutinePlan({
    required String userId,
    required String profileId,
    required String title,
    required String mode,
    required String source,
    required String context,
    required String aiSuggestion,
    required List<RoutinePlanItemModel> items,
    required bool isActive,
  }) {
    final now = DateTime.now();
    return _provider.addRoutinePlan(
      RoutinePlanModel(
        id: '',
        userId: userId,
        profileId: profileId,
        title: title,
        mode: mode,
        source: source,
        context: context,
        aiSuggestion: aiSuggestion,
        items: items,
        isActive: isActive,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<RoutinePlanModel> updateRoutinePlan({
    required String id,
    required String userId,
    required String profileId,
    required String title,
    required String mode,
    required String source,
    required String context,
    required String aiSuggestion,
    required List<RoutinePlanItemModel> items,
    required bool isActive,
    required DateTime createdAt,
  }) {
    return _provider.updateRoutinePlan(
      RoutinePlanModel(
        id: id,
        userId: userId,
        profileId: profileId,
        title: title,
        mode: mode,
        source: source,
        context: context,
        aiSuggestion: aiSuggestion,
        items: items,
        isActive: isActive,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> deleteRoutinePlan(String id) {
    return _provider.deleteRoutinePlan(id);
  }

  Future<List<RoutineItemLogModel>> getItemLogs({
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

  Future<RoutineItemLogModel> markItemStatus({
    required String userId,
    required String profileId,
    required String planId,
    required String itemId,
    required DateTime logDate,
    required String status,
  }) {
    final now = DateTime.now();
    return _provider.upsertItemLog(
      RoutineItemLogModel(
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
