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
      'hasCompletedDetails': hasCompletedDetails,
    };
  }

  AccountProfileModel copyWith({
    String? name,
    String? relationship,
    double? heightCm,
    double? weightKg,
    String? heightDisplayUnit,
    DateTime? dateOfBirth,
    String? country,
    String? gender,
    bool? hasCompletedDetails,
  }) {
    return AccountProfileModel(
      id: id,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      heightDisplayUnit: heightDisplayUnit ?? this.heightDisplayUnit,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      country: country ?? this.country,
      gender: gender ?? this.gender,
      hasCompletedDetails: hasCompletedDetails ?? this.hasCompletedDetails,
    );
  }
}
