import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SessionService extends GetxService {
  SessionService(this._prefs) {
    _restore();
  }

  final SharedPreferences _prefs;

  static const _loggedInKey = 'session_logged_in_v1';
  static const _userIdKey = 'session_user_id_v1';
  static const _accountNameKey = 'session_account_name_v1';
  static const _activeProfileIdKey = 'session_active_profile_id_v1';
  static const _activeProfileNameKey = 'session_active_profile_name_v1';
  static const _welcomeSeenKey = 'welcome_seen_v1';

  final isLoggedIn = false.obs;
  final userId = ''.obs;
  final accountName = ''.obs;
  final activeProfileId = RxnString();
  final activeProfileName = RxnString();
  final hasSeenWelcome = false.obs;
  final hasGrantedAiConsent = false.obs;
  bool hasShownOfferThisLaunch = false;

  bool get hasActiveProfile =>
      activeProfileId.value != null && activeProfileId.value!.isNotEmpty;

  void _restore() {
    isLoggedIn.value = _prefs.getBool(_loggedInKey) ?? false;
    userId.value = _prefs.getString(_userIdKey) ?? '';
    accountName.value = _prefs.getString(_accountNameKey) ?? '';
    activeProfileId.value = _prefs.getString(_activeProfileIdKey);
    activeProfileName.value = _prefs.getString(_activeProfileNameKey);
    hasSeenWelcome.value = _prefs.getBool(_welcomeSeenKey) ?? false;
    hasGrantedAiConsent.value = _loadAiConsent(userId.value);
  }

  Future<void> markWelcomeSeen() async {
    hasSeenWelcome.value = true;
    await _prefs.setBool(_welcomeSeenKey, true);
  }

  Future<void> startSession({
    required String userId,
    required String accountName,
    bool? hasAiConsent,
  }) async {
    isLoggedIn.value = true;
    this.userId.value = userId;
    this.accountName.value = accountName;
    activeProfileId.value = null;
    activeProfileName.value = null;
    hasGrantedAiConsent.value = hasAiConsent ?? _loadAiConsent(userId);

    await _prefs.setBool(_loggedInKey, true);
    await _prefs.setString(_userIdKey, userId);
    await _prefs.setString(_accountNameKey, accountName);
    await _prefs.remove(_activeProfileIdKey);
    await _prefs.remove(_activeProfileNameKey);
  }

  Future<void> updateAccountName(String value) async {
    accountName.value = value;
    await _prefs.setString(_accountNameKey, value);
  }

  Future<void> grantAiConsent() async {
    if (userId.value.isEmpty) {
      return;
    }
    hasGrantedAiConsent.value = true;
    await _prefs.setBool(_aiConsentKey(userId.value), true);
  }

  Future<void> selectProfile({
    required String profileId,
    required String profileName,
  }) async {
    activeProfileId.value = profileId;
    activeProfileName.value = profileName;
    await _prefs.setString(_activeProfileIdKey, profileId);
    await _prefs.setString(_activeProfileNameKey, profileName);
  }

  Future<void> clearSelectedProfile() async {
    activeProfileId.value = null;
    activeProfileName.value = null;
    await _prefs.remove(_activeProfileIdKey);
    await _prefs.remove(_activeProfileNameKey);
  }

  Future<void> logout() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {
      // Keep local logout resilient even if Supabase has no active session.
    }
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // The Google SDK may not be initialized in every auth flow.
    }
    isLoggedIn.value = false;
    userId.value = '';
    accountName.value = '';
    activeProfileId.value = null;
    activeProfileName.value = null;
    hasGrantedAiConsent.value = false;
    hasShownOfferThisLaunch = false;
    await _prefs.remove(_loggedInKey);
    await _prefs.remove(_userIdKey);
    await _prefs.remove(_accountNameKey);
    await _prefs.remove(_activeProfileIdKey);
    await _prefs.remove(_activeProfileNameKey);
  }

  void markOfferShown() {
    hasShownOfferThisLaunch = true;
  }

  bool _loadAiConsent(String currentUserId) {
    if (currentUserId.isEmpty) {
      return false;
    }
    return _prefs.getBool(_aiConsentKey(currentUserId)) ?? false;
  }

  String _aiConsentKey(String currentUserId) {
    return 'ai_consent_v1_$currentUserId';
  }
}
