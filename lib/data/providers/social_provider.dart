import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/connection_model.dart';
import '../models/sharing_preferences_model.dart';
import '../models/user_model.dart';

class SocialProvider {
  SocialProvider({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<void> upsertAppUser(UserModel user) async {
    try {
      final selfProfile = user.profiles.cast<dynamic>().firstWhere(
            (profile) => profile.relationship.toLowerCase() == 'self',
            orElse: () => user.profiles.isNotEmpty ? user.profiles.first : null,
          );
      await _client.from(AppConfig.appUsersTable).upsert({
        'app_user_id': user.id,
        'email': user.email.trim().toLowerCase(),
        'name': user.name.trim(),
        'has_ai_consent': user.hasAiConsent,
        'ai_consent_granted_at': user.aiConsentGrantedAt?.toIso8601String(),
        'height_cm': selfProfile?.heightCm ?? user.heightCm,
        'weight_kg': selfProfile?.weightKg ?? user.weightKg,
        'height_display_unit':
            selfProfile?.heightDisplayUnit ?? user.heightDisplayUnit,
        'date_of_birth': selfProfile?.dateOfBirth?.toIso8601String() ??
            user.dateOfBirth?.toIso8601String(),
        'country': selfProfile?.country ?? user.country,
        'gender': selfProfile?.gender ?? user.gender,
        'profiles': user.profiles.map((profile) => profile.toJson()).toList(),
      }, onConflict: 'email');
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on SocketException {
      throw Exception(_networkErrorMessage());
    } catch (error) {
      throw Exception(_formatUnexpectedError(error));
    }
  }

  Future<List<UserModel>> searchUsersByEmail({
    required String query,
    required String currentEmail,
  }) async {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return const <UserModel>[];
    }

    try {
      final response = await _client
          .from(AppConfig.appUsersTable)
          .select()
          .ilike('email', '%$normalized%')
          .neq('email', currentEmail.trim().toLowerCase())
          .order('email');

      return (response as List<dynamic>)
          .map((item) => _userFromDirectory(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on SocketException {
      throw Exception(_networkErrorMessage());
    } catch (error) {
      throw Exception(_formatUnexpectedError(error));
    }
  }

  Future<UserModel?> findDirectoryUserByEmail(String email) async {
    try {
      final response = await _client
          .from(AppConfig.appUsersTable)
          .select()
          .eq('email', email.trim().toLowerCase())
          .maybeSingle();
      if (response == null) {
        return null;
      }
      return _userFromDirectory(response);
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on SocketException {
      throw Exception(_networkErrorMessage());
    } catch (error) {
      throw Exception(_formatUnexpectedError(error));
    }
  }

  Future<List<UserModel>> getDirectoryUsersByEmails(List<String> emails) async {
    if (emails.isEmpty) {
      return const <UserModel>[];
    }
    try {
      final response =
          await _client.from(AppConfig.appUsersTable).select().inFilter(
                'email',
                emails.map((email) => email.trim().toLowerCase()).toList(),
              );
      return (response as List<dynamic>)
          .map((item) => _userFromDirectory(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on SocketException {
      throw Exception(_networkErrorMessage());
    } catch (error) {
      throw Exception(_formatUnexpectedError(error));
    }
  }

  Future<List<ConnectionModel>> fetchConnections(String currentEmail) async {
    try {
      final response = await _client
          .from(AppConfig.socialConnectionsTable)
          .select()
          .or(
            'sender_email.eq.${currentEmail.trim().toLowerCase()},recipient_email.eq.${currentEmail.trim().toLowerCase()}',
          )
          .order('created_at', ascending: false);

      return (response as List<dynamic>)
          .map((item) => ConnectionModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on SocketException {
      throw Exception(_networkErrorMessage());
    } catch (error) {
      throw Exception(_formatUnexpectedError(error));
    }
  }

  Future<void> sendInvitation({
    required String senderEmail,
    required String senderName,
    required String recipientEmail,
    required String recipientName,
  }) async {
    final normalizedSender = senderEmail.trim().toLowerCase();
    final normalizedRecipient = recipientEmail.trim().toLowerCase();

    if (normalizedSender == normalizedRecipient) {
      throw Exception('You cannot invite yourself.');
    }

    try {
      final existing =
          await _client.from(AppConfig.socialConnectionsTable).select().or(
                'and(sender_email.eq.$normalizedSender,recipient_email.eq.$normalizedRecipient),and(sender_email.eq.$normalizedRecipient,recipient_email.eq.$normalizedSender)',
              );

      if ((existing as List<dynamic>).isNotEmpty) {
        throw Exception('A connection already exists or is pending.');
      }

      await _client.from(AppConfig.socialConnectionsTable).insert({
        'sender_email': normalizedSender,
        'sender_name': senderName,
        'recipient_email': normalizedRecipient,
        'recipient_name': recipientName,
        'status': 'pending',
      });
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on SocketException {
      throw Exception(_networkErrorMessage());
    } catch (error) {
      throw Exception(_formatUnexpectedError(error));
    }
  }

  Future<void> acceptInvitation(String connectionId) async {
    try {
      await _client
          .from(AppConfig.socialConnectionsTable)
          .update({'status': 'accepted'}).eq('id', connectionId);
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on SocketException {
      throw Exception(_networkErrorMessage());
    } catch (error) {
      throw Exception(_formatUnexpectedError(error));
    }
  }

  /// Fetches every stored sharing-preference row for [connectionIds],
  /// keyed by `'<connection_id>:<owner_email>'` so the caller can look up
  /// exactly one direction of one connection.
  Future<Map<String, SharingPreferencesModel>> fetchSharingPreferences(
    List<String> connectionIds,
  ) async {
    if (connectionIds.isEmpty) {
      return const <String, SharingPreferencesModel>{};
    }
    try {
      final response = await _client
          .from(AppConfig.socialSharingPreferencesTable)
          .select()
          .inFilter('connection_id', connectionIds);

      final result = <String, SharingPreferencesModel>{};
      for (final item in response as List<dynamic>) {
        final pref =
            SharingPreferencesModel.fromJson(item as Map<String, dynamic>);
        result['${pref.connectionId}:${pref.ownerEmail.trim().toLowerCase()}'] =
            pref;
      }
      return result;
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on SocketException {
      throw Exception(_networkErrorMessage());
    } catch (error) {
      throw Exception(_formatUnexpectedError(error));
    }
  }

  Future<SharingPreferencesModel> upsertSharingPreferences(
    SharingPreferencesModel preferences,
  ) async {
    try {
      final response = await _client
          .from(AppConfig.socialSharingPreferencesTable)
          .upsert(
            preferences.toSupabaseJson(),
            onConflict: 'connection_id,owner_email',
          )
          .select()
          .single();
      return SharingPreferencesModel.fromJson(response);
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on SocketException {
      throw Exception(_networkErrorMessage());
    } catch (error) {
      throw Exception(_formatUnexpectedError(error));
    }
  }

  UserModel _userFromDirectory(Map<String, dynamic> json) {
    return UserModel.fromJson({
      ...json,
      'id': json['app_user_id'] ?? json['id'],
      'isPublic': json['isPublic'] as bool? ?? false,
      'profiles': json['profiles'] ?? const [],
    });
  }

  String _formatSupabaseError(PostgrestException error) {
    final message = error.message.toLowerCase();
    if (message.contains('relation') && message.contains('does not exist')) {
      return 'Supabase social tables are missing. Run the social SQL setup first.';
    }
    if (message.contains('row-level security') ||
        message.contains('permission denied')) {
      return 'Supabase blocked this social request. Check the social table policies.';
    }
    return error.message;
  }

  String _networkErrorMessage() {
    return 'Unable to reach Supabase right now. Check your internet connection and Supabase project URL.';
  }

  String _formatUnexpectedError(Object error) {
    final message = '$error'.toLowerCase();
    if (message.contains('failed host lookup') ||
        message.contains('socketexception') ||
        message.contains('clientexception')) {
      return _networkErrorMessage();
    }
    return '$error';
  }
}
