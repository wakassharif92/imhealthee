import 'package:flutter/material.dart';

class RoutinePlanItemModel {
  const RoutinePlanItemModel({
    required this.id,
    required this.hour,
    required this.minute,
    required this.endHour,
    required this.endMinute,
    required this.activityType,
    required this.title,
    required this.notes,
    required this.reminderEnabled,
  });

  final String id;
  final int hour;
  final int minute;
  final int endHour;
  final int endMinute;
  final String activityType;
  final String title;
  final String notes;
  final bool reminderEnabled;

  TimeOfDay get time => TimeOfDay(hour: hour, minute: minute);
  TimeOfDay get endTime => TimeOfDay(hour: endHour, minute: endMinute);

  factory RoutinePlanItemModel.fromJson(Map<String, dynamic> json) {
    final hour = _intFromJson(json['hour'], fallback: 9);
    final minute = _intFromJson(json['minute']);
    final hasEndTime = json['end_hour'] != null || json['endHour'] != null;
    final fallbackEndHour = (hour + 1) % 24;
    return RoutinePlanItemModel(
      id: '${json['id'] ?? ''}',
      hour: hour,
      minute: minute,
      endHour: hasEndTime
          ? _intFromJson(json['end_hour'] ?? json['endHour'], fallback: fallbackEndHour)
          : fallbackEndHour,
      endMinute: hasEndTime
          ? _intFromJson(json['end_minute'] ?? json['endMinute'])
          : minute,
      activityType: '${json['activity_type'] ?? json['activityType'] ?? ''}',
      title: '${json['title'] ?? ''}',
      notes: '${json['notes'] ?? ''}',
      reminderEnabled:
          json['reminder_enabled'] == true || json['reminderEnabled'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'hour': hour,
      'minute': minute,
      'end_hour': endHour,
      'end_minute': endMinute,
      'activity_type': activityType,
      'title': title,
      'notes': notes,
      'reminder_enabled': reminderEnabled,
    };
  }
}

class RoutinePlanModel {
  const RoutinePlanModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.title,
    required this.mode,
    required this.source,
    required this.context,
    required this.aiSuggestion,
    required this.items,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String title;
  final String mode;
  final String source;
  final String context;
  final String aiSuggestion;
  final List<RoutinePlanItemModel> items;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory RoutinePlanModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return RoutinePlanModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      title: '${json['title'] ?? ''}',
      mode: '${json['mode'] ?? ''}',
      source: '${json['source'] ?? ''}',
      context: '${json['context'] ?? ''}',
      aiSuggestion: '${json['aiSuggestion'] ?? json['ai_suggestion'] ?? ''}',
      items: rawItems is List
          ? rawItems
              .map(
                (item) => item is Map<String, dynamic>
                    ? RoutinePlanItemModel.fromJson(item)
                    : RoutinePlanItemModel.fromJson(
                        (item as Map).cast<String, dynamic>(),
                      ),
              )
              .toList()
          : const <RoutinePlanItemModel>[],
      isActive: json['isActive'] == true || json['is_active'] == true,
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
      updatedAt: DateTime.parse('${json['updatedAt'] ?? json['updated_at']}'),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'title': title,
      'mode': mode,
      'source': source,
      'context': context,
      'ai_suggestion': aiSuggestion,
      'items': items.map((item) => item.toJson()).toList(),
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class RoutineItemLogModel {
  const RoutineItemLogModel({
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

  factory RoutineItemLogModel.fromJson(Map<String, dynamic> json) {
    return RoutineItemLogModel(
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

int _intFromJson(dynamic value, {int fallback = 0}) {
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? fallback;
}
