import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:get/get.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/hydration_environment_service.dart';
import '../../core/services/session_service.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/meal_timing_analyzer.dart';
import '../models/analysis_model.dart';
import '../models/food_entry_model.dart';
import '../models/meal_plan_model.dart';
import '../models/nutrition_targets_model.dart';
import '../models/nutrition_totals_model.dart';
import '../models/routine_plan_model.dart';
import '../providers/ai_provider.dart';
import '../providers/food_provider.dart';
import 'user_repository.dart';

class AIRepository {
  AIRepository(
    this._aiProvider,
    this._foodProvider, {
    UserRepository? userRepository,
    SessionService? sessionService,
    HydrationEnvironmentService? hydrationEnvironmentService,
    SupabaseClient? client,
  })  : _userRepository = userRepository ?? Get.find<UserRepository>(),
        _sessionService = sessionService ?? Get.find<SessionService>(),
        _hydrationEnvironmentService = hydrationEnvironmentService ??
            Get.find<HydrationEnvironmentService>(),
        _client = client ?? Supabase.instance.client;

  final AIProvider _aiProvider;
  final FoodProvider _foodProvider;
  final UserRepository _userRepository;
  final SessionService _sessionService;
  final HydrationEnvironmentService _hydrationEnvironmentService;
  final SupabaseClient _client;

  Future<FoodScanResult> scanFoodFromImage({
    required String imageUrl,
    String? foodHint,
  }) async {
    try {
      final response = await _client.functions
          .invoke(
            AppConfig.atomAiFunctionName,
            body: {
              'type': 'food_scan',
              'image_url': imageUrl,
              if (foodHint != null && foodHint.trim().isNotEmpty)
                'food_hint': foodHint.trim(),
            },
          )
          // A vision call is slower than a text one, but it must still end:
          // the Quick Check sheet blocks itself while this runs, so without a
          // timeout a hung request would leave the user unable to close it.
          .timeout(
            const Duration(seconds: 45),
            onTimeout: () => throw Exception(
              'The scan is taking too long. Please try again.',
            ),
          );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final error = data['error'];
        if (error is String && error.trim().isNotEmpty) {
          throw Exception(error);
        }

        return FoodScanResult(
          foodDetected: data['food_detected'] == true,
          detectedFood: '${data['detected_food'] ?? ''}'.trim(),
          estimatedAmount: '${data['estimated_amount'] ?? ''}'.trim(),
          message: '${data['message'] ?? ''}'.trim(),
          caloriesKcal: _intOrNull(data['calories_kcal']),
          proteinGrams: _intOrNull(data['protein_g']),
          carbsGrams: _intOrNull(data['carbs_g']),
          fatGrams: _intOrNull(data['fat_g']),
        );
      }

      throw Exception('AI returned an invalid food scan response.');
    } catch (error) {
      throw Exception('$error');
    }
  }

  Future<List<AnalysisModel>> fetchHistory({
    required String userId,
    required String profileId,
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      final response = await _client
          .from(AppConfig.aiInsightsTable)
          .select()
          .eq('user_id', userId)
          .eq('profile_id', profileId)
          .range(offset, offset + limit - 1)
          .order('created_at', ascending: false);

      return (response as List<dynamic>)
          .map((item) => AnalysisModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    }
  }

  Future<List<AnalysisModel>> fetchMealPlanChecks({
    required String userId,
    required String profileId,
    required String planTitle,
  }) async {
    try {
      final response = await _client
          .from(AppConfig.aiInsightsTable)
          .select()
          .eq('user_id', userId)
          .eq('profile_id', profileId)
          .eq('type', AppConstants.analysisMealPlanCheck)
          .eq('title', '$planTitle check')
          .order('created_at', ascending: false);

      return (response as List<dynamic>)
          .map((item) => AnalysisModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    }
  }

  Future<InsightDataAvailability> checkDailyInsightData({
    required String userId,
    required String profileId,
    required DateTime date,
    required String label,
  }) async {
    final allEntries = await _foodProvider.fetchFoodLogs(
      userId: userId,
      profileId: profileId,
    );
    final scoped = _entriesForDay(allEntries, date);
    if (scoped.isNotEmpty) {
      return const InsightDataAvailability.available();
    }
    return InsightDataAvailability.unavailable(
      'No food or drink logs are available for $label yet. Add a meal or drink first, then come back for insights.',
    );
  }

  /// The saved daily-insight health label for each day in the range, keyed
  /// by that day. Only days the user actually generated a Day Insight for
  /// appear — used to chart how often meals came out healthy vs heavier.
  Future<Map<DateTime, String>> fetchDailyHealthLabels({
    required String userId,
    required String profileId,
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      final response = await _client
          .from(AppConfig.aiInsightsTable)
          .select()
          .eq('user_id', userId)
          .eq('profile_id', profileId)
          .eq('type', AppConstants.analysisDaily)
          .order('created_at', ascending: true);

      final startDay = DateTime(start.year, start.month, start.day);
      final endDay = DateTime(end.year, end.month, end.day);
      final labels = <DateTime, String>{};

      for (final item in response as List<dynamic>) {
        final analysis = AnalysisModel.fromJson(item as Map<String, dynamic>);
        final related = analysis.relatedDate ?? analysis.createdAt;
        final day = DateTime(related.year, related.month, related.day);
        if (day.isBefore(startDay) || day.isAfter(endDay)) {
          continue;
        }
        final label = analysis.details?.healthLabel.trim() ?? '';
        if (label.isEmpty) {
          continue;
        }
        // Newer insights for the same day overwrite older ones, so the
        // chart reflects the latest judgment for that day.
        labels[day] = label;
      }
      return labels;
    } catch (_) {
      return const <DateTime, String>{};
    }
  }

  Future<InsightDataAvailability> checkDietReviewData({
    required String userId,
    required String profileId,
    int dayCount = 7,
  }) async {
    final allEntries = await _foodProvider.fetchFoodLogs(
      userId: userId,
      profileId: profileId,
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final scoped = _entriesForRange(
      allEntries,
      start: today.subtract(Duration(days: dayCount - 1)),
      end: today.add(const Duration(days: 1)),
    );
    if (scoped.isNotEmpty) {
      return const InsightDataAvailability.available();
    }
    return InsightDataAvailability.unavailable(
      'No food or drink logs in the last $dayCount days yet. Log a few meals first, then come back for a diet review.',
    );
  }

  Future<InsightDataAvailability> checkComparisonInsightData({
    required String userId,
    required String profileId,
    required String type,
  }) async {
    final allEntries = await _foodProvider.fetchFoodLogs(
      userId: userId,
      profileId: profileId,
    );

    final ranges = _comparisonRanges(type);
    final currentEntries = _entriesForRange(
      allEntries,
      start: ranges.currentStart,
      end: ranges.currentEnd,
    );
    final previousEntries = _entriesForRange(
      allEntries,
      start: ranges.previousStart,
      end: ranges.previousEnd,
    );

    if (currentEntries.isNotEmpty && previousEntries.isNotEmpty) {
      return const InsightDataAvailability.available();
    }

    if (currentEntries.isEmpty && previousEntries.isEmpty) {
      return InsightDataAvailability.unavailable(
        'No food or drink logs are available for ${ranges.currentLabel} or ${ranges.previousLabel}. Add logs first, then compare again.',
      );
    }
    if (currentEntries.isEmpty) {
      return InsightDataAvailability.unavailable(
        'No food or drink logs are available for ${ranges.currentLabel}. Add logs for this period before comparing.',
      );
    }
    return InsightDataAvailability.unavailable(
      'No food or drink logs are available for ${ranges.previousLabel}. Add logs for the previous period before comparing.',
    );
  }

  Future<String> reviewMealPlan({
    required String purpose,
    required String notes,
    required List<MealPlanItemModel> items,
  }) async {
    try {
      final response = await _client.functions.invoke(
        AppConfig.atomAiFunctionName,
        body: {
          'type': 'meal_plan_review',
          'purpose': purpose,
          'notes': notes,
          'items': items
              .map(
                (item) => {
                  'meal_type': item.mealType,
                  'time':
                      '${item.hour.toString().padLeft(2, '0')}:${item.minute.toString().padLeft(2, '0')}',
                  'description': item.description,
                },
              )
              .toList(),
        },
      ).timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw Exception(
          'AI is taking too long to review this meal plan. Please try again.',
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final error = data['error'];
        if (error is String && error.trim().isNotEmpty) {
          throw Exception(error);
        }
        final result = data['result'];
        if (result is String && result.trim().isNotEmpty) {
          return result.trim();
        }
      }
      throw Exception('AI returned an invalid meal plan review.');
    } catch (error) {
      throw Exception('$error');
    }
  }

  /// Checks a plan the user wrote themselves: scores it against a fixed
  /// rubric, tags it, and estimates macros for every planned meal so any
  /// planned date can show its totals later without another AI call.
  Future<MealPlanCheckResult> createMealPlanCheck({
    required String userId,
    required String profileId,
    required MealPlanModel plan,
    List<MealPlanItemModel>? items,
    DateTime? date,
  }) async {
    final targets = await _activeNutritionTargets();
    final scopedItems = items ?? plan.items;
    final checkedDate = date ?? DateTime.now();

    final response = await _client.functions
        .invoke(
          AppConfig.atomAiFunctionName,
          body: {
            'type': 'meal_plan_check',
            'title': plan.title,
            'day_label': AppDateUtils.dayDateLabel(checkedDate),
            'purpose': plan.purpose,
            'notes': plan.notes,
            'items': scopedItems
                .map(
                  (item) => {
                    'id': item.id,
                    'meal_type': item.mealType,
                    'time':
                        '${item.hour.toString().padLeft(2, '0')}:${item.minute.toString().padLeft(2, '0')}',
                    'description': item.description,
                    'days_label': item.daysLabel,
                  },
                )
                .toList(),
            if (targets != null) 'nutrition_targets': targets.toJson(),
          },
        )
        .timeout(
          // The check estimates macros for every meal and writes a full
          // review, so it runs as long as the other deep insights do.
          const Duration(seconds: 150),
          onTimeout: () => throw Exception(
            'AI is taking too long to check this meal plan. Please try again.',
          ),
        );

    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw Exception('AI returned an invalid meal plan check.');
    }
    final error = data['error'];
    if (error is String && error.trim().isNotEmpty) {
      throw Exception(error);
    }

    final review = '${data['review'] ?? ''}'.trim();
    if (review.isEmpty) {
      throw Exception('AI returned an empty meal plan check.');
    }

    final estimates = <String, MealPlanItemEstimate>{};
    final rawItems = data['items'];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is! Map) continue;
        final item = raw.cast<String, dynamic>();
        final id = '${item['id'] ?? ''}'.trim();
        if (id.isEmpty) continue;
        estimates[id] = MealPlanItemEstimate(
          caloriesKcal: _intOrZero(item['calories_kcal']),
          proteinGrams: _intOrZero(item['protein_g']),
          carbsGrams: _intOrZero(item['carbs_g']),
          fatGrams: _intOrZero(item['fat_g']),
        );
      }
    }

    final score = _doubleOrNull(data['score']);
    final potential = _doubleOrNull(data['potential_score']);
    final tag = '${data['tag'] ?? ''}'.trim();

    final analysis = await _saveAnalysis(
      AnalysisModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: AppConstants.analysisMealPlanCheck,
        sourceType: AppConstants.analysisMealPlanCheck,
        title: '${plan.title} check',
        contextSummary: score == null
            ? '${scopedItems.length} planned meals'
            : 'Score ${score.toStringAsFixed(1)}/5 · '
                '${scopedItems.length} planned meals',
        result: review,
        createdAt: DateTime.now(),
        relatedDate: checkedDate,
        details: AIInsightDetails(
          healthLabel: tag,
          healthyOrNotReason: review,
          suggestion: '',
          estimatedCalories: '',
          estimatedProtein: '',
          estimatedCarbs: '',
          estimatedFat: '',
          atomAiSays: review,
        ),
      ),
    );

    return MealPlanCheckResult(
      analysis: analysis,
      score: score,
      potentialScore: potential,
      tag: tag,
      review: review,
      itemEstimates: estimates,
    );
  }

  static int _intOrZero(dynamic value) {
    if (value is num) return value.round();
    return int.tryParse('$value') ?? 0;
  }

  static double? _doubleOrNull(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value');
  }

  /// Checks a whole week in one call: estimates macros for every meal in the
  /// plan, scores and reviews each day the same way a single-day check would,
  /// and adds a week-level review with the week's totals against the weekly
  /// target. One call instead of seven.
  Future<MealPlanWeekCheckResult> createMealPlanWeekCheck({
    required String userId,
    required String profileId,
    required MealPlanModel plan,
    required List<DateTime> weekDays,
  }) async {
    final targets = await _activeNutritionTargets();

    final response = await _client.functions
        .invoke(
          AppConfig.atomAiFunctionName,
          body: {
            'type': 'meal_plan_week_check',
            'title': plan.title,
            'purpose': plan.purpose,
            'notes': plan.notes,
            'week_label': weekDays.isEmpty
                ? ''
                : '${AppDateUtils.shortDate(weekDays.first)} - '
                    '${AppDateUtils.shortDate(weekDays.last)}',
            'days': weekDays
                .map(
                  (day) => {
                    'date_key': mealPlanDayKey(day),
                    'day_label': AppDateUtils.dayDateLabel(day),
                    'items': plan.items
                        .where((item) => item.appliesOn(day))
                        .map(
                          (item) => {
                            'id': item.id,
                            'meal_type': item.mealType,
                            'time':
                                '${item.hour.toString().padLeft(2, '0')}:${item.minute.toString().padLeft(2, '0')}',
                            'description': item.description,
                          },
                        )
                        .toList(),
                  },
                )
                .toList(),
            if (targets != null) 'nutrition_targets': targets.toJson(),
          },
        )
        .timeout(
          // Seven day reviews plus a week review in one response — the
          // longest call the app makes.
          const Duration(seconds: 300),
          onTimeout: () => throw Exception(
            'AI is taking too long to check this week. Please try again.',
          ),
        );

    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw Exception('AI returned an invalid week check.');
    }
    final error = data['error'];
    if (error is String && error.trim().isNotEmpty) {
      throw Exception(error);
    }

    final review = '${data['review'] ?? ''}'.trim();
    if (review.isEmpty) {
      throw Exception('AI returned an empty week check.');
    }

    final estimates = <String, MealPlanItemEstimate>{};
    final rawItems = data['items'];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is! Map) continue;
        final item = raw.cast<String, dynamic>();
        final id = '${item['id'] ?? ''}'.trim();
        if (id.isEmpty) continue;
        estimates[id] = MealPlanItemEstimate(
          caloriesKcal: _intOrZero(item['calories_kcal']),
          proteinGrams: _intOrZero(item['protein_g']),
          carbsGrams: _intOrZero(item['carbs_g']),
          fatGrams: _intOrZero(item['fat_g']),
        );
      }
    }

    final dayChecks = <String, MealPlanDayCheck>{};
    final rawDays = data['days'];
    if (rawDays is List) {
      for (final raw in rawDays) {
        if (raw is! Map) continue;
        final day = raw.cast<String, dynamic>();
        final key = '${day['date_key'] ?? ''}'.trim();
        if (key.isEmpty) continue;
        dayChecks[key] = MealPlanDayCheck(
          score: _doubleOrNull(day['score']),
          potentialScore: _doubleOrNull(day['potential_score']),
          tag: '${day['tag'] ?? ''}'.trim(),
          review: '${day['review'] ?? ''}'.trim(),
          checkedAt: DateTime.now(),
        );
      }
    }

    final score = _doubleOrNull(data['score']);
    final analysis = await _saveAnalysis(
      AnalysisModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: AppConstants.analysisMealPlanCheck,
        sourceType: AppConstants.analysisMealPlanCheck,
        title: '${plan.title} check',
        contextSummary: score == null
            ? 'Week check · ${weekDays.length} days'
            : 'Week score ${score.toStringAsFixed(1)}/5 · '
                '${weekDays.length} days',
        result: review,
        createdAt: DateTime.now(),
        relatedDate: weekDays.isEmpty ? DateTime.now() : weekDays.first,
        details: AIInsightDetails(
          healthLabel: '${data['tag'] ?? ''}'.trim(),
          healthyOrNotReason: review,
          suggestion: '',
          estimatedCalories: '',
          estimatedProtein: '',
          estimatedCarbs: '',
          estimatedFat: '',
          atomAiSays: review,
        ),
      ),
    );

    return MealPlanWeekCheckResult(
      analysis: analysis,
      weekCheck: MealPlanDayCheck(
        score: score,
        potentialScore: _doubleOrNull(data['potential_score']),
        tag: '${data['tag'] ?? ''}'.trim(),
        review: review,
        checkedAt: DateTime.now(),
      ),
      dayChecks: dayChecks,
      itemEstimates: estimates,
    );
  }

  Future<AnalysisModel> createMealPlanAdherenceInsight({
    required String userId,
    required String profileId,
    required MealPlanModel plan,
    required List<MealPlanItemLogModel> todayLogs,
  }) async {
    final now = DateTime.now();
    final statusByItemId = {
      for (final log in todayLogs.where((log) => _isSameDay(log.logDate, now)))
        log.itemId: log.status,
    };
    final currentTimeLabel =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    String result;
    try {
      final response = await _client.functions.invoke(
        AppConfig.atomAiFunctionName,
        body: {
          'type': 'meal_plan_review',
          'purpose': plan.purpose,
          'notes': plan.notes,
          'current_time': currentTimeLabel,
          'items': plan.items
              .map(
                (item) => {
                  'meal_type': item.mealType,
                  'time':
                      '${item.hour.toString().padLeft(2, '0')}:${item.minute.toString().padLeft(2, '0')}',
                  'description': item.description,
                  'status': statusByItemId[item.id] ?? 'pending',
                },
              )
              .toList(),
        },
      ).timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw Exception(
          'AI is taking too long to check this meal plan. Please try again.',
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final error = data['error'];
        if (error is String && error.trim().isNotEmpty) {
          throw Exception(error);
        }
        final rawResult = data['result'];
        if (rawResult is String && rawResult.trim().isNotEmpty) {
          result = rawResult.trim();
        } else {
          throw Exception('AI returned an invalid meal plan check.');
        }
      } else {
        throw Exception('AI returned an invalid meal plan check.');
      }
    } catch (error) {
      throw Exception('$error');
    }

    final followedCount =
        statusByItemId.values.where((status) => status == 'followed').length;

    return _saveAnalysis(
      AnalysisModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: AppConstants.analysisMealPlanCheck,
        sourceType: 'meal_plan',
        title: '${plan.title} check',
        contextSummary:
            '$followedCount/${plan.items.length} meals followed today',
        result: result,
        createdAt: now,
        relatedDate: now,
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<String> reviewRoutinePlan({
    required String mode,
    required String context,
    required List<RoutinePlanItemModel> items,
  }) async {
    try {
      final response = await _client.functions.invoke(
        AppConfig.atomAiFunctionName,
        body: {
          'type': 'routine_plan_review',
          'mode': mode,
          'context': context,
          'items': items
              .map(
                (item) => {
                  'activity_type': item.activityType,
                  'title': item.title,
                  'time':
                      '${item.hour.toString().padLeft(2, '0')}:${item.minute.toString().padLeft(2, '0')}',
                  'notes': item.notes,
                },
              )
              .toList(),
        },
      ).timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw Exception(
          'AI is taking too long to review this routine. Please try again.',
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final error = data['error'];
        if (error is String && error.trim().isNotEmpty) {
          throw Exception(error);
        }
        final result = data['result'];
        if (result is String && result.trim().isNotEmpty) {
          return result.trim();
        }
      }
      throw Exception('AI returned an invalid routine review.');
    } catch (error) {
      throw Exception('$error');
    }
  }

  Future<String> supportEmotion({
    required String emotion,
    required int intensity,
    required String reason,
  }) async {
    try {
      final response = await _client.functions.invoke(
        AppConfig.atomAiFunctionName,
        body: {
          'type': 'emotion_support',
          'emotion': emotion,
          'intensity': intensity,
          'reason': reason,
        },
      ).timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw Exception(
          'AI is taking too long to respond. Please try again.',
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final error = data['error'];
        if (error is String && error.trim().isNotEmpty) {
          throw Exception(error);
        }
        final result = data['result'];
        if (result is String && result.trim().isNotEmpty) {
          return result.trim();
        }
      }
      throw Exception('AI returned an invalid emotion response.');
    } catch (error) {
      throw Exception('$error');
    }
  }

  Future<AiInsightOutcome> createFoodEntryInsight({
    required String userId,
    required String profileId,
    required FoodEntryModel entry,
  }) async {
    final context = _entryContext(entry);
    final generated = await _generateFoodEntryInsight(entry);

    final analysis = await _saveAnalysis(
      AnalysisModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: AppConstants.analysisEntry,
        sourceType: 'food_entry',
        title: entry.isDrink ? 'Drink insight' : 'Meal insight',
        contextSummary: context,
        result: generated.result,
        createdAt: DateTime.now(),
        relatedDate: entry.createdAt,
        details: generated.details,
      ),
    );
    return AiInsightOutcome(
      analysis: analysis,
      usedFallback: generated.usedFallback,
    );
  }

  Future<AiInsightOutcome> createDailyInsight({
    required String userId,
    required String profileId,
    required DateTime date,
    required String title,
  }) async {
    final allEntries = await _foodProvider.fetchFoodLogs(
      userId: userId,
      profileId: profileId,
    );
    final scoped = _entriesForDay(allEntries, date);
    final generated = await _generateDailyInsight(date: date, entries: scoped);

    final analysis = await _saveAnalysis(
      AnalysisModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: AppConstants.analysisDaily,
        sourceType: 'daily_summary',
        title: title,
        contextSummary: _dailyContext(scoped),
        result: generated.result,
        createdAt: DateTime.now(),
        relatedDate: date,
        details: generated.details,
      ),
    );
    return AiInsightOutcome(
      analysis: analysis,
      usedFallback: generated.usedFallback,
    );
  }

  Future<AiInsightOutcome> createComparisonInsight({
    required String userId,
    required String profileId,
    required String type,
  }) async {
    final allEntries = await _foodProvider.fetchFoodLogs(
      userId: userId,
      profileId: profileId,
    );

    final ranges = _comparisonRanges(type);

    final currentEntries = _entriesForRange(
      allEntries,
      start: ranges.currentStart,
      end: ranges.currentEnd,
    );
    final previousEntries = _entriesForRange(
      allEntries,
      start: ranges.previousStart,
      end: ranges.previousEnd,
    );

    final generated = await _generateComparisonInsight(
      currentLabel: ranges.currentLabel,
      previousLabel: ranges.previousLabel,
      currentEntries: currentEntries,
      previousEntries: previousEntries,
    );

    final analysis = await _saveAnalysis(
      AnalysisModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: type,
        sourceType: 'comparison',
        title: ranges.title,
        contextSummary:
            '${currentEntries.length} logs in ${ranges.currentLabel}, ${previousEntries.length} logs in ${ranges.previousLabel}',
        result: generated.result,
        createdAt: DateTime.now(),
        relatedDate: ranges.currentStart,
        details: generated.details,
      ),
    );
    return AiInsightOutcome(
      analysis: analysis,
      usedFallback: generated.usedFallback,
    );
  }

  /// Reviews the eating pattern across the last [dayCount] days and feeds
  /// the previous reviews back in, so each run continues the same coaching
  /// thread rather than starting over.
  Future<AiInsightOutcome> createDietReview({
    required String userId,
    required String profileId,
    int dayCount = 7,
  }) async {
    final allEntries = await _foodProvider.fetchFoodLogs(
      userId: userId,
      profileId: profileId,
    );

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: dayCount - 1));
    final scoped = _entriesForRange(
      allEntries,
      start: start,
      end: today.add(const Duration(days: 1)),
    );

    final previousReviews = await _fetchPreviousDietReviews(
      userId: userId,
      profileId: profileId,
    );

    final label = _formatRangeLabel(start, today.add(const Duration(days: 1)));

    final generated = await _generateDietReview(
      periodLabel: label,
      dayCount: dayCount,
      entries: scoped,
      previousReviews: previousReviews,
    );

    final analysis = await _saveAnalysis(
      AnalysisModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: AppConstants.analysisDietReview,
        sourceType: AppConstants.analysisDietReview,
        title: 'Diet review',
        contextSummary: _dietReviewContext(scoped, dayCount),
        result: generated.result,
        createdAt: DateTime.now(),
        relatedDate: today,
        details: generated.details,
      ),
    );
    return AiInsightOutcome(
      analysis: analysis,
      usedFallback: generated.usedFallback,
    );
  }

  Future<List<Map<String, dynamic>>> _fetchPreviousDietReviews({
    required String userId,
    required String profileId,
    int limit = 3,
  }) async {
    try {
      final response = await _client
          .from(AppConfig.aiInsightsTable)
          .select()
          .eq('user_id', userId)
          .eq('profile_id', profileId)
          .eq('type', AppConstants.analysisDietReview)
          .order('created_at', ascending: false)
          .limit(limit);

      return (response as List<dynamic>)
          .map((item) => AnalysisModel.fromJson(item as Map<String, dynamic>))
          .map(
            (analysis) => {
              'date': AppDateUtils.shortDate(analysis.createdAt),
              'summary': analysis.details?.healthyOrNotReason ?? analysis.result,
            },
          )
          .where((item) => '${item['summary']}'.trim().isNotEmpty)
          .toList();
    } catch (_) {
      // A missing history should never block a fresh review.
      return const <Map<String, dynamic>>[];
    }
  }

  Future<_GeneratedInsight> _generateDietReview({
    required String periodLabel,
    required int dayCount,
    required List<FoodEntryModel> entries,
    required List<Map<String, dynamic>> previousReviews,
  }) async {
    final baseContext = await _nutritionContextForEntries(entries);
    // The actuals here are window totals while the targets stay daily, so
    // the day count travels with them — the UI needs it to scale the
    // target side up to the same window instead of comparing 7 days of
    // intake against a single day's target.
    final actuals = <String, dynamic>{
      ...?(baseContext['nutrition_actuals'] as Map<String, dynamic>?),
      'day_count': dayCount,
    };
    final nutritionContext = <String, dynamic>{
      ...baseContext,
      'nutrition_actuals': actuals,
    };
    final generated = await _invokeAtomAiFunction(
      {
        'type': 'diet_review',
        'period_label': periodLabel,
        'day_count': dayCount,
        'entries': entries.map(_entryPayload).toList(),
        'previous_reviews': previousReviews,
        ...nutritionContext,
      },
      // A full week review is the longest write-up the app asks for.
      timeout: const Duration(seconds: 150),
    );
    return _withNutritionDetails(generated, nutritionContext);
  }

  String _dietReviewContext(List<FoodEntryModel> entries, int dayCount) {
    if (entries.isEmpty) {
      return 'No food or drink logs in the last $dayCount days';
    }
    final totals = NutritionTotalsEstimator.fromEntries(entries);
    final days = entries
        .map((entry) => DateTime(
              entry.createdAt.year,
              entry.createdAt.month,
              entry.createdAt.day,
            ))
        .toSet()
        .length;
    return 'Last $dayCount days · ${totals.mealCount} meals · '
        '${totals.drinkCount} drinks · logged on $days '
        '${days == 1 ? 'day' : 'days'}';
  }

  Future<AnalysisModel> _saveAnalysis(AnalysisModel analysis) async {
    try {
      final response = await _client
          .from(AppConfig.aiInsightsTable)
          .insert(analysis.toSupabaseJson())
          .select()
          .single();
      return AnalysisModel.fromJson(response);
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    }
  }

  Future<_GeneratedInsight> _generateFoodEntryInsight(
      FoodEntryModel entry) async {
    try {
      final nutritionContext = await _nutritionContextForEntries([entry]);
      final generated = await _invokeAtomAiFunction({
        'type': 'food_entry',
        'entry': _entryPayload(entry),
        ...nutritionContext,
      });
      return _withNutritionDetails(generated, nutritionContext);
    } catch (_) {
      return _fallbackFoodEntryInsight(entry);
    }
  }

  Future<_GeneratedInsight> _generateDailyInsight({
    required DateTime date,
    required List<FoodEntryModel> entries,
  }) async {
    try {
      final nutritionContext = await _nutritionContextForEntries(entries);
      final generated = await _invokeAtomAiFunction(
        {
          'type': 'daily_summary',
          'date': date.toIso8601String(),
          'entries': entries
              .map(
                _entryPayload,
              )
              .toList(),
          ...nutritionContext,
        },
        // The daily insight is one long, detailed nutritionist write-up, so
        // it legitimately takes far longer to generate than the other call
        // types (measured around 45s). The old shared 25s cap silently
        // timed it out and swapped in the crude keyword fallback instead.
        timeout: const Duration(seconds: 120),
      );
      return _withNutritionDetails(generated, nutritionContext);
    } catch (_) {
      return _fallbackDailyInsight(date: date, entries: entries);
    }
  }

  Future<_GeneratedInsight> _generateComparisonInsight({
    required String currentLabel,
    required String previousLabel,
    required List<FoodEntryModel> currentEntries,
    required List<FoodEntryModel> previousEntries,
  }) async {
    try {
      final currentNutritionContext =
          await _nutritionContextForEntries(currentEntries);
      final previousNutritionContext =
          await _nutritionContextForEntries(previousEntries);
      final generated = await _invokeAtomAiFunction({
        'type': 'comparison',
        'current_label': currentLabel,
        'previous_label': previousLabel,
        'current_entries': currentEntries
            .map(
              _entryPayload,
            )
            .toList(),
        'previous_entries': previousEntries
            .map(
              _entryPayload,
            )
            .toList(),
        'current_nutrition_targets':
            currentNutritionContext['nutrition_targets'],
        'current_nutrition_actuals':
            currentNutritionContext['nutrition_actuals'],
        'previous_nutrition_targets':
            previousNutritionContext['nutrition_targets'],
        'previous_nutrition_actuals':
            previousNutritionContext['nutrition_actuals'],
      });
      return _withNutritionDetails(generated, currentNutritionContext);
    } catch (_) {
      final result = await _aiProvider.comparePeriods(
        currentLabel: currentLabel,
        previousLabel: previousLabel,
        currentEntries: currentEntries,
        previousEntries: previousEntries,
      );
      return _GeneratedInsight(
        result: result,
        usedFallback: true,
      );
    }
  }

  _GeneratedInsight _withNutritionDetails(
    _GeneratedInsight generated,
    Map<String, dynamic> nutritionContext,
  ) {
    final details = generated.details;
    if (details == null) {
      return generated;
    }
    return _GeneratedInsight(
      result: generated.result,
      usedFallback: generated.usedFallback,
      details: details.copyWith(
        nutritionTargets:
            nutritionContext['nutrition_targets'] as Map<String, dynamic>?,
        nutritionActuals:
            nutritionContext['nutrition_actuals'] as Map<String, dynamic>?,
      ),
    );
  }

  Future<_GeneratedInsight> _invokeAtomAiFunction(
    Map<String, dynamic> payload, {
    Duration timeout = const Duration(seconds: 25),
  }) async {
    final response = await _client.functions
        .invoke(
          AppConfig.atomAiFunctionName,
          body: payload,
        )
        .timeout(
          timeout,
          onTimeout: () => throw Exception(
            'AI is taking too long to respond. Please try again.',
          ),
        );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      final result = data['result'];
      final details = data['details'];
      if (result is String && result.trim().isNotEmpty) {
        return _GeneratedInsight(
          result: result.trim(),
          details: details is Map<String, dynamic>
              ? AIInsightDetails.fromJson(details)
              : details is Map
                  ? AIInsightDetails.fromJson(details.cast<String, dynamic>())
                  : null,
        );
      }

      final error = data['error'];
      if (error is String && error.trim().isNotEmpty) {
        throw Exception(error);
      }
    }

    throw Exception('AI function returned an invalid response.');
  }

  Future<_GeneratedInsight> _fallbackFoodEntryInsight(
      FoodEntryModel entry) async {
    final estimate = _FallbackInsightEstimate.fromEntry(entry);
    final result = await _aiProvider.analyzeFoodEntry(entry: entry);
    return _GeneratedInsight(
      result: result,
      usedFallback: true,
      details: AIInsightDetails(
        healthLabel: estimate.healthLabel,
        healthyOrNotReason: estimate.healthSummary,
        suggestion: estimate.suggestion,
        estimatedCalories: '${estimate.calorieEstimate} kcal',
        estimatedProtein: estimate.estimatedProtein,
        estimatedCarbs: estimate.estimatedCarbs,
        estimatedFat: estimate.estimatedFat,
        atomAiSays: result,
      ),
    );
  }

  Future<_GeneratedInsight> _fallbackDailyInsight({
    required DateTime date,
    required List<FoodEntryModel> entries,
  }) async {
    final result = await _aiProvider.analyzeDay(date: date, entries: entries);
    final totals = NutritionTotalsEstimator.fromEntries(entries);
    final targets = await _activeNutritionTargets();
    final review = _buildDailyMacroReview(
      entries: entries,
      totals: totals,
      targets: targets,
    );

    return _GeneratedInsight(
      result: result,
      usedFallback: true,
      details: AIInsightDetails(
        healthLabel: review.healthLabel,
        healthyOrNotReason: review.summary,
        suggestion: review.summary,
        estimatedCalories: '${totals.caloriesKcal} kcal',
        estimatedProtein: '${totals.proteinGrams} g',
        estimatedCarbs: '${totals.carbsGrams} g',
        estimatedFat: '${totals.fatGrams} g',
        atomAiSays: result,
      ),
    );
  }

  /// Builds the day review used when the AI write-up could not be generated.
  /// It works off the macros already saved on each log plus the profile's
  /// targets, rather than guessing from food names — so it states real
  /// required-vs-actual numbers and concrete guidance instead of hedging
  /// about estimates or asking for portion sizes that are already known.
  _DailyMacroReview _buildDailyMacroReview({
    required List<FoodEntryModel> entries,
    required NutritionTotalsModel totals,
    required NutritionTargetsModel? targets,
  }) {
    final parts = <String>[];
    parts.add(
      "Here's your day from the logs you saved: "
      '${totals.mealCount} ${totals.mealCount == 1 ? 'meal' : 'meals'} and '
      '${totals.drinkCount} ${totals.drinkCount == 1 ? 'drink' : 'drinks'}, '
      'totalling ${totals.caloriesKcal} kcal, ${totals.proteinGrams} g protein, '
      '${totals.carbsGrams} g carbs and ${totals.fatGrams} g fat.',
    );

    var healthLabel = 'Balanced';
    if (targets != null) {
      final over = <String>[];
      final under = <String>[];

      void compare(String name, int actual, int target, String unit) {
        if (target <= 0) return;
        final diff = ((actual - target) / target) * 100;
        if (diff >= 20) {
          over.add('$name at $actual $unit against a $target $unit target '
              '(${diff.round()}% over)');
        } else if (diff <= -20) {
          under.add('$name at $actual $unit against a $target $unit target '
              '(${diff.abs().round()}% under)');
        }
      }

      compare('calories', totals.caloriesKcal, targets.caloriesKcal, 'kcal');
      compare('protein', totals.proteinGrams, targets.proteinGrams, 'g');
      compare('carbs', totals.carbsGrams, targets.carbsGrams, 'g');
      compare('fat', totals.fatGrams, targets.fatGrams, 'g');

      if (over.isNotEmpty) {
        healthLabel = 'Heavier day';
        parts.add(
          'Compared with your targets, you went over on ${over.join(', ')}. '
          'Bringing that back toward target tomorrow — a smaller portion of '
          'the heaviest dish, or swapping a fried or sugary item for something '
          'grilled, baked, or vegetable-based — keeps your energy steadier and '
          'stops the extra adding up over the week.',
        );
      }
      if (under.isNotEmpty) {
        parts.add(
          'You came in under on ${under.join(', ')}. '
          'Topping that up matters: protein keeps you full and protects muscle, '
          'and eating too far under your calorie target leaves you low on '
          'energy and more likely to overeat later.',
        );
      }
      if (over.isEmpty && under.isEmpty) {
        healthLabel = 'Looks healthy';
        parts.add(
          'Every macro landed close to your target today, which is exactly '
          'the pattern worth repeating — steady energy, enough protein, and '
          'no single macro crowding out the rest.',
        );
      }

      if (targets.waterMl > 0) {
        final remaining = targets.waterMl - totals.waterMl;
        parts.add(
          remaining > 0
              ? 'Water is at ${totals.waterMl} ml of ${targets.waterMl} ml, so '
                  'about $remaining ml still to go before bed.'
              : 'Water is at ${totals.waterMl} ml, which meets your '
                  '${targets.waterMl} ml goal.',
        );
      }
    }

    if (totals.mealCount < 3) {
      parts.add(
        'Only ${totals.mealCount} ${totals.mealCount == 1 ? 'meal was' : 'meals were'} '
        'logged. Spreading your food across at least three meals keeps blood '
        'sugar steadier and avoids the long empty stretches that usually end '
        'in overeating.',
      );
    }

    final timing = MealTimingAnalyzer.analyze(entries);
    for (final issue in timing.issues) {
      parts.add('${issue.detail} ${issue.advice}');
    }

    return _DailyMacroReview(
      healthLabel: healthLabel,
      summary: parts.join(' '),
    );
  }

  List<FoodEntryModel> _entriesForDay(
    List<FoodEntryModel> entries,
    DateTime date,
  ) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    return _entriesForRange(entries, start: start, end: end);
  }

  List<FoodEntryModel> _entriesForRange(
    List<FoodEntryModel> entries, {
    required DateTime start,
    required DateTime end,
  }) {
    return entries.where((entry) {
      final createdAt = entry.createdAt;
      return !createdAt.isBefore(start) && createdAt.isBefore(end);
    }).toList();
  }

  DateTime _startOfWeek(DateTime value) {
    final day = DateTime(value.year, value.month, value.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  _ComparisonRanges _comparisonRanges(String type) {
    final now = DateTime.now();

    if (type == AppConstants.analysisWeekly) {
      final currentStart = _startOfWeek(now);
      final currentEnd = currentStart.add(const Duration(days: 7));
      final previousStart = currentStart.subtract(const Duration(days: 7));
      final previousEnd = currentStart;
      return _ComparisonRanges(
        title: 'This week vs previous week',
        currentStart: currentStart,
        currentEnd: currentEnd,
        previousStart: previousStart,
        previousEnd: previousEnd,
        currentLabel: _formatRangeLabel(currentStart, currentEnd),
        previousLabel: _formatRangeLabel(previousStart, previousEnd),
      );
    }

    if (type == AppConstants.analysisMonthly) {
      final currentStart = DateTime(now.year, now.month);
      final currentEnd = DateTime(now.year, now.month + 1);
      final previousStart = DateTime(now.year, now.month - 1);
      final previousEnd = currentStart;
      return _ComparisonRanges(
        title: 'This month vs previous month',
        currentStart: currentStart,
        currentEnd: currentEnd,
        previousStart: previousStart,
        previousEnd: previousEnd,
        currentLabel: _formatMonthLabel(currentStart),
        previousLabel: _formatMonthLabel(previousStart),
      );
    }

    final currentStart = DateTime(now.year);
    final currentEnd = DateTime(now.year + 1);
    final previousStart = DateTime(now.year - 1);
    final previousEnd = currentStart;
    return _ComparisonRanges(
      title: 'This year vs previous year',
      currentStart: currentStart,
      currentEnd: currentEnd,
      previousStart: previousStart,
      previousEnd: previousEnd,
      currentLabel: 'Year ${currentStart.year}',
      previousLabel: 'Year ${previousStart.year}',
    );
  }

  String _formatRangeLabel(DateTime start, DateTime end) {
    final inclusiveEnd = end.subtract(const Duration(days: 1));
    return '${_formatDateLabel(start)} to ${_formatDateLabel(inclusiveEnd)}';
  }

  String _formatMonthLabel(DateTime value) {
    return '${_monthName(value.month)} ${value.year}';
  }

  String _formatDateLabel(DateTime value) {
    return '${value.day} ${_monthName(value.month)} ${value.year}';
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  Map<String, dynamic> _entryPayload(FoodEntryModel entry) {
    return {
      'id': entry.id,
      'entry_type': entry.entryType,
      'text': entry.displayText,
      'image_url': entry.imageUrl,
      'created_at': entry.createdAt.toIso8601String(),
      'has_image': entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
      if (entry.hasAiNutrition) ...{
        'estimated_calories_kcal': entry.estimatedCaloriesKcal,
        'estimated_protein_g': entry.estimatedProteinGrams,
        'estimated_carbs_g': entry.estimatedCarbsGrams,
        'estimated_fat_g': entry.estimatedFatGrams,
      },
      if (entry.isDrink) ...{
        'drink_name': entry.drinkName,
        'drink_amount_ml': entry.drinkAmountMl,
        'drink_tags': entry.drinkTags,
        'drink_note': entry.drinkNote,
      },
    };
  }

  Future<Map<String, dynamic>> _nutritionContextForEntries(
    List<FoodEntryModel> entries,
  ) async {
    final targets = await _activeNutritionTargets();
    final actuals = NutritionTotalsEstimator.fromEntries(entries);
    return {
      if (targets != null) 'nutrition_targets': targets.toJson(),
      'nutrition_actuals': actuals.toJson(),
    };
  }

  Future<NutritionTargetsModel?> _activeNutritionTargets() async {
    final userId = _sessionService.userId.value;
    final profileId = _sessionService.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      return null;
    }

    try {
      final user = await _userRepository.getCurrentUser(userId);
      final profile = user.profiles.firstWhere(
        (item) => item.id == profileId,
      );
      return NutritionTargetsCalculator.forProfile(
        profile,
        locationClimateAdjustmentMlPerKg:
            _hydrationEnvironmentService.waterAdjustmentMlPerKg,
      );
    } catch (_) {
      return null;
    }
  }

  String _entryContext(FoodEntryModel entry) {
    if (entry.isDrink) {
      final label = entry.displayText;
      final tags = entry.drinkTags.isEmpty
          ? ''
          : ' Tags: ${entry.drinkTags.join(', ')}.';
      final note = (entry.drinkNote ?? '').trim();
      final noteText = note.isEmpty ? '' : ' Note: $note.';
      return 'Drink log: $label.$tags$noteText';
    }
    final description = (entry.text ?? '').trim();
    if (description.isEmpty) {
      return 'Food log with no written description';
    }
    return description;
  }

  String _dailyContext(List<FoodEntryModel> entries) {
    if (entries.isEmpty) {
      return 'No meals logged yet';
    }
    final sorted = entries.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final labels = sorted.map((entry) {
      final text = entry.displayText.trim();
      final fallback = entry.isDrink ? 'Drink log' : 'Meal log';
      return '${_shortTime(entry.createdAt)} ${text.isEmpty ? fallback : text}';
    }).toList();
    if (labels.isEmpty) {
      return '${entries.length} food logs recorded';
    }
    final actuals = NutritionTotalsEstimator.fromEntries(entries);
    return '${actuals.mealCount} meals · ${actuals.drinkCount} drinks\n${labels.join('\n')}';
  }

  String _shortTime(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatSupabaseError(PostgrestException error) {
    final message = error.message.toLowerCase();
    if (message.contains('relation') && message.contains('does not exist')) {
      return 'Supabase table "${AppConfig.aiInsightsTable}" was not found. Run the SQL setup first.';
    }
    if (message.contains('row-level security') ||
        message.contains('permission denied')) {
      return 'Supabase blocked this request. Check the ai_insights RLS policies.';
    }
    return error.message;
  }
}

class InsightDataAvailability {
  const InsightDataAvailability._({
    required this.hasData,
    this.message = '',
  });

  const InsightDataAvailability.available()
      : this._(
          hasData: true,
        );

  const InsightDataAvailability.unavailable(String message)
      : this._(
          hasData: false,
          message: message,
        );

  final bool hasData;
  final String message;
}

class _ComparisonRanges {
  const _ComparisonRanges({
    required this.title,
    required this.currentStart,
    required this.currentEnd,
    required this.previousStart,
    required this.previousEnd,
    required this.currentLabel,
    required this.previousLabel,
  });

  final String title;
  final DateTime currentStart;
  final DateTime currentEnd;
  final DateTime previousStart;
  final DateTime previousEnd;
  final String currentLabel;
  final String previousLabel;
}

/// Null rather than 0 for anything missing or unparseable, so "the model
/// didn't say" is never stored as a real zero-calorie reading.
int? _intOrNull(dynamic value) {
  if (value == null) return null;
  final parsed = value is num ? value.toDouble() : double.tryParse('$value');
  if (parsed == null || !parsed.isFinite || parsed < 0) return null;
  return parsed.round();
}

class FoodScanResult {
  const FoodScanResult({
    required this.foodDetected,
    required this.detectedFood,
    required this.estimatedAmount,
    required this.message,
    this.caloriesKcal,
    this.proteinGrams,
    this.carbsGrams,
    this.fatGrams,
  });

  final bool foodDetected;
  final String detectedFood;
  final String estimatedAmount;
  final String message;

  /// Estimated for the portion named in [estimatedAmount], returned by the
  /// same vision call as the identification. Null when the model could not
  /// produce a usable set — never zero, so "unknown" is not mistaken for
  /// "this meal has no calories".
  final int? caloriesKcal;
  final int? proteinGrams;
  final int? carbsGrams;
  final int? fatGrams;

  bool get hasNutrition =>
      caloriesKcal != null &&
      proteinGrams != null &&
      carbsGrams != null &&
      fatGrams != null;

  /// Scales every macro by [factor], for the portion stepper on the Quick
  /// Check result. Done on-device so changing the portion costs no AI call.
  FoodScanResult scaled(double factor) {
    if (!hasNutrition) return this;
    return FoodScanResult(
      foodDetected: foodDetected,
      detectedFood: detectedFood,
      estimatedAmount: estimatedAmount,
      message: message,
      caloriesKcal: (caloriesKcal! * factor).round(),
      proteinGrams: (proteinGrams! * factor).round(),
      carbsGrams: (carbsGrams! * factor).round(),
      fatGrams: (fatGrams! * factor).round(),
    );
  }
}

class _GeneratedInsight {
  const _GeneratedInsight({
    required this.result,
    this.details,
    this.usedFallback = false,
  });

  final String result;
  final AIInsightDetails? details;
  final bool usedFallback;
}

/// Pairs a saved [AnalysisModel] with whether it came from a real AI
/// call or the local heuristic fallback — callers use this to decide
/// whether to charge an AI credit for the result.
class AiInsightOutcome {
  const AiInsightOutcome({required this.analysis, required this.usedFallback});

  final AnalysisModel analysis;
  final bool usedFallback;
}

/// The macro-driven day review used when the AI write-up is unavailable.
class _DailyMacroReview {
  const _DailyMacroReview({
    required this.healthLabel,
    required this.summary,
  });

  final String healthLabel;
  final String summary;
}

class _FallbackInsightEstimate {
  const _FallbackInsightEstimate({
    required this.calorieEstimate,
    required this.healthLabel,
    required this.healthSummary,
    required this.suggestion,
  });

  final int calorieEstimate;
  final String healthLabel;
  final String healthSummary;
  final String suggestion;

  String get estimatedProtein => '${(calorieEstimate * 0.18 / 4).round()} g';

  String get estimatedCarbs => '${(calorieEstimate * 0.48 / 4).round()} g';

  String get estimatedFat => '${(calorieEstimate * 0.28 / 9).round()} g';

  static _FallbackInsightEstimate fromEntry(FoodEntryModel entry) {
    return _fromTexts(
      texts: [(entry.text ?? '').trim()],
      hasImage: entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
      contextLabel: 'this meal',
    );
  }

  static _FallbackInsightEstimate _fromTexts({
    required List<String> texts,
    required bool hasImage,
    required String contextLabel,
  }) {
    final text = texts.join(' ').toLowerCase();

    const healthyKeywords = [
      'salad',
      'fruit',
      'vegetable',
      'veggie',
      'grilled',
      'boiled',
      'oats',
      'yogurt',
      'dal',
      'lentil',
      'egg',
      'chicken',
      'fish',
      'rice',
      'roti',
      'water',
      'smoothie',
    ];
    const indulgentKeywords = [
      'burger',
      'pizza',
      'fries',
      'fried',
      'cake',
      'ice cream',
      'cola',
      'soda',
      'shawarma',
      'paratha',
      'biryani',
      'dessert',
      'chips',
      'donut',
    ];

    var healthyHits = 0;
    var indulgentHits = 0;

    for (final word in healthyKeywords) {
      if (text.contains(word)) {
        healthyHits++;
      }
    }
    for (final word in indulgentKeywords) {
      if (text.contains(word)) {
        indulgentHits++;
      }
    }

    final wordCount = text
        .split(RegExp(r'\s+'))
        .where((word) => word.trim().isNotEmpty)
        .length;

    var calories =
        180 + (wordCount * 18) + (indulgentHits * 110) + (healthyHits * 35);
    if (hasImage) {
      calories += 40;
    }
    calories = calories.clamp(120, 2600);

    if (healthyHits > indulgentHits) {
      return _FallbackInsightEstimate(
        calorieEstimate: calories,
        healthLabel: 'Looks healthy',
        healthSummary:
            'The foods mentioned in $contextLabel appear fairly balanced, although this is still an estimate.',
        suggestion:
            'Keep portions steady and add vegetables or water if you want the meal to stay balanced.',
      );
    }
    if (indulgentHits > healthyHits) {
      return _FallbackInsightEstimate(
        calorieEstimate: calories,
        healthLabel: 'Unhealthy',
        healthSummary:
            'The foods mentioned in $contextLabel may be heavier in oil, sugar, or refined carbs.',
        suggestion:
            'A lighter next meal with vegetables, protein, and fewer fried items could help balance things out.',
      );
    }
    return _FallbackInsightEstimate(
      calorieEstimate: calories,
      healthLabel: 'Balanced',
      healthSummary:
          'The pattern in $contextLabel looks mixed or reasonably balanced from the saved text, but it is still an estimate.',
      suggestion:
          'Adding clearer portion sizes or sides next time would help make the estimate more accurate.',
    );
  }
}

/// Macro estimate for one planned meal, produced by the AI plan check.
class MealPlanItemEstimate {
  const MealPlanItemEstimate({
    required this.caloriesKcal,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
  });

  final int caloriesKcal;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
}

/// Outcome of an AI check on a user-written meal plan.
class MealPlanCheckResult {
  const MealPlanCheckResult({
    required this.analysis,
    required this.score,
    required this.potentialScore,
    required this.tag,
    required this.review,
    required this.itemEstimates,
  });

  final AnalysisModel analysis;
  final double? score;
  final double? potentialScore;
  final String tag;
  final String review;

  /// Keyed by meal plan item id.
  final Map<String, MealPlanItemEstimate> itemEstimates;
}

/// Outcome of an AI check across a whole week of a meal plan.
class MealPlanWeekCheckResult {
  const MealPlanWeekCheckResult({
    required this.analysis,
    required this.weekCheck,
    required this.dayChecks,
    required this.itemEstimates,
  });

  final AnalysisModel analysis;

  /// The week-level score, tag and review.
  final MealPlanDayCheck weekCheck;

  /// Per-day results keyed by day (see `mealPlanDayKey`).
  final Map<String, MealPlanDayCheck> dayChecks;

  /// Macro estimates keyed by meal plan item id, covering the whole plan.
  final Map<String, MealPlanItemEstimate> itemEstimates;
}
