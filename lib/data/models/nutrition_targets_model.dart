import 'account_profile_model.dart';

class NutritionTargetsModel {
  const NutritionTargetsModel({
    required this.age,
    required this.caloriesKcal,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.waterMl,
  });

  final int age;
  final int caloriesKcal;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final int waterMl;

  String get waterLabel {
    if (waterMl >= 1000) {
      return '${(waterMl / 1000).toStringAsFixed(1)} L';
    }
    return '$waterMl ml';
  }

  Map<String, dynamic> toJson() {
    return {
      'age': age,
      'calories_kcal': caloriesKcal,
      'protein_g': proteinGrams,
      'carbs_g': carbsGrams,
      'fat_g': fatGrams,
      'water_ml': waterMl,
    };
  }
}

class NutritionTargetsCalculator {
  const NutritionTargetsCalculator._();

  static NutritionTargetsModel? forProfile(
    AccountProfileModel profile, {
    double locationClimateAdjustmentMlPerKg = 0,
  }) {
    final heightCm = profile.heightCm;
    final weightKg = profile.weightKg;
    final dob = profile.dateOfBirth;
    final gender = profile.gender?.trim().toLowerCase();
    if (heightCm == null || weightKg == null || dob == null) {
      return null;
    }

    final age = _ageFromDateOfBirth(dob);
    if (age <= 0) {
      return null;
    }

    final bmr = _bmr(
      gender: gender,
      weightKg: weightKg,
      heightCm: heightCm,
      age: age,
    );
    final activeCalories = bmr * _activityMultiplier(profile.activityLevel);
    final adjustedCalories =
        _applyGoalCalories(activeCalories, profile.nutritionGoal);
    final calories = adjustedCalories.round().clamp(1200, 4500);
    final proteinMultiplier = _proteinMultiplier(profile.nutritionGoal);
    final protein = (weightKg * proteinMultiplier).round().clamp(35, 260);
    final fat = ((calories * 0.25) / 9).round().clamp(30, 160);
    final proteinCalories = protein * 4;
    final fatCalories = fat * 9;
    final carbs =
        ((calories - proteinCalories - fatCalories) / 4).round().clamp(80, 520);
    final waterBase = weightKg *
        _waterMlPerKg(
          age: age,
          country: profile.country,
          locationClimateAdjustmentMlPerKg: locationClimateAdjustmentMlPerKg,
          goal: profile.nutritionGoal,
          activityLevel: profile.activityLevel,
        );
    final waterMl = (waterBase / 50).round() * 50;
    final waterMinMax = _waterBoundsForAge(age);

    return NutritionTargetsModel(
      age: age,
      caloriesKcal: calories,
      proteinGrams: protein,
      carbsGrams: carbs,
      fatGrams: fat,
      waterMl: waterMl.clamp(waterMinMax.min, waterMinMax.max),
    );
  }

  static int _ageFromDateOfBirth(DateTime dateOfBirth) {
    final today = DateTime.now();
    var age = today.year - dateOfBirth.year;
    final birthdayThisYear = DateTime(
      today.year,
      dateOfBirth.month,
      dateOfBirth.day,
    );
    if (birthdayThisYear.isAfter(today)) {
      age--;
    }
    return age;
  }

  static double _bmr({
    required String? gender,
    required double weightKg,
    required double heightCm,
    required int age,
  }) {
    final base = (10 * weightKg) + (6.25 * heightCm) - (5 * age);
    if (gender == 'female') {
      return base - 161;
    }
    if (gender == 'male') {
      return base + 5;
    }
    return base - 78;
  }

  static double _activityMultiplier(ActivityLevel activityLevel) {
    switch (activityLevel) {
      case ActivityLevel.low:
        return 1.2;
      case ActivityLevel.moderate:
        return 1.35;
      case ActivityLevel.high:
        return 1.55;
    }
  }

  static double _applyGoalCalories(double calories, NutritionGoal goal) {
    switch (goal) {
      case NutritionGoal.loseWeight:
        return calories * 0.85;
      case NutritionGoal.gainWeight:
        return calories * 1.1;
      case NutritionGoal.pregnancy:
        return calories + 300;
      case NutritionGoal.healthyDiet:
      case NutritionGoal.maintain:
        return calories;
    }
  }

  static double _proteinMultiplier(NutritionGoal goal) {
    switch (goal) {
      case NutritionGoal.loseWeight:
        return 1.8;
      case NutritionGoal.gainWeight:
        return 1.7;
      case NutritionGoal.pregnancy:
        return 1.5;
      case NutritionGoal.healthyDiet:
      case NutritionGoal.maintain:
        return 1.6;
    }
  }

  static double _waterMlPerKg({
    required int age,
    required String? country,
    required double locationClimateAdjustmentMlPerKg,
    required NutritionGoal goal,
    required ActivityLevel activityLevel,
  }) {
    var mlPerKg = 35.0;

    if (age < 13) {
      mlPerKg += 5;
    } else if (age >= 65) {
      mlPerKg += 3;
    }

    switch (activityLevel) {
      case ActivityLevel.low:
        break;
      case ActivityLevel.moderate:
        mlPerKg += 2.5;
        break;
      case ActivityLevel.high:
        mlPerKg += 5;
        break;
    }

    mlPerKg += locationClimateAdjustmentMlPerKg > 0
        ? locationClimateAdjustmentMlPerKg
        : _climateWaterAdjustment(country);

    if (goal == NutritionGoal.pregnancy) {
      mlPerKg += 5;
    }
    return mlPerKg;
  }

  static double _climateWaterAdjustment(String? country) {
    final normalized = country?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) {
      return 0;
    }

    const hotClimateCountries = {
      'pakistan',
      'india',
      'united arab emirates',
      'uae',
      'saudi arabia',
      'qatar',
      'kuwait',
      'bahrain',
      'oman',
      'iraq',
      'iran',
      'egypt',
      'sudan',
      'nigeria',
      'kenya',
      'thailand',
      'indonesia',
      'malaysia',
      'singapore',
      'philippines',
    };

    const warmClimateCountries = {
      'australia',
      'bangladesh',
      'sri lanka',
      'nepal',
      'morocco',
      'turkey',
      'spain',
      'italy',
      'greece',
      'mexico',
      'brazil',
      'south africa',
    };

    if (hotClimateCountries.contains(normalized)) {
      return 5;
    }
    if (warmClimateCountries.contains(normalized)) {
      return 2.5;
    }
    return 0;
  }

  static _WaterBounds _waterBoundsForAge(int age) {
    if (age < 4) {
      return const _WaterBounds(min: 700, max: 2000);
    }
    if (age < 9) {
      return const _WaterBounds(min: 900, max: 2600);
    }
    if (age < 13) {
      return const _WaterBounds(min: 1100, max: 3200);
    }
    return const _WaterBounds(min: 1200, max: 5000);
  }
}

class _WaterBounds {
  const _WaterBounds({
    required this.min,
    required this.max,
  });

  final int min;
  final int max;
}
