import '../models/food_entry_model.dart';

class AIProvider {
  Future<String> analyzeFoodEntry({
    required FoodEntryModel entry,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final description = _cleanText(entry.text);
    if (description.isEmpty) {
      return 'This food log does not have a written description yet, so the insight is limited. Add a short meal note next time for a better estimate.';
    }

    final estimate = _FoodInsightEstimate.fromText(
      description,
      hasImage: _hasImage(entry),
    );

    return 'You logged $description. This meal looks ${estimate.healthTone} and may be around ${estimate.calories} kcal. ${estimate.suggestion} These insights are estimated from your log and may not be exact.';
  }

  Future<String> analyzeDay({
    required DateTime date,
    required List<FoodEntryModel> entries,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));

    if (entries.isEmpty) {
      return 'There are no food logs saved for this day yet. Add meals through the day to unlock a more useful daily picture.';
    }

    final mealNames = entries
        .map((entry) => _cleanText(entry.text))
        .where((text) => text.isNotEmpty)
        .toList();
    final totalCalories = entries
        .map((entry) => _FoodInsightEstimate.fromText(
              _cleanText(entry.text),
              hasImage: _hasImage(entry),
            ).calories)
        .fold<int>(0, (sum, value) => sum + value);

    final healthyCount = entries.where((entry) {
      final estimate = _FoodInsightEstimate.fromText(
        _cleanText(entry.text),
        hasImage: _hasImage(entry),
      );
      return estimate.isHealthy;
    }).length;

    final balanceLine = healthyCount >= (entries.length / 2)
        ? 'Your day leans fairly balanced overall.'
        : 'Your day looks a bit heavier overall, so adding more fiber and water could help.';
    final preview =
        mealNames.isEmpty ? '${entries.length} meal logs' : mealNames.take(3).join(', ');

    return 'Today you logged ${entries.length} meals: $preview. Estimated intake is about $totalCalories kcal. $balanceLine These insights are estimated from your saved logs and may not be exact.';
  }

  Future<String> comparePeriods({
    required String currentLabel,
    required String previousLabel,
    required List<FoodEntryModel> currentEntries,
    required List<FoodEntryModel> previousEntries,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 420));

    final currentCalories = currentEntries
        .map((entry) => _FoodInsightEstimate.fromText(
              _cleanText(entry.text),
              hasImage: _hasImage(entry),
            ).calories)
        .fold<int>(0, (sum, value) => sum + value);
    final previousCalories = previousEntries
        .map((entry) => _FoodInsightEstimate.fromText(
              _cleanText(entry.text),
              hasImage: _hasImage(entry),
            ).calories)
        .fold<int>(0, (sum, value) => sum + value);

    final currentCount = currentEntries.length;
    final previousCount = previousEntries.length;

    if (currentCount == 0 && previousCount == 0) {
      return 'There are no food logs in either period yet, so there is nothing meaningful to compare.';
    }

    final mealDiff = currentCount - previousCount;
    final calorieDiff = currentCalories - previousCalories;
    final mealDirection = mealDiff >= 0 ? 'more' : 'fewer';
    final calorieDirection = calorieDiff >= 0 ? 'higher' : 'lower';

    final mealSentence = mealDiff == 0
        ? 'You logged the same number of meals in both periods.'
        : 'You logged ${mealDiff.abs()} $mealDirection meals in $currentLabel than $previousLabel.';
    final calorieSentence = calorieDiff == 0
        ? 'Estimated calorie load stayed about the same.'
        : 'Estimated calorie load looks ${calorieDiff.abs()} kcal $calorieDirection in $currentLabel.';

    final currentHealthy = _healthyRatio(currentEntries);
    final previousHealthy = _healthyRatio(previousEntries);
    final qualitySentence = currentHealthy > previousHealthy
        ? 'Your recent logs also look a little more balanced than the previous period.'
        : currentHealthy < previousHealthy
            ? 'Your recent logs look a bit heavier than the previous period.'
            : 'The overall meal quality pattern looks similar across both periods.';

    return '$mealSentence $calorieSentence $qualitySentence These comparisons are estimated from your saved food logs and may not be exact.';
  }

  double _healthyRatio(List<FoodEntryModel> entries) {
    if (entries.isEmpty) {
      return 0;
    }
    final healthy = entries.where((entry) {
      final estimate = _FoodInsightEstimate.fromText(
        _cleanText(entry.text),
        hasImage: _hasImage(entry),
      );
      return estimate.isHealthy;
    }).length;
    return healthy / entries.length;
  }

  bool _hasImage(FoodEntryModel entry) {
    final imageUrl = entry.imageUrl;
    return imageUrl != null && imageUrl.isNotEmpty;
  }

  String _cleanText(String? value) {
    return (value ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}

class _FoodInsightEstimate {
  const _FoodInsightEstimate({
    required this.calories,
    required this.healthTone,
    required this.suggestion,
    required this.isHealthy,
  });

  final int calories;
  final String healthTone;
  final String suggestion;
  final bool isHealthy;

  static _FoodInsightEstimate fromText(
    String text, {
    required bool hasImage,
  }) {
    final lower = text.toLowerCase();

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
      'rusk',
    ];

    var healthyHits = 0;
    var indulgentHits = 0;

    for (final word in healthyKeywords) {
      if (lower.contains(word)) {
        healthyHits++;
      }
    }
    for (final word in indulgentKeywords) {
      if (lower.contains(word)) {
        indulgentHits++;
      }
    }

    final wordCount =
        lower.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;
    var calories =
        170 + (wordCount * 16) + (healthyHits * 30) + (indulgentHits * 110);
    if (hasImage) {
      calories += 40;
    }
    calories = calories.clamp(120, 1400);

    if (healthyHits > indulgentHits) {
      return _FoodInsightEstimate(
        calories: calories,
        healthTone: 'fairly balanced',
        suggestion: 'Keeping this kind of balance more often can support steadier habits.',
        isHealthy: true,
      );
    }

    if (indulgentHits > healthyHits) {
      return _FoodInsightEstimate(
        calories: calories,
        healthTone: 'a bit heavier',
        suggestion: 'You could balance it by pairing similar meals with fruit, vegetables, or lighter snacks later.',
        isHealthy: false,
      );
    }

    return _FoodInsightEstimate(
      calories: calories,
      healthTone: 'mixed',
      suggestion: 'Adding a little more detail in the log would help produce a better read next time.',
      isHealthy: false,
    );
  }
}
