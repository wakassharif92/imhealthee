class AccountProfileModel {
  const AccountProfileModel({
    required this.id,
    required this.name,
    required this.relationship,
    this.heightCm,
    this.weightKg,
    this.heightDisplayUnit = 'cm',
    this.dateOfBirth,
    this.country,
    this.gender,
    this.nutritionGoal = NutritionGoal.healthyDiet,
    this.activityLevel = ActivityLevel.moderate,
    this.hasCompletedDetails = true,
  });

  final String id;
  final String name;
  final String relationship;
  final double? heightCm;
  final double? weightKg;
  final String heightDisplayUnit;
  final DateTime? dateOfBirth;
  final String? country;
  final String? gender;
  final NutritionGoal nutritionGoal;
  final ActivityLevel activityLevel;
  final bool hasCompletedDetails;

  factory AccountProfileModel.fromJson(Map<String, dynamic> json) {
    return AccountProfileModel(
      id: '${json['id']}',
      name: '${json['name']}',
      relationship: json['relationship'] as String? ?? 'Profile',
      heightCm: (json['heightCm'] as num?)?.toDouble(),
      weightKg: ((json['weightKg'] ?? json['weight_kg']) as num?)?.toDouble(),
      heightDisplayUnit: json['heightDisplayUnit'] as String? ?? 'cm',
      dateOfBirth: json['dateOfBirth'] == null
          ? null
          : DateTime.parse('${json['dateOfBirth']}'),
      country: (json['country'] as String?)?.trim(),
      gender: (json['gender'] as String?)?.trim(),
      nutritionGoal: NutritionGoalX.fromValue(
        '${json['nutritionGoal'] ?? json['nutrition_goal'] ?? ''}',
      ),
      activityLevel: ActivityLevelX.fromValue(
        '${json['activityLevel'] ?? json['activity_level'] ?? ''}',
      ),
      hasCompletedDetails: json['hasCompletedDetails'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'relationship': relationship,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'heightDisplayUnit': heightDisplayUnit,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'country': country,
      'gender': gender,
      'nutritionGoal': nutritionGoal.value,
      'activityLevel': activityLevel.value,
      'hasCompletedDetails': hasCompletedDetails,
    };
  }

  AccountProfileModel copyWith({
    String? id,
    String? name,
    String? relationship,
    double? heightCm,
    double? weightKg,
    String? heightDisplayUnit,
    DateTime? dateOfBirth,
    String? country,
    String? gender,
    NutritionGoal? nutritionGoal,
    ActivityLevel? activityLevel,
    bool? hasCompletedDetails,
  }) {
    return AccountProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      heightDisplayUnit: heightDisplayUnit ?? this.heightDisplayUnit,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      country: country ?? this.country,
      gender: gender ?? this.gender,
      nutritionGoal: nutritionGoal ?? this.nutritionGoal,
      activityLevel: activityLevel ?? this.activityLevel,
      hasCompletedDetails: hasCompletedDetails ?? this.hasCompletedDetails,
    );
  }
}

enum NutritionGoal {
  healthyDiet,
  loseWeight,
  gainWeight,
  maintain,
  pregnancy,
}

extension NutritionGoalX on NutritionGoal {
  String get value {
    switch (this) {
      case NutritionGoal.healthyDiet:
        return 'healthy_diet';
      case NutritionGoal.loseWeight:
        return 'lose_weight';
      case NutritionGoal.gainWeight:
        return 'gain_weight';
      case NutritionGoal.maintain:
        return 'maintain';
      case NutritionGoal.pregnancy:
        return 'pregnancy';
    }
  }

  String get label {
    switch (this) {
      case NutritionGoal.healthyDiet:
        return 'Healthy diet';
      case NutritionGoal.loseWeight:
        return 'Lose weight';
      case NutritionGoal.gainWeight:
        return 'Gain weight';
      case NutritionGoal.maintain:
        return 'Maintain';
      case NutritionGoal.pregnancy:
        return 'Pregnancy';
    }
  }

  static NutritionGoal fromValue(String value) {
    final normalized = value.trim().toLowerCase();
    for (final goal in NutritionGoal.values) {
      if (goal.value == normalized) {
        return goal;
      }
    }
    return NutritionGoal.healthyDiet;
  }
}

enum ActivityLevel {
  low,
  moderate,
  high,
}

extension ActivityLevelX on ActivityLevel {
  String get value {
    switch (this) {
      case ActivityLevel.low:
        return 'low';
      case ActivityLevel.moderate:
        return 'moderate';
      case ActivityLevel.high:
        return 'high';
    }
  }

  String get label {
    switch (this) {
      case ActivityLevel.low:
        return 'Low';
      case ActivityLevel.moderate:
        return 'Moderate';
      case ActivityLevel.high:
        return 'High';
    }
  }

  static ActivityLevel fromValue(String value) {
    final normalized = value.trim().toLowerCase();
    for (final level in ActivityLevel.values) {
      if (level.value == normalized) {
        return level;
      }
    }
    return ActivityLevel.moderate;
  }
}
