import '../models/step_entry_model.dart';
import '../providers/step_provider.dart';

class StepRepository {
  StepRepository(this._provider);

  final StepProvider _provider;

  Future<List<StepEntryModel>> getStepLogs({
    required String userId,
    required String profileId,
  }) {
    return _provider.fetchStepLogs(userId: userId, profileId: profileId);
  }

  Future<List<StepEntryModel>> getStoredStepLogs({
    required String userId,
    required String profileId,
  }) {
    return _provider.fetchStoredStepLogs(userId: userId, profileId: profileId);
  }

  Future<List<StepEntryModel>> getStepLogsInRange({
    required String userId,
    required String profileId,
    required DateTime from,
    required DateTime to,
  }) async {
    final logs = await getStoredStepLogs(userId: userId, profileId: profileId);
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day, 23, 59, 59, 999);

    return logs
        .where(
          (entry) => !entry.date.isBefore(start) && !entry.date.isAfter(end),
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> syncStepLogs(List<StepEntryModel> logs) {
    return _provider.syncStepLogs(logs);
  }

  Future<List<StepEntryModel>> getRemoteStepLogsForUser(String userId) {
    return _provider.fetchRemoteStepLogsForUser(userId);
  }
}
