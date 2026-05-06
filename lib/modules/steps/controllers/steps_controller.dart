import 'package:get/get.dart';

import '../../../core/services/session_service.dart';
import '../../../data/models/step_entry_model.dart';
import '../../../data/repositories/step_repository.dart';
import '../utils/steps_analytics.dart';

class StepsController extends GetxController {
  final _repository = Get.find<StepRepository>();
  final _session = Get.find<SessionService>();

  final todaySteps = 0.obs;
  final stepGoal = 10000.obs;
  final distanceKm = 0.0.obs;
  final activeMinutes = 0.obs;
  final caloriesBurned = 0.obs;
  final history = <StepEntryModel>[].obs;
  final isLoading = false.obs;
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
    loadSteps();
  }

  Future<void> loadSteps() async {
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final logs = await _repository.getStepLogs(
        userId: userId,
        profileId: profileId,
      );
      history.assignAll(logs);
      await _repository.syncStepLogs(logs.take(366).toList());

      final todayEntry = logs.isEmpty ? null : logs.first;
      todaySteps.value = todayEntry?.steps ?? 0;
      distanceKm.value = todayEntry?.distanceKm ?? 0;
      activeMinutes.value = todayEntry?.activeMinutes ?? 0;
      caloriesBurned.value = todayEntry?.caloriesBurned ?? 0;
      hasHealthAccess.value = true;
    } catch (error) {
      history.clear();
      todaySteps.value = 0;
      distanceKm.value = 0;
      activeMinutes.value = 0;
      caloriesBurned.value = 0;
      hasHealthAccess.value = false;
      errorMessage.value = '$error';
    } finally {
      isLoading.value = false;
    }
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
