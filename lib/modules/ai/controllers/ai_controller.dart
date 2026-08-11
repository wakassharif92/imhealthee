import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/subscription_service.dart';
import '../../../data/models/analysis_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/repositories/ai_repository.dart';

class AIController extends GetxController {
  static const _pageSize = 10;

  final _repository = Get.find<AIRepository>();
  final _session = Get.find<SessionService>();
  final _subscriptionService = Get.find<SubscriptionService>();

  final analyses = <AnalysisModel>[].obs;
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final hasMore = true.obs;
  final actionInProgress = ''.obs;
  int _offset = 0;

  @override
  void onInit() {
    super.onInit();
    loadHistory();
  }

  Future<void> loadHistory() async {
    final profileId = _session.activeProfileId.value;
    final userId = _session.userId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      analyses.clear();
      hasMore.value = true;
      _offset = 0;
      return;
    }

    isLoading.value = true;
    try {
      final history = await _repository.fetchHistory(
        userId: userId,
        profileId: profileId,
        limit: _pageSize,
        offset: 0,
      );
      analyses.assignAll(history);
      _offset = history.length;
      hasMore.value = history.length == _pageSize;
    } catch (error) {
      Get.snackbar('Atom AI', '$error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMoreHistory() async {
    if (isLoading.value ||
        isLoadingMore.value ||
        !hasMore.value ||
        actionInProgress.value.isNotEmpty) {
      return;
    }

    final profileId = _session.activeProfileId.value;
    final userId = _session.userId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      return;
    }

    isLoadingMore.value = true;
    try {
      final history = await _repository.fetchHistory(
        userId: userId,
        profileId: profileId,
        limit: _pageSize,
        offset: _offset,
      );
      if (history.isEmpty) {
        hasMore.value = false;
      } else {
        analyses.addAll(history);
        _offset += history.length;
        hasMore.value = history.length == _pageSize;
      }
    } catch (error) {
      Get.snackbar('Atom AI', '$error');
    } finally {
      isLoadingMore.value = false;
    }
  }

  Future<AnalysisModel> saveFoodInsight(FoodEntryModel entry) async {
    _requireAiConsent();
    final analysis = await _repository.createFoodEntryInsight(
      userId: _session.userId.value,
      profileId: _requireProfileId(),
      entry: entry,
    );
    await _subscriptionService.consumeAi();
    _insertAnalysis(analysis);
    return analysis;
  }

  Future<AnalysisModel> saveDailyInsight(DateTime date) async {
    _requireAiConsent();
    final title = _isSameDay(date, DateTime.now())
        ? "Today's insight"
        : _isSameDay(
            date,
            DateTime.now().subtract(const Duration(days: 1)),
          )
            ? "Yesterday's insight"
            : 'Daily insight';
    final analysis = await _repository.createDailyInsight(
      userId: _session.userId.value,
      profileId: _requireProfileId(),
      date: date,
      title: title,
    );
    await _subscriptionService.consumeAi();
    _insertAnalysis(analysis);
    return analysis;
  }

  Future<AnalysisModel> runTodayInsight() async {
    actionInProgress.value = 'today_insight';
    try {
      return await saveDailyInsight(DateTime.now());
    } finally {
      actionInProgress.value = '';
    }
  }

  Future<AnalysisModel> runYesterdayInsight() async {
    actionInProgress.value = 'yesterday_insight';
    try {
      return await saveDailyInsight(
        DateTime.now().subtract(const Duration(days: 1)),
      );
    } finally {
      actionInProgress.value = '';
    }
  }

  Future<AnalysisModel> runComparison(String type) async {
    _requireAiConsent();
    actionInProgress.value = type;
    try {
      final analysis = await _repository.createComparisonInsight(
        userId: _session.userId.value,
        profileId: _requireProfileId(),
        type: type,
      );
      await _subscriptionService.consumeAi();
      _insertAnalysis(analysis);
      return analysis;
    } finally {
      actionInProgress.value = '';
    }
  }

  String labelForType(String type) {
    switch (type) {
      case AppConstants.analysisWeekly:
        return 'This week vs previous week';
      case AppConstants.analysisMonthly:
        return 'This month vs previous month';
      case AppConstants.analysisYearly:
        return 'This year vs previous year';
      default:
        return 'Insight';
    }
  }

  Future<bool> canUseAi(String featureName) {
    if (!_session.hasGrantedAiConsent.value) {
      Get.snackbar(
        'Atom AI',
        'Please allow AI data sharing first to use $featureName.',
      );
      return Future<bool>.value(false);
    }
    return _subscriptionService.canUseAi(featureName: featureName);
  }

  void _insertAnalysis(AnalysisModel analysis) {
    analyses.removeWhere((item) => item.id == analysis.id);
    analyses.insert(0, analysis);
  }

  String _requireProfileId() {
    final profileId = _session.activeProfileId.value;
    if (profileId == null || profileId.isEmpty) {
      throw Exception('Choose a profile before using Atom AI.');
    }
    return profileId;
  }

  void _requireAiConsent() {
    if (!_session.hasGrantedAiConsent.value) {
      throw Exception('Please allow AI data sharing before using Atom AI.');
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
