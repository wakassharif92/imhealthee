import 'dart:io';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:flutter/services.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/session_service.dart';
import '../../../data/models/user_model.dart';
import '../../../data/providers/social_provider.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../routes/app_routes.dart';

class AuthController extends GetxController {
  final session = Get.find<SessionService>();
  final _userRepository = Get.find<UserRepository>();
  final _socialProvider = Get.find<SocialProvider>();
  final _supabase = Supabase.instance.client;

  final emailController = TextEditingController(text: 'wakas@example.com');
  final passwordController = TextEditingController(text: 'password');
  final nameController = TextEditingController(text: 'Wakas Sharif');
  final isSignup = false.obs;
  final isLoading = false.obs;
  final appleSignInAvailable = false.obs;
  final _isCompletingOAuth = false.obs;

  StreamSubscription<AuthState>? _authSubscription;

  @override
  void onInit() {
    super.onInit();
    _authSubscription = _supabase.auth.onAuthStateChange.listen((
      AuthState data,
    ) async {
      if (data.event != AuthChangeEvent.signedIn ||
          _isCompletingOAuth.value ||
          session.isLoggedIn.value) {
        return;
      }

      final authUser = data.session?.user ?? _supabase.auth.currentUser;
      if (authUser == null) {
        return;
      }

      _isCompletingOAuth.value = true;
      try {
        final localUser = await _syncSupabaseUser(authUser);
        await _finishSignIn(localUser, method: 'oauth_callback');
      } catch (error) {
        Get.snackbar('Sign in', '$error');
      } finally {
        _isCompletingOAuth.value = false;
        isLoading.value = false;
      }
    });
    _primeSocialProviders();
  }

  Future<void> submit() async {
    isLoading.value = true;

    if (isSignup.value) {
      final accountName = nameController.text.trim();
      if (accountName.isEmpty) {
        Get.snackbar('Sign up', 'Enter your name to create the account.');
        isLoading.value = false;
        return;
      }
      final user = await _userRepository.createUser(
        accountName: accountName,
        email: emailController.text,
        hasCompletedOnboarding: false,
      );
      await session.startSession(
        userId: user.id,
        accountName: user.name,
        hasAiConsent: user.hasAiConsent,
      );
      await _upsertSocialUser(user);
    } else {
      final user = await _userRepository.findUserByEmail(emailController.text);
      if (user == null) {
        Get.snackbar('Log in', 'No account found for this email.');
        isLoading.value = false;
        return;
      }
      await session.startSession(
        userId: user.id,
        accountName: user.name,
        hasAiConsent: user.hasAiConsent,
      );
      await _upsertSocialUser(user);
    }

    isLoading.value = false;
    Get.offAllNamed(AppRoutes.selectProfile);
  }

  Future<void> signInWithGoogle() async {
    isLoading.value = true;
    try {
      await _signInWithOAuthUsingWebAuthSession(
        provider: OAuthProvider.google,
        label: 'Google sign in',
      );
    } catch (error) {
      Get.snackbar('Google sign in', '$error');
      isLoading.value = false;
      return;
    }
  }

  Future<void> _signInWithOAuthUsingWebAuthSession({
    required OAuthProvider provider,
    required String label,
  }) async {
    _isCompletingOAuth.value = true;
    try {
      final authUrl = await _supabase.auth.getOAuthSignInUrl(
        provider: provider,
        redirectTo: AppConfig.authCallbackUrl,
      );

      final callbackUrl = await FlutterWebAuth2.authenticate(
        url: authUrl.url,
        callbackUrlScheme: AppConfig.authCallbackScheme,
      );

      await _supabase.auth.getSessionFromUrl(Uri.parse(callbackUrl));
      final localUser = await _syncSupabaseUser(_supabase.auth.currentUser);
      await _finishSignIn(localUser, method: provider.name);
    } on PlatformException catch (error) {
      if (error.code == 'CANCELED' ||
          error.code == 'cancelled' ||
          error.code == 'CANCELLED') {
        Get.snackbar(label, '$label was cancelled.');
        return;
      }
      rethrow;
    } finally {
      _isCompletingOAuth.value = false;
      isLoading.value = false;
    }
  }

  Future<void> signInWithApple() async {
    isLoading.value = true;
    _isCompletingOAuth.value = true;
    try {
      if (Platform.isAndroid) {
        _isCompletingOAuth.value = false;
        await _fallbackToAppleOAuth();
        return;
      }

      final rawNonce = _supabase.auth.generateRawNonce();
      final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );

      final idToken = credential.identityToken;
      if (idToken == null) {
        throw const AuthException('No Apple ID token was returned.');
      }

      final response = await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: idToken,
        nonce: rawNonce,
      );

      final appleName = [
        credential.givenName,
        credential.familyName,
      ].whereType<String>().where((part) => part.trim().isNotEmpty).join(' ');

      if (appleName.isNotEmpty) {
        await _supabase.auth.updateUser(
          UserAttributes(
            data: {
              'full_name': appleName,
              'given_name': credential.givenName,
              'family_name': credential.familyName,
            },
          ),
        );
      }

      final localUser = await _syncSupabaseUser(
        response.user ?? _supabase.auth.currentUser,
        fallbackName: appleName.isEmpty ? null : appleName,
      );
      await _finishSignIn(localUser, method: 'apple_native');
    } on SignInWithAppleAuthorizationException catch (error) {
      _isCompletingOAuth.value = false;
      if (error.code == AuthorizationErrorCode.canceled) {
        Get.snackbar('Apple sign in', 'Apple sign in was cancelled.');
        return;
      }
      await _fallbackToAppleOAuth();
    } on PlatformException {
      _isCompletingOAuth.value = false;
      await _fallbackToAppleOAuth();
    } catch (error) {
      _isCompletingOAuth.value = false;
      Get.snackbar('Apple sign in', '$error');
    } finally {
      _isCompletingOAuth.value = false;
      isLoading.value = false;
    }
  }

  Future<void> _primeSocialProviders() async {
    // Android has no native Sign in with Apple, so it falls back to the web
    // OAuth flow, which needs an Apple client secret configured in Supabase.
    // That secret requires an active Apple Developer Program membership to
    // generate, and ours has lapsed — so on Android the button can only ever
    // produce a "missing OAuth secret" error. Hidden until the membership is
    // renewed and the secret is set. See pending.md.
    if (Platform.isAndroid) {
      appleSignInAvailable.value = false;
      return;
    }
    if (Platform.isIOS || Platform.isMacOS) {
      appleSignInAvailable.value = true;
      return;
    }
    try {
      appleSignInAvailable.value = await SignInWithApple.isAvailable();
    } catch (_) {
      appleSignInAvailable.value = false;
    }
  }

  Future<void> _fallbackToAppleOAuth() async {
    await _signInWithOAuthUsingWebAuthSession(
      provider: OAuthProvider.apple,
      label: 'Apple sign in',
    );
  }

  Future<UserModel> _syncSupabaseUser(
    User? authUser, {
    String? fallbackName,
  }) async {
    if (authUser == null) {
      throw const AuthException('Supabase did not return a signed-in user.');
    }

    final email = authUser.email?.trim() ?? '';
    if (email.isEmpty) {
      throw const AuthException(
          'Signed-in account is missing an email address.');
    }

    final existingUser = await _userRepository.findUserByEmail(email);
    if (existingUser != null) {
      // The locally cached user record's id must match this Supabase Auth
      // session's real id, not just "look like a UUID" — a stale id here
      // (e.g. left over from a local dev sign-up, or a previous Supabase
      // session) silently gets sent as `user_id` on every insert, which
      // every owner-scoped RLS policy (`auth.uid() = user_id`) then rejects.
      if (existingUser.id == authUser.id) {
        return existingUser;
      }
      await _migrateLegacyTextTableData(
        oldUserId: existingUser.id,
        newUserId: authUser.id,
      );
      return _userRepository.upsertUser(
        existingUser.copyWith(
          id: authUser.id,
        ),
      );
    }

    final remoteDirectoryUser =
        await _socialProvider.findDirectoryUserByEmail(email);
    if (remoteDirectoryUser != null) {
      return _userRepository.upsertUser(
        remoteDirectoryUser.copyWith(
          hasChosenName: true,
          hasCompletedOnboarding: remoteDirectoryUser.profiles.every(
            (profile) => profile.hasCompletedDetails,
          ),
        ),
      );
    }

    final metadata = authUser.userMetadata ?? const <String, dynamic>{};
    final accountName =
        (metadata['full_name'] as String?)?.trim().isNotEmpty == true
            ? (metadata['full_name'] as String).trim()
            : (metadata['name'] as String?)?.trim().isNotEmpty == true
                ? (metadata['name'] as String).trim()
                : fallbackName?.trim().isNotEmpty == true
                    ? fallbackName!.trim()
                    : email.split('@').first;

    return _userRepository.createUser(
      id: authUser.id,
      accountName: accountName,
      email: email,
      hasChosenName: false,
      hasCompletedOnboarding: false,
    );
  }

  Future<void> _finishSignIn(UserModel user, {String method = 'unknown'}) async {
    await session.startSession(
      userId: user.id,
      accountName: user.name,
      hasAiConsent: user.hasAiConsent,
    );
    final analytics = Get.find<AnalyticsService>();
    // An opaque account id, never a name or email — it exists so a funnel can
    // follow one person across sessions and devices.
    await analytics.setUserId(user.id);
    await analytics.setUserProperty(
      'profile_count',
      '${user.profiles.length}',
    );
    await analytics.loginCompleted(method);
    await _upsertSocialUser(user);
    Get.offAllNamed(AppRoutes.selectProfile);
  }

  Future<void> _upsertSocialUser(UserModel user) async {
    try {
      await _socialProvider.upsertAppUser(user);
    } catch (_) {
      // Social directory sync should not block login.
    }
  }

  Future<void> _migrateLegacyTextTableData({
    required String oldUserId,
    required String newUserId,
  }) async {
    if (oldUserId.trim().isEmpty || oldUserId == newUserId) {
      return;
    }
    const tables = [
      'food_logs',
      'step_logs',
      'ai_insights',
      'health_medicines',
      'health_medicine_intake_logs',
      'health_vitals',
      'health_vital_reminders',
      'health_appointments',
      'health_records',
      'meal_plans',
      'meal_plan_item_logs',
      'routine_plans',
      'routine_item_logs',
      'reading_books',
      'reading_logs',
      'emotion_check_ins',
    ];
    for (final table in tables) {
      try {
        await _supabase
            .from(table)
            .update({'user_id': newUserId}).eq('user_id', oldUserId);
      } catch (_) {
        // Migration should not block login. Modules can still load fresh data.
      }
    }
  }

  @override
  void onClose() {
    _authSubscription?.cancel();
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    super.onClose();
  }
}
