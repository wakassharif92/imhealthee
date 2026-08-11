import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';
import '../models/analysis_model.dart';
import '../models/food_entry_model.dart';
import '../providers/ai_provider.dart';
import '../providers/food_provider.dart';

class AIRepository {
  AIRepository(
    this._aiProvider,
    this._foodProvider, {
    SupabaseClient? client,
  }) : _client = client ?? Supabase.instance.client;

  final AIProvider _aiProvider;
  final FoodProvider _foodProvider;
  final SupabaseClient _client;

  Future<FoodScanResult> scanFoodFromImage({
    required String imageUrl,
  }) async {
    try {
      final response = await _client.functions.invoke(
        AppConfig.atomAiFunctionName,
        body: {
          'type': 'food_scan',
          'image_url': imageUrl,
        },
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
        );
      }

      throw Exception('Atom AI returned an invalid food scan response.');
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

  Future<AnalysisModel> createFoodEntryInsight({
    required String userId,
    required String profileId,
    required FoodEntryModel entry,
  }) async {
    final context = _entryContext(entry);
    final generated = await _generateFoodEntryInsight(entry);

    return _saveAnalysis(
      AnalysisModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: AppConstants.analysisEntry,
        sourceType: 'food_entry',
        title: 'Meal insight',
        contextSummary: context,
        result: generated.result,
        createdAt: DateTime.now(),
        relatedDate: entry.createdAt,
        details: generated.details,
      ),
    );
  }

  Future<AnalysisModel> createDailyInsight({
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

    return _saveAnalysis(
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
  }

  Future<AnalysisModel> createComparisonInsight({
    required String userId,
    required String profileId,
    required String type,
  }) async {
    final allEntries = await _foodProvider.fetchFoodLogs(
      userId: userId,
      profileId: profileId,
    );

    final now = DateTime.now();
    late final DateTime currentStart;
    late final DateTime currentEnd;
    late final DateTime previousStart;
    late final DateTime previousEnd;
    late final String title;
    late final String currentLabel;
    late final String previousLabel;

    if (type == AppConstants.analysisWeekly) {
      currentStart = _startOfWeek(now);
      currentEnd = currentStart.add(const Duration(days: 7));
      previousStart = currentStart.subtract(const Duration(days: 7));
      previousEnd = currentStart;
      title = 'This week vs previous week';
      currentLabel = _formatRangeLabel(currentStart, currentEnd);
      previousLabel = _formatRangeLabel(previousStart, previousEnd);
    } else if (type == AppConstants.analysisMonthly) {
      currentStart = DateTime(now.year, now.month);
      currentEnd = DateTime(now.year, now.month + 1);
      previousStart = DateTime(now.year, now.month - 1);
      previousEnd = currentStart;
      title = 'This month vs previous month';
      currentLabel = _formatMonthLabel(currentStart);
      previousLabel = _formatMonthLabel(previousStart);
    } else {
      currentStart = DateTime(now.year);
      currentEnd = DateTime(now.year + 1);
      previousStart = DateTime(now.year - 1);
      previousEnd = currentStart;
      title = 'This year vs previous year';
      currentLabel = 'Year ${currentStart.year}';
      previousLabel = 'Year ${previousStart.year}';
    }

    final currentEntries = _entriesForRange(
      allEntries,
      start: currentStart,
      end: currentEnd,
    );
    final previousEntries = _entriesForRange(
      allEntries,
      start: previousStart,
      end: previousEnd,
    );

    final generated = await _generateComparisonInsight(
      currentLabel: currentLabel,
      previousLabel: previousLabel,
      currentEntries: currentEntries,
      previousEntries: previousEntries,
    );

    return _saveAnalysis(
      AnalysisModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: type,
        sourceType: 'comparison',
        title: title,
        contextSummary:
            '${currentEntries.length} logs in $currentLabel, ${previousEntries.length} logs in $previousLabel',
        result: generated.result,
        createdAt: DateTime.now(),
        relatedDate: currentStart,
        details: generated.details,
      ),
    );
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

  Future<_GeneratedInsight> _generateFoodEntryInsight(FoodEntryModel entry) async {
    try {
      return await _invokeAtomAiFunction({
        'type': 'food_entry',
        'entry': {
          'text': entry.text,
          'image_url': entry.imageUrl,
          'created_at': entry.createdAt.toIso8601String(),
          'has_image': entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
        },
      });
    } catch (_) {
      return _fallbackFoodEntryInsight(entry);
    }
  }

  Future<_GeneratedInsight> _generateDailyInsight({
    required DateTime date,
    required List<FoodEntryModel> entries,
  }) async {
    try {
      return await _invokeAtomAiFunction({
        'type': 'daily_summary',
        'date': date.toIso8601String(),
        'entries': entries
            .map(
              (entry) => {
                'text': entry.text,
                'has_image':
                    entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
                'created_at': entry.createdAt.toIso8601String(),
              },
            )
            .toList(),
      });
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
      return await _invokeAtomAiFunction({
        'type': 'comparison',
        'current_label': currentLabel,
        'previous_label': previousLabel,
        'current_entries': currentEntries
            .map(
              (entry) => {
                'text': entry.text,
                'has_image':
                    entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
              },
            )
            .toList(),
        'previous_entries': previousEntries
            .map(
              (entry) => {
                'text': entry.text,
                'has_image':
                    entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
              },
            )
            .toList(),
      });
    } catch (_) {
      final result = await _aiProvider.comparePeriods(
        currentLabel: currentLabel,
        previousLabel: previousLabel,
        currentEntries: currentEntries,
        previousEntries: previousEntries,
      );
      return _GeneratedInsight(
        result: result,
      );
    }
  }

  Future<_GeneratedInsight> _invokeAtomAiFunction(
    Map<String, dynamic> payload,
  ) async {
    final response = await _client.functions
        .invoke(
          AppConfig.atomAiFunctionName,
          body: payload,
        )
        .timeout(
          const Duration(seconds: 25),
          onTimeout: () => throw Exception(
            'Atom AI is taking too long to respond. Please try again.',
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

    throw Exception('Atom AI function returned an invalid response.');
  }

  Future<_GeneratedInsight> _fallbackFoodEntryInsight(FoodEntryModel entry) async {
    final estimate = _FallbackInsightEstimate.fromEntry(entry);
    final result = await _aiProvider.analyzeFoodEntry(entry: entry);
    return _GeneratedInsight(
      result: result,
      details: AIInsightDetails(
        healthLabel: estimate.healthLabel,
        healthyOrNotReason: estimate.healthSummary,
        suggestion: estimate.suggestion,
        estimatedCalories: '${estimate.calorieEstimate} kcal',
        atomAiSays: result,
      ),
    );
  }

  Future<_GeneratedInsight> _fallbackDailyInsight({
    required DateTime date,
    required List<FoodEntryModel> entries,
  }) async {
    final estimate = _FallbackInsightEstimate.fromEntries(entries);
    final result = await _aiProvider.analyzeDay(date: date, entries: entries);
    return _GeneratedInsight(
      result: result,
      details: AIInsightDetails(
        healthLabel: estimate.healthLabel,
        healthyOrNotReason: estimate.healthSummary,
        suggestion: estimate.suggestion,
        estimatedCalories: '${estimate.calorieEstimate} kcal',
        atomAiSays: result,
      ),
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

  String _entryContext(FoodEntryModel entry) {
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
    final labels = entries
        .map((entry) => (entry.text ?? '').trim())
        .where((text) => text.isNotEmpty)
        .take(3)
        .toList();
    if (labels.isEmpty) {
      return '${entries.length} food logs recorded';
    }
    return labels.join(', ');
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

class FoodScanResult {
  const FoodScanResult({
    required this.foodDetected,
    required this.detectedFood,
    required this.estimatedAmount,
    required this.message,
  });

  final bool foodDetected;
  final String detectedFood;
  final String estimatedAmount;
  final String message;
}

class _GeneratedInsight {
  const _GeneratedInsight({
    required this.result,
    this.details,
  });

  final String result;
  final AIInsightDetails? details;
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

  static _FallbackInsightEstimate fromEntry(FoodEntryModel entry) {
    return _fromTexts(
      texts: [(entry.text ?? '').trim()],
      hasImage: entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
      contextLabel: 'this meal',
    );
  }

  static _FallbackInsightEstimate fromEntries(List<FoodEntryModel> entries) {
    return _fromTexts(
      texts: entries.map((entry) => (entry.text ?? '').trim()).toList(),
      hasImage: entries.any(
        (entry) => entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
      ),
      contextLabel: 'this day',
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
