import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/food_entry_model.dart';

class FoodProvider {
  FoodProvider({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  // Guards every network call here from hanging forever — a dropped
  // connection right after the request lands server-side (nothing throws,
  // the response just never arrives) would otherwise leave an awaiting
  // caller's loading state stuck indefinitely.
  static const _networkTimeout = Duration(seconds: 20);

  Future<List<FoodEntryModel>> fetchFoodLogs({
    required String userId,
    required String profileId,
  }) async {
    try {
      final response = await _client
          .from(AppConfig.foodLogsTable)
          .select()
          .eq('user_id', userId)
          .eq('profile_id', profileId)
          .order('created_at', ascending: false)
          .timeout(_networkTimeout);

      return (response as List<dynamic>)
          .map((item) => FoodEntryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on TimeoutException {
      throw Exception(_timeoutMessage);
    }
  }

  Future<FoodEntryModel> addFoodEntry(FoodEntryModel entry) async {
    try {
      final response = await _client
          .from(AppConfig.foodLogsTable)
          .insert(entry.toSupabaseJson())
          .select()
          .single()
          .timeout(_networkTimeout);

      return FoodEntryModel.fromJson(response);
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on TimeoutException {
      throw Exception(_timeoutMessage);
    }
  }

  Future<FoodEntryModel> updateFoodEntry({
    required String entryId,
    required String text,
    String? imageUrl,
    String? drinkName,
    int? drinkAmountMl,
    List<String>? drinkTags,
    String? drinkNote,
    required DateTime createdAt,
    required bool clearNutrition,
  }) async {
    try {
      final payload = <String, dynamic>{
        'text': text,
        'image_url': imageUrl,
        // Explicit UTC instant — see the note in FoodEntryModel.toSupabaseJson.
        'created_at': createdAt.toUtc().toIso8601String(),
      };
      if (drinkName != null) {
        payload['drink_name'] = drinkName;
        payload['drink_amount_ml'] = drinkAmountMl;
        payload['drink_tags'] = drinkTags ?? const <String>[];
        payload['drink_note'] = drinkNote;
      }
      if (clearNutrition) {
        payload.addAll({
          'estimated_calories_kcal': null,
          'estimated_protein_g': null,
          'estimated_carbs_g': null,
          'estimated_fat_g': null,
          'nutrition_source': null,
          'nutrition_calculated_at': null,
        });
      }

      final response = await _client
          .from(AppConfig.foodLogsTable)
          .update(payload)
          .eq('id', entryId)
          .select()
          .single()
          .timeout(_networkTimeout);

      return FoodEntryModel.fromJson(response);
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on TimeoutException {
      throw Exception(_timeoutMessage);
    }
  }

  Future<FoodEntryModel> updateNutrition({
    required String entryId,
    required int caloriesKcal,
    required int proteinGrams,
    required int carbsGrams,
    required int fatGrams,
  }) async {
    try {
      final response = await _client
          .from(AppConfig.foodLogsTable)
          .update({
            'estimated_calories_kcal': caloriesKcal,
            'estimated_protein_g': proteinGrams,
            'estimated_carbs_g': carbsGrams,
            'estimated_fat_g': fatGrams,
            'nutrition_source': NutritionSource.atomAi,
            'nutrition_calculated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', entryId)
          .select()
          .single()
          .timeout(_networkTimeout);

      return FoodEntryModel.fromJson(response);
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on TimeoutException {
      throw Exception(_timeoutMessage);
    }
  }

  Future<String> uploadFoodImage({
    required String userId,
    required String profileId,
    required String localPath,
  }) async {
    final extension = localPath.contains('.')
        ? localPath.split('.').last.toLowerCase()
        : 'jpg';
    final fileName =
        '$userId/$profileId/${DateTime.now().millisecondsSinceEpoch}.$extension';

    try {
      final bytes = await File(localPath).readAsBytes();
      await _client.storage
          .from(AppConfig.foodImagesBucket)
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _contentTypeFor(extension),
            ),
          )
          .timeout(_networkTimeout);
      return _client.storage
          .from(AppConfig.foodImagesBucket)
          .getPublicUrl(fileName);
    } on StorageException catch (error) {
      throw Exception(_formatStorageError(error));
    } on TimeoutException {
      throw Exception(_timeoutMessage);
    }
  }

  Future<void> deleteFoodImage(String imageUrl) async {
    const bucketPrefix =
        '/storage/v1/object/public/${AppConfig.foodImagesBucket}/';
    final uri = Uri.tryParse(imageUrl);
    if (uri == null) {
      return;
    }

    final rawPath = uri.path;
    final index = rawPath.indexOf(bucketPrefix);
    final storagePath = index >= 0
        ? rawPath.substring(index + bucketPrefix.length)
        : rawPath.replaceFirst('/${AppConfig.foodImagesBucket}/', '');

    if (storagePath.isEmpty) {
      return;
    }

    try {
      await _client.storage
          .from(AppConfig.foodImagesBucket)
          .remove([storagePath])
          .timeout(_networkTimeout);
    } catch (_) {
      // Cleanup failures should not block the main user flow.
    }
  }

  Future<List<FoodEntryModel>> fetchSharedFeed(String userId) async {
    try {
      final response = await _client
          .from(AppConfig.foodLogsTable)
          .select()
          .eq('user_id', userId)
          .neq('visibility', 'private')
          .order('created_at', ascending: false)
          .timeout(_networkTimeout);

      return (response as List<dynamic>)
          .map((item) => FoodEntryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on TimeoutException {
      throw Exception(_timeoutMessage);
    }
  }

  Future<List<FoodEntryModel>> fetchFoodLogsForUser(String userId) async {
    try {
      final response = await _client
          .from(AppConfig.foodLogsTable)
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .timeout(_networkTimeout);

      return (response as List<dynamic>)
          .map((item) => FoodEntryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on TimeoutException {
      throw Exception(_timeoutMessage);
    }
  }

  Future<List<FoodEntryModel>> fetchFoodLogsForUsers(
      List<String> userIds) async {
    if (userIds.isEmpty) {
      return const <FoodEntryModel>[];
    }

    try {
      final response = await _client
          .from(AppConfig.foodLogsTable)
          .select()
          .inFilter('user_id', userIds)
          .order('created_at', ascending: false)
          .timeout(_networkTimeout);

      return (response as List<dynamic>)
          .map((item) => FoodEntryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    } on TimeoutException {
      throw Exception(_timeoutMessage);
    }
  }

  String get _timeoutMessage =>
      'This is taking longer than expected. Check your connection and try again — if it already saved, it will show up once you reload.';

  String _formatSupabaseError(PostgrestException error) {
    final message = error.message.toLowerCase();
    if (message.contains('relation') && message.contains('does not exist')) {
      return 'Supabase table "${AppConfig.foodLogsTable}" was not found. Run the SQL setup first.';
    }
    if (message.contains('row-level security') ||
        message.contains('permission denied')) {
      return 'Supabase blocked this request. Check the food_logs RLS policies.';
    }
    return error.message;
  }

  String _formatStorageError(StorageException error) {
    final message = error.message.toLowerCase();
    if (message.contains('bucket') && message.contains('not found')) {
      return 'Supabase storage bucket "${AppConfig.foodImagesBucket}" was not found. Create it before using camera food logs.';
    }
    if (message.contains('permission') || message.contains('policy')) {
      return 'Supabase storage blocked image upload. Check the bucket policies for food images.';
    }
    return error.message;
  }

  String _contentTypeFor(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'heic':
      case 'heif':
        return 'image/heic';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }
}
