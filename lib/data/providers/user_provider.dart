import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/uuid_utils.dart';
import '../models/account_profile_model.dart';
import '../models/user_model.dart';

class UserProvider {
  UserProvider(this._prefs) {
    _users = _loadUsers();
  }

  final SharedPreferences _prefs;
  static const _usersKey = 'users_v1';

  SharedPreferences get prefs => _prefs;

  late List<UserModel> _users;

  List<UserModel> _loadUsers() {
    final raw = _prefs.getString(_usersKey);
    if (raw == null || raw.isEmpty) {
      final seeded = <UserModel>[
        const UserModel(
          id: AppConstants.currentUserId,
          name: AppConstants.currentUserName,
          email: 'wakas@example.com',
          isPublic: false,
          hasChosenName: true,
          profiles: [
            AccountProfileModel(
              id: AppConstants.currentProfileId,
              name: AppConstants.currentUserName,
              relationship: 'Self',
              hasCompletedDetails: true,
            ),
            AccountProfileModel(
              id: 'demo-profile-kid',
              name: 'Ayaan',
              relationship: 'Child',
              hasCompletedDetails: true,
            ),
          ],
        ),
        const UserModel(
          id: 'user-2',
          name: 'Amina Khan',
          email: 'amina@example.com',
          isPublic: true,
          hasChosenName: true,
          profiles: [
            AccountProfileModel(
              id: 'user-2-self',
              name: 'Amina Khan',
              relationship: 'Self',
              hasCompletedDetails: true,
            ),
          ],
        ),
        const UserModel(
          id: 'user-3',
          name: 'Bilal Ahmed',
          email: 'bilal@example.com',
          isPublic: true,
          hasChosenName: true,
          profiles: [
            AccountProfileModel(
              id: 'user-3-self',
              name: 'Bilal Ahmed',
              relationship: 'Self',
              hasCompletedDetails: true,
            ),
          ],
        ),
      ];
      _persistUsers(seeded);
      return seeded;
    }

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => UserModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _persistUsers(List<UserModel> users) async {
    _users = users;
    await _prefs.setString(
      _usersKey,
      jsonEncode(users.map((user) => user.toJson()).toList()),
    );
  }

  Future<UserModel> fetchCurrentUser(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return _users.firstWhere((user) => user.id == userId);
  }

  Future<UserModel?> findUserByEmail(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final normalized = email.trim().toLowerCase();
    for (final user in _users) {
      if (user.email.toLowerCase() == normalized) {
        return user;
      }
    }
    return null;
  }

  Future<UserModel> createUser({
    String? id,
    String? profileId,
    required String accountName,
    required String email,
    bool hasChosenName = true,
    bool hasCompletedOnboarding = true,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    final user = UserModel(
      id: id ?? UuidUtils.v4(),
      name: accountName,
      email: email.trim(),
      isPublic: false,
      hasChosenName: hasChosenName,
      hasCompletedOnboarding: hasCompletedOnboarding,
      profiles: [
        AccountProfileModel(
          id: profileId ?? UuidUtils.v4(),
          name: accountName.trim(),
          relationship: 'Self',
          hasCompletedDetails: hasCompletedOnboarding,
        ),
      ],
    );
    await _persistUsers([..._users, user]);
    return user;
  }

  Future<UserModel> upsertUser(UserModel user) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final existingIndex = _users.indexWhere(
      (existing) =>
          existing.id == user.id ||
          existing.email.toLowerCase() == user.email.toLowerCase(),
    );
    if (existingIndex == -1) {
      await _persistUsers([..._users, user]);
      return user;
    }

    final updatedUsers = [..._users];
    updatedUsers[existingIndex] = user;
    await _persistUsers(updatedUsers);
    return user;
  }

  Future<UserModel> addProfile({
    required String userId,
    required String name,
    required String relationship,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    final updatedUsers = _users.map((user) {
      if (user.id != userId) return user;
      final profiles = [
        ...user.profiles,
        AccountProfileModel(
          id: UuidUtils.v4(),
          name: name.trim(),
          relationship: relationship.trim().isEmpty ? 'Profile' : relationship,
          hasCompletedDetails: false,
        ),
      ];
      return user.copyWith(profiles: profiles);
    }).toList();
    await _persistUsers(updatedUsers);
    return updatedUsers.firstWhere((user) => user.id == userId);
  }

  Future<UserModel> updatePublicStatus({
    required String userId,
    required bool isPublic,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final updatedUsers = _users.map((user) {
      if (user.id != userId) return user;
      return user.copyWith(isPublic: isPublic);
    }).toList();
    await _persistUsers(updatedUsers);
    return updatedUsers.firstWhere((user) => user.id == userId);
  }

  Future<UserModel> updateAiConsent({
    required String userId,
    required bool hasAiConsent,
    DateTime? grantedAt,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final updatedUsers = _users.map((user) {
      if (user.id != userId) return user;
      return user.copyWith(
        hasAiConsent: hasAiConsent,
        aiConsentGrantedAt: hasAiConsent ? (grantedAt ?? DateTime.now()) : null,
      );
    }).toList();
    await _persistUsers(updatedUsers);
    return updatedUsers.firstWhere((user) => user.id == userId);
  }

  Future<UserModel> updateAccountName({
    required String userId,
    required String name,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    final trimmedName = name.trim();
    final updatedUsers = _users.map((user) {
      if (user.id != userId) {
        return user;
      }

      final updatedProfiles = user.profiles.map((profile) {
        if (profile.relationship.toLowerCase() != 'self') {
          return profile;
        }
        return profile.copyWith(name: trimmedName);
      }).toList();

      return user.copyWith(
        name: trimmedName,
        profiles: updatedProfiles,
        hasChosenName: true,
      );
    }).toList();

    await _persistUsers(updatedUsers);
    return updatedUsers.firstWhere((user) => user.id == userId);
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
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final trimmedName = name.trim();

    final updatedUsers = _users.map((user) {
      if (user.id != userId) {
        return user;
      }

      final updatedProfiles = user.profiles.map((profile) {
        if (profile.id != profileId) {
          return profile;
        }
        return profile.copyWith(
          name: trimmedName,
          heightCm: heightCm,
          weightKg: weightKg,
          heightDisplayUnit: heightDisplayUnit,
          dateOfBirth: DateTime(
            dateOfBirth.year,
            dateOfBirth.month,
            dateOfBirth.day,
          ),
          country: country.trim(),
          gender: gender.trim(),
          hasCompletedDetails: true,
        );
      }).toList();

      return user.copyWith(
        profiles: updatedProfiles,
        hasChosenName: true,
        hasCompletedOnboarding: true,
      );
    }).toList();

    await _persistUsers(updatedUsers);
    return updatedUsers.firstWhere((user) => user.id == userId);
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
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final trimmedName = name.trim();
    final trimmedCountry = country.trim();
    final normalizedGender = gender.trim();

    final updatedUsers = _users.map((user) {
      if (user.id != userId) {
        return user;
      }

      final updatedProfiles = user.profiles.map((profile) {
        if (profile.id != profileId) {
          return profile;
        }
        return profile.copyWith(
          name: trimmedName,
          heightCm: heightCm,
          weightKg: weightKg,
          heightDisplayUnit: heightDisplayUnit,
          dateOfBirth: DateTime(
            dateOfBirth.year,
            dateOfBirth.month,
            dateOfBirth.day,
          ),
          country: trimmedCountry,
          gender: normalizedGender,
          hasCompletedDetails: true,
        );
      }).toList();

      return user.copyWith(
        profiles: updatedProfiles,
        hasChosenName: true,
        hasCompletedOnboarding: true,
      );
    }).toList();

    await _persistUsers(updatedUsers);
    return updatedUsers.firstWhere((user) => user.id == userId);
  }

  Future<UserModel> updateNutritionTargetPreferences({
    required String userId,
    required String profileId,
    required NutritionGoal nutritionGoal,
    required ActivityLevel activityLevel,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final updatedUsers = _users.map((user) {
      if (user.id != userId) {
        return user;
      }

      final updatedProfiles = user.profiles.map((profile) {
        if (profile.id != profileId) {
          return profile;
        }
        return profile.copyWith(
          nutritionGoal: nutritionGoal,
          activityLevel: activityLevel,
        );
      }).toList();

      return user.copyWith(profiles: updatedProfiles);
    }).toList();

    await _persistUsers(updatedUsers);
    return updatedUsers.firstWhere((user) => user.id == userId);
  }

  Future<void> deleteAccount(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    final updatedUsers = _users.where((user) => user.id != userId).toList();
    await _persistUsers(updatedUsers);
  }
}
