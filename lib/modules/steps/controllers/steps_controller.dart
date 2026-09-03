import 'package:get/get.dart';

import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/session_service.dart';
import '../../../data/models/step_entry_model.dart';
import '../../../data/repositories/step_repository.dart';
import '../utils/steps_analytics.dart';

class StepsController extends GetxController {
  final _repository = Get.find<StepRepository>();
  final _session = Get.find<SessionService>();
  final _developerGallery = Get.find<DeveloperGalleryService>();
  Worker? _profileWorker;

  final todaySteps = 0.obs;
  final stepGoal = 10000.obs;
  final distanceKm = 0.0.obs;
  final activeMinutes = 0.obs;
  final caloriesBurned = 0.obs;
  final history = <StepEntryModel>[].obs;
  final isLoading = false.obs;
  final isSyncing = false.obs;
  final hasHealthAccess = false.obs;
  final errorMessage = RxnString();
  final selectedRange = StepsRange.weekly.obs;

  double get progress {
    final goal = stepGoal.value == 0 ? 1 : stepGoal.value;
    return (todaySteps.value / goal).clamp(0, 1);
  }

  List<StepChartPoint> get chartPoints {
    switch (selectedRange.value) {
      case StepsRange.daily:
        return _buildDailyPoints();
      case StepsRange.weekly:
        return _buildWeeklyPoints();
      case StepsRange.monthly:
        return _buildMonthlyPoints();
      case StepsRange.yearly:
        return _buildYearlyPoints();
    }
  }

  String get chartTitle {
    return StepsAnalytics.chartTitle(selectedRange.value);
  }

  String get periodSummaryLabel {
    return StepsAnalytics.periodSummaryLabel(selectedRange.value);
  }

  int get currentPeriodSteps =>
      chartPoints.isEmpty ? 0 : chartPoints.last.value;

  int get previousPeriodSteps =>
      chartPoints.length < 2 ? 0 : chartPoints[chartPoints.length - 2].value;

  String get comparisonText {
    if (chartPoints.length < 2) {
      return 'Not enough history to compare yet.';
    }
    final current = currentPeriodSteps;
    final previous = previousPeriodSteps;
    final diff = current - previous;
    final direction = diff >= 0 ? 'up' : 'down';
    final percent = previous == 0
        ? 100
        : ((diff.abs() / previous) * 100).round();
    return '$percent% $direction vs previous ${StepsAnalytics.rangeNoun(selectedRange.value)}';
  }

  String get currentPeriodLabel =>
      chartPoints.isEmpty ? '' : chartPoints.last.label;

  @override
  void onInit() {
    super.onInit();
    _profileWorker = ever<String?>(
      _session.activeProfileId,
      (_) => loadSteps(),
    );
    loadSteps();
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    super.onClose();
  }

  /// Loads this profile's already-synced step history from Supabase. Fast
  /// and doesn't touch the device's health APIs — use [syncFromDevice] to
  /// pull fresh data from the phone.
  Future<void> loadSteps() async {
    if (_developerGallery.isPreviewing.value) return;
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      history.clear();
      _resetTodayMetrics();
      hasHealthAccess.value = false;
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final logs = await _repository.getStoredStepLogs(
        userId: userId,
        profileId: profileId,
      );
      history.assignAll(logs);
      _applyTodayMetrics(logs);
      hasHealthAccess.value = logs.isNotEmpty;
    } catch (error) {
      history.clear();
      _resetTodayMetrics();
      hasHealthAccess.value = false;
      errorMessage.value = '$error';
    } finally {
      isLoading.value = false;
    }
  }

  /// Fetches fresh steps from the device's Apple Health / Health Connect
  /// data and logs them against the currently active profile.
  Future<void> syncFromDevice() async {
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      return;
    }

    isSyncing.value = true;
    errorMessage.value = null;
    try {
      final deviceLogs = await _repository.getStepLogs(
        userId: userId,
        profileId: profileId,
      );
      await _repository.syncStepLogs(deviceLogs.take(366).toList());
      await loadSteps();
    } catch (error) {
      errorMessage.value = '$error';
    } finally {
      isSyncing.value = false;
    }
  }

  void _applyTodayMetrics(List<StepEntryModel> logs) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    StepEntryModel? todayEntry;
    for (final entry in logs) {
      final entryDay = DateTime(entry.date.year, entry.date.month, entry.date.day);
      if (entryDay == today) {
        todayEntry = entry;
        break;
      }
    }
    todaySteps.value = todayEntry?.steps ?? 0;
    distanceKm.value = todayEntry?.distanceKm ?? 0;
    activeMinutes.value = todayEntry?.activeMinutes ?? 0;
    caloriesBurned.value = todayEntry?.caloriesBurned ?? 0;
  }

  void _resetTodayMetrics() {
    todaySteps.value = 0;
    distanceKm.value = 0;
    activeMinutes.value = 0;
    caloriesBurned.value = 0;
  }

  List<StepChartPoint> _buildDailyPoints() {
    return StepsAnalytics.buildChartPoints(
      history: history,
      range: StepsRange.daily,
    );
  }

  List<StepChartPoint> _buildWeeklyPoints() {
    return StepsAnalytics.buildChartPoints(
      history: history,
      range: StepsRange.weekly,
    );
  }

  List<StepChartPoint> _buildMonthlyPoints() {
    return StepsAnalytics.buildChartPoints(
      history: history,
      range: StepsRange.monthly,
    );
  }

  List<StepChartPoint> _buildYearlyPoints() {
    return StepsAnalytics.buildChartPoints(
      history: history,
      range: StepsRange.yearly,
    );
  }
}
