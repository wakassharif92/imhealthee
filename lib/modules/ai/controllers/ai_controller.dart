import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/subscription_service.dart';
import '../../../data/models/analysis_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/meal_plan_model.dart';
import '../../../data/models/routine_plan_model.dart';
import '../../../data/repositories/ai_repository.dart';
import '../../food_log/controllers/food_controller.dart';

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
  /// Narrates what a Daily Insight call is currently doing, shown by the
  /// loading sheet so a slow AI response doesn't read as a frozen app.
  final insightStatus = ''.obs;
  int _offset = 0;
  Worker? _profileWorker;

  @override
  void onInit() {
    super.onInit();
    _profileWorker = ever<String?>(
      _session.activeProfileId,
      (_) => loadHistory(),
    );
    loadHistory();
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    super.onClose();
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
      Get.snackbar('AI', '$error');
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
      Get.snackbar('AI', '$error');
    } finally {
      isLoadingMore.value = false;
    }
  }

  Future<AnalysisModel> saveFoodInsight(FoodEntryModel entry) async {
    _requireAiConsent();
    final hasImage = entry.imageUrl != null && entry.imageUrl!.isNotEmpty;
    final cost = hasImage ? AiCreditCost.heavy : AiCreditCost.standard;
    final canUse = await _subscriptionService.canUseAi(
      cost: cost,
      featureName: entry.isDrink ? 'Drink AI insights' : 'Meal AI insights',
    );
    if (!canUse) {
      throw Exception('AI insight is not available right now.');
    }
    final outcome = await _repository.createFoodEntryInsight(
      userId: _session.userId.value,
      profileId: _requireProfileId(),
      entry: entry,
    );
    if (!outcome.usedFallback) {
      await _subscriptionService.consumeAi(cost: cost);
    }
    _insertAnalysis(outcome.analysis);
    return outcome.analysis;
  }

  Future<AnalysisModel> saveDailyInsight(DateTime date) async {
    _requireAiConsent();
    insightStatus.value = 'Checking your plan...';
    final canUse = await _subscriptionService.canUseAi(
      cost: AiCreditCost.standard,
      featureName: 'Daily insight',
    );
    if (!canUse) {
      throw Exception('AI insight is not available right now.');
    }
    final title = _isSameDay(date, DateTime.now())
        ? "Today's insight"
        : _isSameDay(
            date,
            DateTime.now().subtract(const Duration(days: 1)),
          )
            ? "Yesterday's insight"
            : 'Daily insight';

    // The insight now breaks nutrition down per macro, which needs each
    // log's macros calculated first. If the user skipped "Calculate
    // nutrition" and jumped straight to a daily insight (from here or from
    // the Food Log day-card button), do it now so those numbers aren't
    // empty. calculateMissingNutrition already skips anything already
    // calculated, so this is a no-op when nothing is pending.
    final dayEntries = Get.find<FoodController>()
        .foodList
        .where((entry) => _isSameDay(entry.createdAt, date))
        .toList();
    if (dayEntries.isNotEmpty) {
      insightStatus.value = 'Calculating meal macros...';
      // Not charged separately — the daily insight's own standard-cost
      // charge below already covers this bundled prerequisite step.
      await Get.find<FoodController>().calculateMissingNutrition(
        dayEntries,
        chargeCredits: false,
      );
    }

    insightStatus.value =
        'Analyzing your day — a full review can take up to a minute...';
    final outcome = await _repository.createDailyInsight(
      userId: _session.userId.value,
      profileId: _requireProfileId(),
      date: date,
      title: title,
    );
    if (!outcome.usedFallback) {
      await _subscriptionService.consumeAi(cost: AiCreditCost.standard);
    }
    insightStatus.value = 'Saving your insight...';
    _insertAnalysis(outcome.analysis);
    return outcome.analysis;
  }

  Future<AnalysisModel> runTodayInsight() async {
    actionInProgress.value = 'today_insight';
    try {
      return await saveDailyInsight(DateTime.now());
    } finally {
      actionInProgress.value = '';
      insightStatus.value = '';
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
      insightStatus.value = '';
    }
  }

  Future<AnalysisModel> runDailyInsightForDate(DateTime date) async {
    actionInProgress.value = 'daily_insight';
    try {
      return await saveDailyInsight(date);
    } finally {
      actionInProgress.value = '';
      insightStatus.value = '';
    }
  }

  Future<AnalysisModel> runComparison(String type) async {
    _requireAiConsent();
    actionInProgress.value = type;
    try {
      final canUse = await _subscriptionService.canUseAi(
        cost: AiCreditCost.light,
        featureName: labelForType(type),
      );
      if (!canUse) {
        throw Exception('AI insight is not available right now.');
      }
      final outcome = await _repository.createComparisonInsight(
        userId: _session.userId.value,
        profileId: _requireProfileId(),
        type: type,
      );
      if (!outcome.usedFallback) {
        await _subscriptionService.consumeAi(cost: AiCreditCost.light);
      }
      _insertAnalysis(outcome.analysis);
      return outcome.analysis;
    } finally {
      actionInProgress.value = '';
    }
  }

  /// Reviews the last [dayCount] days as a whole and builds on the previous
  /// reviews, so the guidance carries forward instead of repeating itself.
  Future<AnalysisModel> runDietReview({int dayCount = 7}) async {
    _requireAiConsent();
    actionInProgress.value = AppConstants.analysisDietReview;
    insightStatus.value = 'Checking your plan...';
    try {
      final canUse = await _subscriptionService.canUseAi(
        cost: AiCreditCost.standard,
        featureName: 'Diet review',
      );
      if (!canUse) {
        throw Exception('AI insight is not available right now.');
      }

      insightStatus.value = 'Gathering your last $dayCount days of logs...';
      // The repository does the fetch, the AI call and the save in one go,
      // so this is the last point the status can be updated before the
      // long generation starts.
      Future.delayed(const Duration(milliseconds: 700), () {
        if (actionInProgress.value == AppConstants.analysisDietReview) {
          insightStatus.value =
              'Comparing with your previous reviews and writing your diet '
              'review — this can take up to a minute...';
        }
      });
      final outcome = await _repository.createDietReview(
        userId: _session.userId.value,
        profileId: _requireProfileId(),
        dayCount: dayCount,
      );
      if (!outcome.usedFallback) {
        await _subscriptionService.consumeAi(cost: AiCreditCost.standard);
      }
      insightStatus.value = 'Saving your review...';
      _insertAnalysis(outcome.analysis);
      return outcome.analysis;
    } finally {
      actionInProgress.value = '';
      insightStatus.value = '';
    }
  }

  Future<String?> unavailableReasonForDietReview({int dayCount = 7}) async {
    final availability = await _repository.checkDietReviewData(
      userId: _session.userId.value,
      profileId: _requireProfileId(),
      dayCount: dayCount,
    );
    return availability.hasData ? null : availability.message;
  }

  Future<String?> unavailableReasonForDailyInsight({
    required DateTime date,
    required String label,
  }) async {
    final availability = await _repository.checkDailyInsightData(
      userId: _session.userId.value,
      profileId: _requireProfileId(),
      date: date,
      label: label,
    );
    return availability.hasData ? null : availability.message;
  }

  Future<String?> unavailableReasonForComparison(String type) async {
    final availability = await _repository.checkComparisonInsightData(
      userId: _session.userId.value,
      profileId: _requireProfileId(),
      type: type,
    );
    return availability.hasData ? null : availability.message;
  }

  Future<String> reviewMealPlan({
    required String purpose,
    required String notes,
    required List<MealPlanItemModel> items,
  }) async {
    _requireAiConsent();
    final canUse = await _subscriptionService.canUseAi(
      cost: AiCreditCost.light,
      featureName: 'Meal Plan AI review',
    );
    if (!canUse) {
      throw Exception('AI review is not available right now.');
    }
    final result = await _repository.reviewMealPlan(
      purpose: purpose,
      notes: notes,
      items: items,
    );
    await _subscriptionService.consumeAi(cost: AiCreditCost.light);
    return result;
  }

  Future<AnalysisModel> checkMealPlanToday({
    required MealPlanModel plan,
    required List<MealPlanItemLogModel> todayLogs,
  }) async {
    _requireAiConsent();
    final canUse = await _subscriptionService.canUseAi(
      cost: AiCreditCost.standard,
      featureName: 'Meal Plan check',
    );
    if (!canUse) {
      throw Exception('AI check is not available right now.');
    }
    final analysis = await _repository.createMealPlanAdherenceInsight(
      userId: _session.userId.value,
      profileId: _requireProfileId(),
      plan: plan,
      todayLogs: todayLogs,
    );
    await _subscriptionService.consumeAi(cost: AiCreditCost.standard);
    _insertAnalysis(analysis);
    return analysis;
  }

  /// Checks a plan the user wrote themselves — scores it, tags it, and
  /// estimates macros for every planned meal in a single call.
  Future<MealPlanCheckResult> checkMealPlan(
    MealPlanModel plan, {
    List<MealPlanItemModel>? items,
    DateTime? date,
  }) async {
    _requireAiConsent();
    insightStatus.value = 'Checking your plan...';
    final canUse = await _subscriptionService.canUseAi(
      cost: AiCreditCost.standard,
      featureName: 'Meal Plan check',
    );
    if (!canUse) {
      throw Exception('AI check is not available right now.');
    }
    try {
      insightStatus.value =
          'Estimating each meal and scoring your plan — this can take up to '
          'a minute...';
      final result = await _repository.createMealPlanCheck(
        userId: _session.userId.value,
        profileId: _requireProfileId(),
        plan: plan,
        items: items,
        date: date,
      );
      await _subscriptionService.consumeAi(cost: AiCreditCost.standard);
      _insertAnalysis(result.analysis);
      return result;
    } finally {
      insightStatus.value = '';
    }
  }

  /// One call that reviews every day of the week plus the week overall.
  Future<MealPlanWeekCheckResult> checkMealPlanWeek(
    MealPlanModel plan,
    List<DateTime> weekDays,
  ) async {
    _requireAiConsent();
    insightStatus.value = 'Checking your plan...';
    // A week check does the work of one day check per planned day — it
    // reviews and scores each of them — so it is charged that way rather
    // than as a single check. Days with nothing planned are not charged.
    final plannedDays = weekDays
        .where((day) => plan.items.any((item) => item.appliesOn(day)))
        .length;
    final cost = AiCreditCost.standard * (plannedDays < 1 ? 1 : plannedDays);
    final canUse = await _subscriptionService.canUseAi(
      cost: cost,
      featureName: 'Meal Plan week check',
    );
    if (!canUse) {
      throw Exception('AI check is not available right now.');
    }
    try {
      insightStatus.value =
          'Estimating every meal and scoring all ${weekDays.length} days — '
          'this takes a couple of minutes...';
      final result = await _repository.createMealPlanWeekCheck(
        userId: _session.userId.value,
        profileId: _requireProfileId(),
        plan: plan,
        weekDays: weekDays,
      );
      await _subscriptionService.consumeAi(cost: cost);
      _insertAnalysis(result.analysis);
      return result;
    } finally {
      insightStatus.value = '';
    }
  }

  Future<List<AnalysisModel>> getMealPlanChecks(MealPlanModel plan) {
    final profileId = _session.activeProfileId.value;
    if (profileId == null || profileId.isEmpty) {
      return Future.value(const <AnalysisModel>[]);
    }
    return _repository.fetchMealPlanChecks(
      userId: _session.userId.value,
      profileId: profileId,
      planTitle: plan.title,
    );
  }

  Future<String> reviewRoutinePlan({
    required String mode,
    required String context,
    required List<RoutinePlanItemModel> items,
  }) async {
    _requireAiConsent();
    final canUse = await _subscriptionService.canUseAi(
      cost: AiCreditCost.light,
      featureName: 'Routine Plan AI review',
    );
    if (!canUse) {
      throw Exception('AI review is not available right now.');
    }
    final result = await _repository.reviewRoutinePlan(
      mode: mode,
      context: context,
      items: items,
    );
    await _subscriptionService.consumeAi(cost: AiCreditCost.light);
    return result;
  }

  Future<String> supportEmotion({
    required String emotion,
    required int intensity,
    required String reason,
  }) async {
    _requireAiConsent();
    final canUse = await _subscriptionService.canUseAi(
      cost: AiCreditCost.standard,
      featureName: 'Emotions Hub AI support',
    );
    if (!canUse) {
      throw Exception('AI support is not available right now.');
    }
    final result = await _repository.supportEmotion(
      emotion: emotion,
      intensity: intensity,
      reason: reason,
    );
    await _subscriptionService.consumeAi(cost: AiCreditCost.standard);
    return result;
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

  Future<bool> canUseAi(String featureName, {int cost = AiCreditCost.light}) {
    if (!_session.hasGrantedAiConsent.value) {
      Get.snackbar(
        'AI',
        'Please allow AI data sharing first to use $featureName.',
      );
      return Future<bool>.value(false);
    }
    return _subscriptionService.canUseAi(cost: cost, featureName: featureName);
  }

  void _insertAnalysis(AnalysisModel analysis) {
    analyses.removeWhere((item) => item.id == analysis.id);
    analyses.insert(0, analysis);
  }

  String _requireProfileId() {
    final profileId = _session.activeProfileId.value;
    if (profileId == null || profileId.isEmpty) {
      throw Exception('Choose a profile before using AI.');
    }
    return profileId;
  }

  void _requireAiConsent() {
    if (!_session.hasGrantedAiConsent.value) {
      throw Exception('Please allow AI data sharing before using AI.');
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
