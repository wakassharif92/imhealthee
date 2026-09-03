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
    };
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
    );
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
