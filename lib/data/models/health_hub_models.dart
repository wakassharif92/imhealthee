import 'package:flutter/material.dart';

class MedicineDoseModel {
  const MedicineDoseModel({
    required this.id,
    required this.label,
    required this.hour,
    required this.minute,
    this.specificDate,
  });

  final String id;
  final String label;
  final int hour;
  final int minute;

  /// Null (the default) means this dose repeats every day at [hour]:[minute]
  /// until the medicine is discontinued — the original behavior. When set,
  /// this dose fires exactly once, at this date and [hour]:[minute], and
  /// never repeats — for one-off or short, non-daily schedules (e.g. an
  /// injection tomorrow, then another one 24 hours after that).
  final DateTime? specificDate;

  bool get isRecurring => specificDate == null;

  TimeOfDay get time => TimeOfDay(hour: hour, minute: minute);

  /// The exact moment this one-time dose should fire. Only meaningful when
  /// [isRecurring] is false.
  DateTime? get scheduledAt {
    final date = specificDate;
    if (date == null) return null;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  factory MedicineDoseModel.fromJson(Map<String, dynamic> json) {
    final specificDate = json['specificDate'] ?? json['specific_date'];
    return MedicineDoseModel(
      id: '${json['id'] ?? ''}',
      label: '${json['label'] ?? ''}',
      hour: _intFromJson(json['hour'], fallback: 9),
      minute: _intFromJson(json['minute']),
      specificDate:
          specificDate == null ? null : DateTime.parse('$specificDate'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'hour': hour,
      'minute': minute,
      if (specificDate != null)
        'specificDate': specificDate!.toIso8601String(),
    };
  }
}

class MedicineReminderModel {
  const MedicineReminderModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.name,
    required this.form,
    required this.dose,
    required this.doses,
    required this.notes,
    required this.createdAt,
    this.imageUrls = const [],
    this.discontinuedAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String name;
  final String form;
  final String dose;
  final List<MedicineDoseModel> doses;
  final String notes;
  final DateTime createdAt;
  final List<String> imageUrls;
  final DateTime? discontinuedAt;

  bool get isDiscontinued => discontinuedAt != null;

  /// Whether this medicine still has doses scheduled on [day]. A medicine
  /// stays active through the calendar day it was discontinued on, then
  /// stops being scheduled from the next day onward.
  bool isActiveOn(DateTime day) {
    final cutoff = discontinuedAt;
    if (cutoff == null) {
      return true;
    }
    final cutoffDay = DateTime(cutoff.year, cutoff.month, cutoff.day);
    final targetDay = DateTime(day.year, day.month, day.day);
    return !targetDay.isAfter(cutoffDay);
  }

  factory MedicineReminderModel.fromJson(Map<String, dynamic> json) {
    final rawDoses = json['doses'];
    final parsedDoses = rawDoses is List
        ? rawDoses
            .map(
              (item) => item is Map<String, dynamic>
                  ? MedicineDoseModel.fromJson(item)
                  : MedicineDoseModel.fromJson(
                      (item as Map).cast<String, dynamic>(),
                    ),
            )
            .toList()
        : const <MedicineDoseModel>[];

    // Older rows (pre-multi-dose) only ever had a single reminder time.
    // Synthesize one dose from it so they keep rendering correctly.
    final doses = parsedDoses.isNotEmpty
        ? parsedDoses
        : [
            MedicineDoseModel(
              id: 'legacy',
              label: 'Reminder',
              hour: _intFromJson(
                json['reminderHour'] ?? json['reminder_hour'],
                fallback: 9,
              ),
              minute: _intFromJson(
                json['reminderMinute'] ?? json['reminder_minute'],
              ),
            ),
          ];

    final discontinuedAt = json['discontinuedAt'] ?? json['discontinued_at'];

    return MedicineReminderModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      name: '${json['name'] ?? ''}',
      form: '${json['form'] ?? ''}',
      dose: '${json['dose'] ?? ''}',
      doses: doses,
      notes: '${json['notes'] ?? ''}',
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
      imageUrls: _stringListFromJson(json['imageUrls'] ?? json['image_urls']),
      discontinuedAt:
          discontinuedAt == null ? null : DateTime.parse('$discontinuedAt'),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'name': name,
      'form': form,
      'dose': dose,
      'doses': doses.map((item) => item.toJson()).toList(),
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'image_urls': imageUrls,
      'discontinued_at': discontinuedAt?.toIso8601String(),
    };
  }

}

class MedicineIntakeLogModel {
  const MedicineIntakeLogModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.medicineId,
    required this.doseId,
    required this.logDate,
    required this.status,
    this.takenAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String medicineId;
  final String doseId;
  final DateTime logDate;
  final String status;
  final DateTime? takenAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isTaken => status == 'taken';

  factory MedicineIntakeLogModel.fromJson(Map<String, dynamic> json) {
    final takenAt = json['takenAt'] ?? json['taken_at'];
    return MedicineIntakeLogModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      medicineId: '${json['medicineId'] ?? json['medicine_id']}',
      doseId: '${json['doseId'] ?? json['dose_id']}',
      logDate: DateTime.parse('${json['logDate'] ?? json['log_date']}'),
      status: '${json['status'] ?? 'pending'}',
      takenAt: takenAt == null ? null : DateTime.parse('$takenAt'),
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
      updatedAt: DateTime.parse('${json['updatedAt'] ?? json['updated_at']}'),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'medicine_id': medicineId,
      'dose_id': doseId,
      'log_date':
          '${logDate.year.toString().padLeft(4, '0')}-${logDate.month.toString().padLeft(2, '0')}-${logDate.day.toString().padLeft(2, '0')}',
      'status': status,
      'taken_at': takenAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

int _intFromJson(dynamic value, {int fallback = 0}) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse('$value') ?? fallback;
}

List<String> _stringListFromJson(dynamic value) {
  if (value is List) {
    return value
        .map((item) => '$item'.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  return const [];
}

class VitalReadingModel {
  const VitalReadingModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.type,
    required this.value,
    required this.secondValue,
    required this.notes,
    required this.loggedAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String type;
  final String value;
  final String secondValue;
  final String notes;
  final DateTime loggedAt;

  factory VitalReadingModel.fromJson(Map<String, dynamic> json) {
    return VitalReadingModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      type: '${json['type'] ?? ''}',
      value: '${json['value'] ?? ''}',
      secondValue: '${json['secondValue'] ?? json['second_value'] ?? ''}',
      notes: '${json['notes'] ?? ''}',
      loggedAt: DateTime.parse('${json['loggedAt'] ?? json['logged_at']}'),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'type': type,
      'value': value,
      'second_value': secondValue,
      'notes': notes,
      'logged_at': loggedAt.toIso8601String(),
    };
  }
}

class VitalReminderTimeModel {
  const VitalReminderTimeModel({
    required this.id,
    required this.label,
    required this.hour,
    required this.minute,
  });

  final String id;
  final String label;
  final int hour;
  final int minute;

  TimeOfDay get time => TimeOfDay(hour: hour, minute: minute);

  factory VitalReminderTimeModel.fromJson(Map<String, dynamic> json) {
    return VitalReminderTimeModel(
      id: '${json['id'] ?? ''}',
      label: '${json['label'] ?? ''}',
      hour: _intFromJson(json['hour'], fallback: 9),
      minute: _intFromJson(json['minute']),
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'label': label, 'hour': hour, 'minute': minute};
  }
}

class VitalReminderModel {
  const VitalReminderModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.type,
    required this.days,
    required this.times,
    required this.notes,
    required this.createdAt,
    this.discontinuedAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String type;

  /// ISO weekdays (1 = Monday ... 7 = Sunday) this reminder fires on. Empty
  /// means every day — matches the existing `days` convention already used
  /// by `MealPlanItemModel`/`RoutinePlanItemModel`.
  final List<int> days;

  final List<VitalReminderTimeModel> times;
  final String notes;
  final DateTime createdAt;
  final DateTime? discontinuedAt;

  bool get isDiscontinued => discontinuedAt != null;

  bool get repeatsEveryDay => days.isEmpty;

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

  factory VitalReminderModel.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'];
    final days = rawDays is List
        ? rawDays.map((item) => _intFromJson(item)).toList()
        : const <int>[];

    final rawTimes = json['times'];
    final times = rawTimes is List
        ? rawTimes
            .map(
              (item) => item is Map<String, dynamic>
                  ? VitalReminderTimeModel.fromJson(item)
                  : VitalReminderTimeModel.fromJson(
                      (item as Map).cast<String, dynamic>(),
                    ),
            )
            .toList()
        : const <VitalReminderTimeModel>[];

    final discontinuedAt = json['discontinuedAt'] ?? json['discontinued_at'];

    return VitalReminderModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      type: '${json['type'] ?? ''}',
      days: days,
      times: times,
      notes: '${json['notes'] ?? ''}',
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
      discontinuedAt:
          discontinuedAt == null ? null : DateTime.parse('$discontinuedAt'),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'type': type,
      'days': days,
      'times': times.map((item) => item.toJson()).toList(),
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'discontinued_at': discontinuedAt?.toIso8601String(),
    };
  }
}

class DoctorAppointmentModel {
  const DoctorAppointmentModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.doctorName,
    required this.reason,
    required this.notes,
    required this.appointmentAt,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String doctorName;
  final String reason;
  final String notes;
  final DateTime appointmentAt;
  final DateTime createdAt;

  factory DoctorAppointmentModel.fromJson(Map<String, dynamic> json) {
    return DoctorAppointmentModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      doctorName: '${json['doctorName'] ?? json['doctor_name'] ?? ''}',
      reason: '${json['reason'] ?? ''}',
      notes: '${json['notes'] ?? ''}',
      appointmentAt:
          DateTime.parse('${json['appointmentAt'] ?? json['appointment_at']}'),
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'doctor_name': doctorName,
      'reason': reason,
      'notes': notes,
      'appointment_at': appointmentAt.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class HealthRecordNoteModel {
  const HealthRecordNoteModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.attachmentUrls = const [],
  });

  final String id;
  final String userId;
  final String profileId;
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final List<String> attachmentUrls;

  factory HealthRecordNoteModel.fromJson(Map<String, dynamic> json) {
    return HealthRecordNoteModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      type: '${json['type'] ?? ''}',
      title: '${json['title'] ?? ''}',
      body: '${json['body'] ?? ''}',
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
      attachmentUrls: _stringListFromJson(
        json['attachmentUrls'] ?? json['attachment_urls'],
      ),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'type': type,
      'title': title,
      'body': body,
      'created_at': createdAt.toIso8601String(),
      'attachment_urls': attachmentUrls,
    };
  }
}
