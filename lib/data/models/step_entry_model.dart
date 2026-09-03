class StepEntryModel {
  const StepEntryModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.date,
    required this.steps,
    required this.distanceKm,
    required this.activeMinutes,
    required this.caloriesBurned,
  });

  final String id;
  final String userId;
  final String profileId;
  final DateTime date;
  final int steps;
  final double distanceKm;
  final int activeMinutes;
  final int caloriesBurned;

  factory StepEntryModel.fromJson(Map<String, dynamic> json) {
    final distanceValue = json['distanceKm'] ?? json['distance_km'];
    final activeValue = json['activeMinutes'] ?? json['active_minutes'];
    final caloriesValue = json['caloriesBurned'] ?? json['calories_burned'];
    return StepEntryModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id'] ?? ''}',
      // The DB column is timestamptz, so Postgres always returns this with
      // an explicit UTC offset. Every caller buckets steps by calendar day
      // using .year/.month/.day, so normalize to local time here once
      // rather than at each call site.
      date: DateTime.parse('${json['date']}').toLocal(),
      steps: (json['steps'] as num?)?.toInt() ?? 0,
      distanceKm: (distanceValue as num?)?.toDouble() ?? 0,
      activeMinutes: (activeValue as num?)?.toInt() ?? 0,
      caloriesBurned: (caloriesValue as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      // Send an explicit UTC instant — a naive local-time string sent to a
      // timestamptz column gets reinterpreted by Postgres as UTC, silently
      // shifting the stored moment for anyone not in UTC+0.
      'date': date.toUtc().toIso8601String(),
      'steps': steps,
      'distance_km': distanceKm,
      'active_minutes': activeMinutes,
      'calories_burned': caloriesBurned,
    };
  }
}
