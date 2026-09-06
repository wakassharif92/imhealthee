import 'package:flutter/material.dart';

class MealPlanItemModel {
  const MealPlanItemModel({
    required this.id,
    required this.hour,
    required this.minute,
    required this.mealType,
    required this.description,
    this.days = const [],
    this.reminderEnabled = true,
    this.estimatedCaloriesKcal,
    this.estimatedProteinGrams,
    this.estimatedCarbsGrams,
    this.estimatedFatGrams,
  });

  final String id;
  final int hour;
  final int minute;
  final String mealType;
  final String description;

  /// ISO weekdays (1 = Monday ... 7 = Sunday) this meal applies to.
  /// Empty means every day.
  final List<int> days;

  final bool reminderEnabled;

  /// Macro estimates for this planned meal, filled in by the AI plan check
  /// and stored on the plan so any planned date can show its totals without
  /// another AI call. Null until the plan has been checked.
  final int? estimatedCaloriesKcal;
  final int? estimatedProteinGrams;
  final int? estimatedCarbsGrams;
  final int? estimatedFatGrams;

  bool get hasEstimates => estimatedCaloriesKcal != null;

  MealPlanItemModel copyWithEstimates({
    int? caloriesKcal,
    int? proteinGrams,
    int? carbsGrams,
    int? fatGrams,
  }) {
    return MealPlanItemModel(
      id: id,
      hour: hour,
      minute: minute,
      mealType: mealType,
      description: description,
      days: days,
      reminderEnabled: reminderEnabled,
      estimatedCaloriesKcal: caloriesKcal ?? estimatedCaloriesKcal,
      estimatedProteinGrams: proteinGrams ?? estimatedProteinGrams,
      estimatedCarbsGrams: carbsGrams ?? estimatedCarbsGrams,
      estimatedFatGrams: fatGrams ?? estimatedFatGrams,
    );
  }

  TimeOfDay get time => TimeOfDay(hour: hour, minute: minute);

  bool appliesOn(DateTime date) {
    if (days.isEmpty) {
      return true;
    }
    return days.contains(date.weekday);
  }

  static const _weekdayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  String get daysLabel {
    final unique = days.toSet();
    if (unique.isEmpty || unique.length == 7) {
      return 'Every day';
    }
    if (unique.length == 5 && unique.containsAll(const [1, 2, 3, 4, 5])) {
      return 'Weekdays';
    }
    if (unique.length == 2 && unique.containsAll(const [6, 7])) {
      return 'Weekends';
    }
    final sorted = unique.toList()..sort();
    return sorted.map((day) => _weekdayNames[day - 1]).join(', ');
  }

  factory MealPlanItemModel.fromJson(Map<String, dynamic> json) {
    return MealPlanItemModel(
      id: '${json['id'] ?? ''}',
      hour: _intFromJson(json['hour'], fallback: 9),
      minute: _intFromJson(json['minute']),
      mealType: '${json['meal_type'] ?? json['mealType'] ?? ''}',
      description: '${json['description'] ?? ''}',
      days: _daysFromJson(json['days']),
      reminderEnabled: json['reminder_enabled'] != false &&
          json['reminderEnabled'] != false,
      estimatedCaloriesKcal: _nullableIntFromJson(
        json['estimated_calories_kcal'] ?? json['estimatedCaloriesKcal'],
      ),
      estimatedProteinGrams: _nullableIntFromJson(
        json['estimated_protein_g'] ?? json['estimatedProteinGrams'],
      ),
      estimatedCarbsGrams: _nullableIntFromJson(
        json['estimated_carbs_g'] ?? json['estimatedCarbsGrams'],
      ),
      estimatedFatGrams: _nullableIntFromJson(
        json['estimated_fat_g'] ?? json['estimatedFatGrams'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'hour': hour,
      'minute': minute,
      'meal_type': mealType,
      'description': description,
      'days': days,
      'reminder_enabled': reminderEnabled,
      if (estimatedCaloriesKcal != null)
        'estimated_calories_kcal': estimatedCaloriesKcal,
      if (estimatedProteinGrams != null)
        'estimated_protein_g': estimatedProteinGrams,
      if (estimatedCarbsGrams != null)
        'estimated_carbs_g': estimatedCarbsGrams,
      if (estimatedFatGrams != null) 'estimated_fat_g': estimatedFatGrams,
    };
  }

  static int? _nullableIntFromJson(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.round();
    return int.tryParse('$value');
  }

  static int _intFromJson(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? fallback;
  }

  static List<int> _daysFromJson(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item is num ? item.toInt() : int.tryParse('$item'))
          .whereType<int>()
          .where((day) => day >= 1 && day <= 7)
          .toList();
    }
    return const [];
  }
}

/// One AI check, scoped to the date it was run for. A plan can schedule
/// different meals on different weekdays, so a check only describes the day
/// it looked at.
class MealPlanDayCheck {
  const MealPlanDayCheck({
    required this.score,
    required this.potentialScore,
    required this.tag,
    required this.review,
    required this.checkedAt,
  });

  final double? score;
  final double? potentialScore;
  final String tag;
  final String review;
  final DateTime checkedAt;

  factory MealPlanDayCheck.fromJson(Map<String, dynamic> json) {
    return MealPlanDayCheck(
      score: MealPlanModel._nullableDoubleFromJson(json['score']),
      potentialScore:
          MealPlanModel._nullableDoubleFromJson(json['potential_score']),
      tag: '${json['tag'] ?? ''}',
      review: '${json['review'] ?? ''}',
      checkedAt: DateTime.tryParse('${json['checked_at']}') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'potential_score': potentialScore,
      'tag': tag,
      'review': review,
      'checked_at': checkedAt.toIso8601String(),
    };
  }
}

/// Key for a week-level check in [MealPlanModel.aiChecks], stored under the
/// week's first day so it never collides with a per-day key.
String mealPlanWeekKey(DateTime weekStart) => 'week-${mealPlanDayKey(weekStart)}';

/// Date key used for [MealPlanModel.aiChecks].
String mealPlanDayKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

class MealPlanModel {
  const MealPlanModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.title,
    required this.purpose,
    required this.source,
    required this.notes,
    required this.aiReview,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
    this.aiScore,
    this.aiPotentialScore,
    this.aiTag = '',
    this.aiChecks = const {},
  });

  final String id;
  final String userId;
  final String profileId;
  final String title;
  final String purpose;
  final String source;
  final String notes;
  final String aiReview;
  final List<MealPlanItemModel> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Latest AI plan check: how good the plan is out of 5, the score it could
  /// reach if the listed gaps were fixed, and a short tag for the card.
  /// Null/empty until the plan has been checked.
  final double? aiScore;
  final double? aiPotentialScore;
  final String aiTag;

  /// Checks keyed by day (see [mealPlanDayKey]) so each date shows only the
  /// review that was actually run for it.
  final Map<String, MealPlanDayCheck> aiChecks;

  bool get hasAiCheck => aiScore != null;

  MealPlanDayCheck? checkFor(DateTime date) => aiChecks[mealPlanDayKey(date)];

  factory MealPlanModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return MealPlanModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      title: '${json['title'] ?? ''}',
      purpose: '${json['purpose'] ?? ''}',
      source: '${json['source'] ?? ''}',
      notes: '${json['notes'] ?? ''}',
      aiReview: '${json['aiReview'] ?? json['ai_review'] ?? ''}',
      items: rawItems is List
          ? rawItems
              .map(
                (item) => item is Map<String, dynamic>
                    ? MealPlanItemModel.fromJson(item)
                    : MealPlanItemModel.fromJson(
                        (item as Map).cast<String, dynamic>(),
                      ),
              )
              .toList()
          : const <MealPlanItemModel>[],
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
      updatedAt: DateTime.parse('${json['updatedAt'] ?? json['updated_at']}'),
      aiScore: _nullableDoubleFromJson(json['ai_score'] ?? json['aiScore']),
      aiPotentialScore: _nullableDoubleFromJson(
        json['ai_potential_score'] ?? json['aiPotentialScore'],
      ),
      aiTag: '${json['ai_tag'] ?? json['aiTag'] ?? ''}',
      aiChecks: _checksFromJson(json['ai_checks'] ?? json['aiChecks']),
    );
  }

  static Map<String, MealPlanDayCheck> _checksFromJson(dynamic value) {
    if (value is! Map) return const {};
    final result = <String, MealPlanDayCheck>{};
    value.forEach((key, item) {
      if (item is Map) {
        result['$key'] = MealPlanDayCheck.fromJson(
          item.cast<String, dynamic>(),
        );
      }
    });
    return result;
  }

  static double? _nullableDoubleFromJson(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse('$value');
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'title': title,
      'purpose': purpose,
      'source': source,
      'notes': notes,
      'ai_review': aiReview,
      'items': items.map((item) => item.toJson()).toList(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'ai_score': aiScore,
      'ai_potential_score': aiPotentialScore,
      'ai_tag': aiTag,
      'ai_checks': aiChecks.map((key, value) => MapEntry(key, value.toJson())),
    };
  }
}

class MealPlanItemLogModel {
  const MealPlanItemLogModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.planId,
    required this.itemId,
    required this.logDate,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String planId;
  final String itemId;
  final DateTime logDate;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isFollowed => status == 'followed';

  bool get isSkipped => status == 'skipped';

  factory MealPlanItemLogModel.fromJson(Map<String, dynamic> json) {
    return MealPlanItemLogModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      planId: '${json['planId'] ?? json['plan_id']}',
      itemId: '${json['itemId'] ?? json['item_id']}',
      logDate: DateTime.parse('${json['logDate'] ?? json['log_date']}'),
      status: '${json['status'] ?? ''}',
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
      updatedAt: DateTime.parse('${json['updatedAt'] ?? json['updated_at']}'),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'plan_id': planId,
      'item_id': itemId,
      'log_date':
          '${logDate.year.toString().padLeft(4, '0')}-${logDate.month.toString().padLeft(2, '0')}-${logDate.day.toString().padLeft(2, '0')}',
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
