import '../models/account_profile_model.dart';
import '../models/user_model.dart';
import '../providers/user_provider.dart';

class UserRepository {
  UserRepository(this._provider);

  final UserProvider _provider;

  Future<UserModel> getCurrentUser(String userId) {
    return _provider.fetchCurrentUser(userId);
  }

  Future<UserModel?> findUserByEmail(String email) {
    return _provider.findUserByEmail(email);
  }

  Future<UserModel> createUser({
    String? id,
    String? profileId,
    required String accountName,
    required String email,
    bool hasChosenName = true,
    bool hasCompletedOnboarding = true,
  }) {
    return _provider.createUser(
      id: id,
      profileId: profileId,
      accountName: accountName,
      email: email,
      hasChosenName: hasChosenName,
      hasCompletedOnboarding: hasCompletedOnboarding,
    );
  }

  Future<UserModel> upsertUser(UserModel user) {
    return _provider.upsertUser(user);
  }

  Future<UserModel> addProfile({
    required String userId,
    required String name,
    required String relationship,
  }) {
    return _provider.addProfile(
      userId: userId,
      name: name,
      relationship: relationship,
    );
  }

  Future<UserModel> updatePublicStatus({
    required String userId,
    required bool isPublic,
  }) {
    return _provider.updatePublicStatus(userId: userId, isPublic: isPublic);
  }

  Future<UserModel> updateAiConsent({
    required String userId,
    required bool hasAiConsent,
    DateTime? grantedAt,
  }) {
    return _provider.updateAiConsent(
      userId: userId,
      hasAiConsent: hasAiConsent,
      grantedAt: grantedAt,
    );
  }

  Future<UserModel> updateAccountName({
    required String userId,
    required String name,
  }) {
    return _provider.updateAccountName(userId: userId, name: name);
  }

  Future<UserModel> updateOnboardingDetails({
    required String userId,
    required String profileId,
    required String name,
    required double heightCm,
    required double weightKg,
    required String heightDisplayUnit,
    required DateTime dateOfBirth,
    required String country,
    required String gender,
  }) {
    return _provider.updateOnboardingDetails(
      userId: userId,
      profileId: profileId,
      name: name,
      heightCm: heightCm,
      weightKg: weightKg,
      heightDisplayUnit: heightDisplayUnit,
      dateOfBirth: dateOfBirth,
      country: country,
      gender: gender,
    );
  }

  Future<UserModel> updateProfileDetails({
    required String userId,
    required String profileId,
    required String name,
    required double heightCm,
    required double weightKg,
    required String heightDisplayUnit,
    required DateTime dateOfBirth,
    required String country,
    required String gender,
  }) {
    return _provider.updateProfileDetails(
      userId: userId,
      profileId: profileId,
      name: name,
      heightCm: heightCm,
      weightKg: weightKg,
      heightDisplayUnit: heightDisplayUnit,
      dateOfBirth: dateOfBirth,
      country: country,
      gender: gender,
    );
  }

  Future<UserModel> updateNutritionTargetPreferences({
    required String userId,
    required String profileId,
    required NutritionGoal nutritionGoal,
    required ActivityLevel activityLevel,
  }) {
    return _provider.updateNutritionTargetPreferences(
      userId: userId,
      profileId: profileId,
      nutritionGoal: nutritionGoal,
      activityLevel: activityLevel,
    );
  }

  Future<void> deleteAccount(String userId) {
    return _provider.deleteAccount(userId);
  }
}
