import '../models/food_entry_model.dart';

class AIProvider {
  Future<String> analyzeFoodEntry({
    required FoodEntryModel entry,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final description = _cleanText(entry.text);
    if (entry.isDrink) {
      final label = entry.displayText;
      final tags = entry.drinkTags.toSet();
      final hydration = tags.contains('hydration')
          ? 'This supports hydration.'
          : 'This may not hydrate as well as plain water.';
      final caffeine = tags.contains('caffeine')
          ? 'It also adds caffeine, so timing and total daily intake matter.'
          : '';
      final alcohol = tags.contains('alcohol')
          ? 'Because it contains alcohol, moderation and spacing with water are important.'
          : '';
      return 'You logged $label. $hydration $caffeine $alcohol These insights are estimated from your log and may not be exact.';
    }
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

    final foodEntries = entries.where((entry) => !entry.isDrink).toList();
    final drinkEntries = entries.where((entry) => entry.isDrink).toList();
    final mealNames = foodEntries.map((entry) {
      final label = entry.displayText.trim();
      return label.isEmpty ? 'Meal log' : label;
    }).toList();
    final drinkNames = drinkEntries.map((entry) {
      final label = entry.displayText.trim();
      return label.isEmpty ? 'Drink log' : label;
    }).toList();
    final totalCalories = foodEntries
        .map((entry) => _FoodInsightEstimate.fromText(
              _cleanText(entry.text),
              hasImage: _hasImage(entry),
            ).calories)
        .fold<int>(0, (sum, value) => sum + value);
    final hydrationMl = drinkEntries
        .where((entry) => entry.drinkTags.contains('hydration'))
        .map((entry) => entry.drinkAmountMl ?? 0)
        .fold<int>(0, (sum, value) => sum + value);

    final healthyCount = foodEntries.where((entry) {
      final estimate = _FoodInsightEstimate.fromText(
        _cleanText(entry.text),
        hasImage: _hasImage(entry),
      );
      return estimate.isHealthy;
    }).length;

    final balanceLine = foodEntries.isEmpty ||
            healthyCount >= (foodEntries.length / 2)
        ? 'Your day leans fairly balanced overall.'
        : 'Your day looks a bit heavier overall, so adding more fiber and water could help.';
    final preview = mealNames.isEmpty
        ? '${foodEntries.length} meal logs'
        : mealNames.join(', ');
    final drinkLine = drinkEntries.isEmpty
        ? ''
        : 'Drinks review: You logged ${drinkNames.join(', ')}${hydrationMl > 0 ? ', including about $hydrationMl ml hydration' : ', with no plain water/hydration drink logged'}.';

    return 'Food review: Today you logged ${foodEntries.length} meals: $preview. Estimated food intake is about $totalCalories kcal. $balanceLine ${foodEntries.length < 3 ? 'Try logging at least 3 meals for a fuller day review. ' : ''}$drinkLine These insights are estimated from every saved log for this day and may not be exact.';
  }

  Future<String> comparePeriods({
    required String currentLabel,
    required String previousLabel,
    required List<FoodEntryModel> currentEntries,
    required List<FoodEntryModel> previousEntries,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 420));

    final currentCalories = currentEntries
        .where((entry) => !entry.isDrink)
        .map((entry) => _FoodInsightEstimate.fromText(
              _cleanText(entry.text),
              hasImage: _hasImage(entry),
            ).calories)
        .fold<int>(0, (sum, value) => sum + value);
    final previousCalories = previousEntries
        .where((entry) => !entry.isDrink)
        .map((entry) => _FoodInsightEstimate.fromText(
              _cleanText(entry.text),
              hasImage: _hasImage(entry),
            ).calories)
        .fold<int>(0, (sum, value) => sum + value);

    final currentCount = currentEntries.where((entry) => !entry.isDrink).length;
    final previousCount =
        previousEntries.where((entry) => !entry.isDrink).length;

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
    final foodEntries = entries.where((entry) => !entry.isDrink).toList();
    if (foodEntries.isEmpty) {
      return 0;
    }
    final healthy = foodEntries.where((entry) {
      final estimate = _FoodInsightEstimate.fromText(
        _cleanText(entry.text),
        hasImage: _hasImage(entry),
      );
      return estimate.isHealthy;
    }).length;
    return healthy / foodEntries.length;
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
        suggestion:
            'Keeping this kind of balance more often can support steadier habits.',
        isHealthy: true,
      );
    }

    if (indulgentHits > healthyHits) {
      return _FoodInsightEstimate(
        calories: calories,
        healthTone: 'a bit heavier',
        suggestion:
            'You could balance it by pairing similar meals with fruit, vegetables, or lighter snacks later.',
        isHealthy: false,
      );
    }

    return _FoodInsightEstimate(
      calories: calories,
      healthTone: 'mixed',
      suggestion:
          'Adding a little more detail in the log would help produce a better read next time.',
      isHealthy: false,
    );
  }
}
