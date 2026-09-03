class EmotionCheckInModel {
  const EmotionCheckInModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.emotion,
    required this.intensity,
    required this.reason,
    required this.aiAdvice,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String profileId;
  final String emotion;
  final int intensity;
  final String reason;
  final String aiAdvice;
  final DateTime createdAt;

  factory EmotionCheckInModel.fromJson(Map<String, dynamic> json) {
    return EmotionCheckInModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id']}',
      emotion: '${json['emotion'] ?? ''}',
      intensity: _intFromJson(json['intensity'], fallback: 5),
      reason: '${json['reason'] ?? ''}',
      aiAdvice: '${json['aiAdvice'] ?? json['ai_advice'] ?? ''}',
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'emotion': emotion,
      'intensity': intensity,
      'reason': reason,
      'ai_advice': aiAdvice,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

int _intFromJson(dynamic value, {int fallback = 0}) {
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? fallback;
}
