class AnalysisModel {
  const AnalysisModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.type,
    required this.sourceType,
    required this.title,
    required this.contextSummary,
    required this.result,
    required this.createdAt,
    this.relatedDate,
    this.details,
  });

  final String id;
  final String userId;
  final String profileId;
  final String type;
  final String sourceType;
  final String title;
  final String contextSummary;
  final String result;
  final DateTime createdAt;
  final DateTime? relatedDate;
  final AIInsightDetails? details;

  factory AnalysisModel.fromJson(Map<String, dynamic> json) {
    final relatedDate = json['relatedDate'] ?? json['related_date'];
    final rawDetails = json['details'];
    return AnalysisModel(
      id: '${json['id']}',
      userId: '${json['userId'] ?? json['user_id']}',
      profileId: '${json['profileId'] ?? json['profile_id'] ?? ''}',
      type: '${json['type']}',
      sourceType: '${json['sourceType'] ?? json['source_type'] ?? ''}',
      title: '${json['title'] ?? ''}',
      contextSummary:
          '${json['contextSummary'] ?? json['context_summary'] ?? ''}',
      result: '${json['result'] ?? ''}',
      createdAt: DateTime.parse('${json['createdAt'] ?? json['created_at']}'),
      relatedDate: relatedDate == null ? null : DateTime.parse('$relatedDate'),
      details: rawDetails is Map<String, dynamic>
          ? AIInsightDetails.fromJson(rawDetails)
          : rawDetails is Map
              ? AIInsightDetails.fromJson(rawDetails.cast<String, dynamic>())
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'profileId': profileId,
      'type': type,
      'sourceType': sourceType,
      'title': title,
      'contextSummary': contextSummary,
      'result': result,
      'createdAt': createdAt.toIso8601String(),
      'relatedDate': relatedDate?.toIso8601String(),
      'details': details?.toJson(),
    };
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'type': type,
      'source_type': sourceType,
      'title': title,
      'context_summary': contextSummary,
      'result': result,
      'created_at': createdAt.toIso8601String(),
      'related_date': relatedDate?.toIso8601String(),
      'details': details?.toJson(),
    };
  }
}

class AIInsightDetails {
  const AIInsightDetails({
    required this.healthLabel,
    required this.healthyOrNotReason,
    required this.suggestion,
    required this.estimatedCalories,
    this.estimatedProtein = '',
    this.estimatedCarbs = '',
    this.estimatedFat = '',
    required this.atomAiSays,
    this.nutritionTargets,
    this.nutritionActuals,
  });

  final String healthLabel;
  final String healthyOrNotReason;
  final String suggestion;
  final String estimatedCalories;
  final String estimatedProtein;
  final String estimatedCarbs;
  final String estimatedFat;
  final String atomAiSays;
  final Map<String, dynamic>? nutritionTargets;
  final Map<String, dynamic>? nutritionActuals;

  factory AIInsightDetails.fromJson(Map<String, dynamic> json) {
    return AIInsightDetails(
      healthLabel:
          '${json['health_label'] ?? json['healthLabel'] ?? ''}'.trim(),
      healthyOrNotReason:
          '${json['healthy_or_not_reason'] ?? json['healthyOrNotReason'] ?? ''}'
              .trim(),
      suggestion: '${json['suggestion'] ?? ''}'.trim(),
      estimatedCalories:
          '${json['estimated_calories'] ?? json['estimatedCalories'] ?? ''}'
              .trim(),
      estimatedProtein:
          '${json['estimated_protein'] ?? json['estimatedProtein'] ?? ''}'
              .trim(),
      estimatedCarbs:
          '${json['estimated_carbs'] ?? json['estimatedCarbs'] ?? ''}'.trim(),
      estimatedFat:
          '${json['estimated_fat'] ?? json['estimatedFat'] ?? ''}'.trim(),
      atomAiSays: '${json['atom_ai_says'] ?? json['atomAiSays'] ?? ''}'.trim(),
      nutritionTargets: _mapFromJson(
        json['nutrition_targets'] ?? json['nutritionTargets'],
      ),
      nutritionActuals: _mapFromJson(
        json['nutrition_actuals'] ?? json['nutritionActuals'],
      ),
    );
  }

  AIInsightDetails copyWith({
    Map<String, dynamic>? nutritionTargets,
    Map<String, dynamic>? nutritionActuals,
  }) {
    return AIInsightDetails(
      healthLabel: healthLabel,
      healthyOrNotReason: healthyOrNotReason,
      suggestion: suggestion,
      estimatedCalories: estimatedCalories,
      estimatedProtein: estimatedProtein,
      estimatedCarbs: estimatedCarbs,
      estimatedFat: estimatedFat,
      atomAiSays: atomAiSays,
      nutritionTargets: nutritionTargets ?? this.nutritionTargets,
      nutritionActuals: nutritionActuals ?? this.nutritionActuals,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'health_label': healthLabel,
      'healthy_or_not_reason': healthyOrNotReason,
      'suggestion': suggestion,
      'estimated_calories': estimatedCalories,
      if (estimatedProtein.isNotEmpty) 'estimated_protein': estimatedProtein,
      if (estimatedCarbs.isNotEmpty) 'estimated_carbs': estimatedCarbs,
      if (estimatedFat.isNotEmpty) 'estimated_fat': estimatedFat,
      'atom_ai_says': atomAiSays,
      if (nutritionTargets != null) 'nutrition_targets': nutritionTargets,
      if (nutritionActuals != null) 'nutrition_actuals': nutritionActuals,
    };
  }

  static Map<String, dynamic>? _mapFromJson(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return value.cast<String, dynamic>();
    }
    return null;
  }
}
