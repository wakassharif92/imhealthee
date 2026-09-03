class FoodEntryModel {
  const FoodEntryModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.createdAt,
    required this.visibility,
    this.entryType = FoodEntryType.food,
    this.text,
    this.imageUrl,
    this.drinkName,
    this.drinkAmountMl,
    this.drinkTags = const <String>[],
    this.drinkNote,
    this.estimatedCaloriesKcal,
    this.estimatedProteinGrams,
    this.estimatedCarbsGrams,
    this.estimatedFatGrams,
    this.nutritionSource,
    this.nutritionCalculatedAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String entryType;
  final String? text;
  final String? imageUrl;
  final String? drinkName;
  final int? drinkAmountMl;
  final List<String> drinkTags;
  final String? drinkNote;
  final int? estimatedCaloriesKcal;
  final int? estimatedProteinGrams;
  final int? estimatedCarbsGrams;
  final int? estimatedFatGrams;
  final String? nutritionSource;
  final DateTime? nutritionCalculatedAt;
  final DateTime createdAt;
  final String visibility;

  bool get isDrink => entryType == FoodEntryType.drink;

  bool get hasAiNutrition =>
      nutritionSource == NutritionSource.atomAi &&
      nutritionCalculatedAt != null &&
      estimatedCaloriesKcal != null &&
      estimatedProteinGrams != null &&
      estimatedCarbsGrams != null &&
      estimatedFatGrams != null;

  String get amountLabel {
    final amountMl = drinkAmountMl;
    if (amountMl == null) {
      return '';
    }
    if (amountMl >= 1000) {
      return '${(amountMl / 1000).toStringAsFixed(amountMl % 1000 == 0 ? 0 : 1)} L';
    }
    return '$amountMl ml';
  }

  String get displayText {
    if (isDrink) {
      final name = (drinkName ?? text ?? '').trim();
      final amount = amountLabel;
      if (name.isEmpty) {
        return amount.isEmpty ? 'Drink log entry' : amount;
      }
      return amount.isEmpty ? name : '$name - $amount';
    }
    return (text ?? '').trim();
  }

  factory FoodEntryModel.fromJson(Map<String, dynamic> json) {
    final userId = json['userId'] ?? json['user_id'];
    final profileId = json['profileId'] ?? json['profile_id'];
    final entryType = json['entryType'] ?? json['entry_type'];
    final text = json['text'];
    final imageUrl = json['imageUrl'] ?? json['image_url'];
    final drinkName = json['drinkName'] ?? json['drink_name'];
    final drinkAmountMl = json['drinkAmountMl'] ?? json['drink_amount_ml'];
    final drinkTags = json['drinkTags'] ?? json['drink_tags'];
    final drinkNote = json['drinkNote'] ?? json['drink_note'];
    final estimatedCaloriesKcal =
        json['estimatedCaloriesKcal'] ?? json['estimated_calories_kcal'];
    final estimatedProteinGrams =
        json['estimatedProteinGrams'] ?? json['estimated_protein_g'];
    final estimatedCarbsGrams =
        json['estimatedCarbsGrams'] ?? json['estimated_carbs_g'];
    final estimatedFatGrams =
        json['estimatedFatGrams'] ?? json['estimated_fat_g'];
    final nutritionSource = json['nutritionSource'] ?? json['nutrition_source'];
    final nutritionCalculatedAt =
        json['nutritionCalculatedAt'] ?? json['nutrition_calculated_at'];
    final createdAt = json['createdAt'] ?? json['created_at'];
    final visibility = json['visibility'];
    final id = json['id'];

    return FoodEntryModel(
      id: '$id',
      userId: '$userId',
      profileId: profileId as String? ?? '',
      entryType: '$entryType'.isEmpty || entryType == null
          ? FoodEntryType.food
          : '$entryType',
      text: text as String?,
      imageUrl: imageUrl as String?,
      drinkName: drinkName as String?,
      drinkAmountMl: (drinkAmountMl as num?)?.toInt(),
      drinkTags: _stringListFromJson(drinkTags),
      drinkNote: drinkNote as String?,
      estimatedCaloriesKcal: (estimatedCaloriesKcal as num?)?.toInt(),
      estimatedProteinGrams: (estimatedProteinGrams as num?)?.toInt(),
      estimatedCarbsGrams: (estimatedCarbsGrams as num?)?.toInt(),
      estimatedFatGrams: (estimatedFatGrams as num?)?.toInt(),
      nutritionSource: nutritionSource as String?,
      nutritionCalculatedAt: nutritionCalculatedAt == null
          ? null
          : DateTime.parse('$nutritionCalculatedAt'),
      // The DB column is timestamptz, so Postgres always returns this with
      // an explicit UTC offset. Callers group/filter entries by calendar
      // day using .year/.month/.day (e.g. the daily food/drink sections,
      // the water log total), so normalize to local time here once rather
      // than at each call site — otherwise a log made late at night can
      // land in a different day's bucket than the rest of that day's logs.
      createdAt: DateTime.parse('$createdAt').toLocal(),
      visibility: '$visibility',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'profileId': profileId,
      'entryType': entryType,
      'text': text,
      'imageUrl': imageUrl,
      'drinkName': drinkName,
      'drinkAmountMl': drinkAmountMl,
      'drinkTags': drinkTags,
      'drinkNote': drinkNote,
      'estimatedCaloriesKcal': estimatedCaloriesKcal,
      'estimatedProteinGrams': estimatedProteinGrams,
      'estimatedCarbsGrams': estimatedCarbsGrams,
      'estimatedFatGrams': estimatedFatGrams,
      'nutritionSource': nutritionSource,
      'nutritionCalculatedAt': nutritionCalculatedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'visibility': visibility,
    };
  }

  Map<String, dynamic> toSupabaseJson() {
    final json = <String, dynamic>{
      'user_id': userId,
      'profile_id': profileId,
      'text': text,
      'image_url': imageUrl,
      // Send an explicit UTC instant — a naive local-time string sent to a
      // timestamptz column gets reinterpreted by Postgres as UTC, silently
      // shifting the stored moment for anyone not in UTC+0.
      'created_at': createdAt.toUtc().toIso8601String(),
      'visibility': visibility,
    };
    if (estimatedCaloriesKcal != null ||
        estimatedProteinGrams != null ||
        estimatedCarbsGrams != null ||
        estimatedFatGrams != null ||
        nutritionSource != null ||
        nutritionCalculatedAt != null) {
      json.addAll({
        'estimated_calories_kcal': estimatedCaloriesKcal,
        'estimated_protein_g': estimatedProteinGrams,
        'estimated_carbs_g': estimatedCarbsGrams,
        'estimated_fat_g': estimatedFatGrams,
        'nutrition_source': nutritionSource,
        'nutrition_calculated_at': nutritionCalculatedAt?.toIso8601String(),
      });
    }
    if (isDrink) {
      json.addAll({
        'entry_type': entryType,
        'drink_name': drinkName,
        'drink_amount_ml': drinkAmountMl,
        'drink_tags': drinkTags,
        'drink_note': drinkNote,
      });
    }
    return json;
  }

  FoodEntryModel copyWith({
    int? estimatedCaloriesKcal,
    int? estimatedProteinGrams,
    int? estimatedCarbsGrams,
    int? estimatedFatGrams,
    String? nutritionSource,
    DateTime? nutritionCalculatedAt,
  }) {
    return FoodEntryModel(
      id: id,
      userId: userId,
      profileId: profileId,
      entryType: entryType,
      text: text,
      imageUrl: imageUrl,
      drinkName: drinkName,
      drinkAmountMl: drinkAmountMl,
      drinkTags: drinkTags,
      estimatedCaloriesKcal:
          estimatedCaloriesKcal ?? this.estimatedCaloriesKcal,
      estimatedProteinGrams:
          estimatedProteinGrams ?? this.estimatedProteinGrams,
      estimatedCarbsGrams: estimatedCarbsGrams ?? this.estimatedCarbsGrams,
      estimatedFatGrams: estimatedFatGrams ?? this.estimatedFatGrams,
      nutritionSource: nutritionSource ?? this.nutritionSource,
      nutritionCalculatedAt:
          nutritionCalculatedAt ?? this.nutritionCalculatedAt,
      createdAt: createdAt,
      visibility: visibility,
    );
  }

  static List<String> _stringListFromJson(dynamic value) {
    if (value is List) {
      return value.map((item) => '$item').toList();
    }
    return const <String>[];
  }
}

class FoodEntryType {
  const FoodEntryType._();

  static const food = 'food';
  static const drink = 'drink';
}

class NutritionSource {
  const NutritionSource._();

  static const atomAi = 'atom_ai';
}
