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
}
