import 'food_entry_model.dart';

class NutritionTotalsModel {
  const NutritionTotalsModel({
    required this.caloriesKcal,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.waterMl,
    required this.mealCount,
    required this.drinkCount,
  });

  final int caloriesKcal;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final int waterMl;
  final int mealCount;
  final int drinkCount;

  Map<String, dynamic> toJson() {
    return {
      'calories_kcal': caloriesKcal,
      'protein_g': proteinGrams,
      'carbs_g': carbsGrams,
      'fat_g': fatGrams,
      'water_ml': waterMl,
      'meal_count': mealCount,
      'drink_count': drinkCount,
    };
  }
}

class NutritionTotalsEstimator {
  const NutritionTotalsEstimator._();

  static NutritionTotalsModel fromEntries(List<FoodEntryModel> entries) {
    var calories = 0;
    var protein = 0;
    var carbs = 0;
    var fat = 0;
    var waterMl = 0;
    var mealCount = 0;
    var drinkCount = 0;

    for (final entry in entries) {
      if (entry.isDrink) {
        drinkCount++;
        if (entry.drinkTags.contains('hydration')) {
          waterMl += entry.drinkAmountMl ?? 0;
        }
        final drinkMacros = _savedMacros(entry);
        calories += drinkMacros.caloriesKcal;
        protein += drinkMacros.proteinGrams;
        carbs += drinkMacros.carbsGrams;
        fat += drinkMacros.fatGrams;
        continue;
      }

      mealCount++;
      final foodMacros = _savedMacros(entry);
      calories += foodMacros.caloriesKcal;
      protein += foodMacros.proteinGrams;
      carbs += foodMacros.carbsGrams;
      fat += foodMacros.fatGrams;
    }

    return NutritionTotalsModel(
      caloriesKcal: calories,
      proteinGrams: protein,
      carbsGrams: carbs,
      fatGrams: fat,
      waterMl: waterMl,
      mealCount: mealCount,
      drinkCount: drinkCount,
    );
  }

  static _MacroEstimate _savedMacros(FoodEntryModel entry) {
    if (entry.hasAiNutrition) {
      return _MacroEstimate(
        caloriesKcal: entry.estimatedCaloriesKcal!,
        proteinGrams: entry.estimatedProteinGrams!,
        carbsGrams: entry.estimatedCarbsGrams!,
        fatGrams: entry.estimatedFatGrams!,
      );
    }
    return const _MacroEstimate(
      caloriesKcal: 0,
      proteinGrams: 0,
      carbsGrams: 0,
      fatGrams: 0,
    );
  }
}

class _MacroEstimate {
  const _MacroEstimate({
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
