import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/food_entry_model.dart';

class FoodProvider {
  FoodProvider({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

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
          .order('created_at', ascending: false);

      return (response as List<dynamic>)
          .map((item) => FoodEntryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    }
  }

  Future<FoodEntryModel> addFoodEntry(FoodEntryModel entry) async {
    try {
      final response = await _client
          .from(AppConfig.foodLogsTable)
          .insert(entry.toSupabaseJson())
          .select()
          .single();

      return FoodEntryModel.fromJson(response);
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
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
      await _client.storage.from(AppConfig.foodImagesBucket).uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _contentTypeFor(extension),
            ),
          );
      return _client.storage
          .from(AppConfig.foodImagesBucket)
          .getPublicUrl(fileName);
    } on StorageException catch (error) {
      throw Exception(_formatStorageError(error));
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
      await _client.storage.from(AppConfig.foodImagesBucket).remove([storagePath]);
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
          .order('created_at', ascending: false);

      return (response as List<dynamic>)
          .map((item) => FoodEntryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    }
  }

  Future<List<FoodEntryModel>> fetchFoodLogsForUser(String userId) async {
    try {
      final response = await _client
          .from(AppConfig.foodLogsTable)
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (response as List<dynamic>)
          .map((item) => FoodEntryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    }
  }

  Future<List<FoodEntryModel>> fetchFoodLogsForUsers(List<String> userIds) async {
    if (userIds.isEmpty) {
      return const <FoodEntryModel>[];
    }

    try {
      final response = await _client
          .from(AppConfig.foodLogsTable)
          .select()
          .inFilter('user_id', userIds)
          .order('created_at', ascending: false);

      return (response as List<dynamic>)
          .map((item) => FoodEntryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception(_formatSupabaseError(error));
    }
  }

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
