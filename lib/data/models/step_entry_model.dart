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
      date: DateTime.parse('${json['date']}'),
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
      'date': date.toIso8601String(),
      'steps': steps,
      'distance_km': distanceKm,
      'active_minutes': activeMinutes,
      'calories_burned': caloriesBurned,
    };
  }
}
