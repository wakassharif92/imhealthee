import 'account_profile_model.dart';

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.isPublic,
    required this.profiles,
    this.hasChosenName = true,
    this.heightCm,
    this.heightDisplayUnit = 'cm',
    this.dateOfBirth,
    this.country,
    this.gender,
    this.hasCompletedOnboarding = true,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String email;
  final bool isPublic;
  final List<AccountProfileModel> profiles;
  final bool hasChosenName;
  final double? heightCm;
  final String heightDisplayUnit;
  final DateTime? dateOfBirth;
  final String? country;
  final String? gender;
  final bool hasCompletedOnboarding;
  final String? avatarUrl;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final profileJson = json['profiles'] as List<dynamic>? ?? const [];
    return UserModel(
      id: '${json['id'] ?? json['app_user_id']}',
      name: '${json['name']}',
      email: '${json['email']}',
      isPublic: json['isPublic'] as bool? ?? false,
      hasChosenName: json['hasChosenName'] as bool? ?? true,
      heightCm: ((json['heightCm'] ?? json['height_cm']) as num?)?.toDouble(),
      heightDisplayUnit:
          (json['heightDisplayUnit'] ?? json['height_display_unit']) as String? ??
              'cm',
      dateOfBirth: (json['dateOfBirth'] ?? json['date_of_birth']) == null
          ? null
          : DateTime.parse('${json['dateOfBirth'] ?? json['date_of_birth']}'),
      country: (json['country'] as String?)?.trim(),
      gender: (json['gender'] as String?)?.trim(),
      hasCompletedOnboarding:
          json['hasCompletedOnboarding'] as bool? ?? true,
      profiles: profileJson
          .map(
            (profile) =>
                AccountProfileModel.fromJson(profile as Map<String, dynamic>),
          )
          .toList(),
      avatarUrl: json['avatarUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'isPublic': isPublic,
      'hasChosenName': hasChosenName,
      'heightCm': heightCm,
      'heightDisplayUnit': heightDisplayUnit,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'country': country,
      'gender': gender,
      'hasCompletedOnboarding': hasCompletedOnboarding,
      'profiles': profiles.map((profile) => profile.toJson()).toList(),
      'avatarUrl': avatarUrl,
    };
  }

  UserModel copyWith({
    String? name,
    bool? isPublic,
    List<AccountProfileModel>? profiles,
    bool? hasChosenName,
    double? heightCm,
    String? heightDisplayUnit,
    DateTime? dateOfBirth,
    String? country,
    String? gender,
    bool? hasCompletedOnboarding,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email,
      isPublic: isPublic ?? this.isPublic,
      profiles: profiles ?? this.profiles,
      hasChosenName: hasChosenName ?? this.hasChosenName,
      heightCm: heightCm ?? this.heightCm,
      heightDisplayUnit: heightDisplayUnit ?? this.heightDisplayUnit,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      country: country ?? this.country,
      gender: gender ?? this.gender,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      avatarUrl: avatarUrl,
    );
  }
}
