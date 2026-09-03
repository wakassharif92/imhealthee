import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/meal_plan_model.dart';

class MealPlanProvider {
  MealPlanProvider({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<MealPlanModel>> fetchMealPlans({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.mealPlansTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((item) => MealPlanModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<MealPlanModel> addMealPlan(MealPlanModel plan) async {
    final response = await _client
        .from(AppConfig.mealPlansTable)
        .insert(plan.toSupabaseJson())
        .select()
        .single();
    return MealPlanModel.fromJson(response);
  }

  Future<MealPlanModel> updateMealPlan(MealPlanModel plan) async {
    final response = await _client
        .from(AppConfig.mealPlansTable)
        .update(plan.toSupabaseJson())
        .eq('id', plan.id)
        .select()
        .single();
    return MealPlanModel.fromJson(response);
  }

  Future<void> deleteMealPlan(String id) async {
    await _client.from(AppConfig.mealPlansTable).delete().eq('id', id);
  }

  Future<List<MealPlanItemLogModel>> fetchItemLogs({
    required String userId,
    required String profileId,
    required DateTime start,
    required DateTime end,
  }) async {
    final response = await _client
        .from(AppConfig.mealPlanItemLogsTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .gte('log_date', _dateOnly(start))
        .lte('log_date', _dateOnly(end))
        .order('log_date', ascending: false);
    return (response as List<dynamic>)
        .map(
          (item) => MealPlanItemLogModel.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<MealPlanItemLogModel> upsertItemLog(
    MealPlanItemLogModel log,
  ) async {
    final response = await _client
        .from(AppConfig.mealPlanItemLogsTable)
        .upsert(
          log.toSupabaseJson(),
          onConflict: 'user_id,profile_id,plan_id,item_id,log_date',
        )
        .select()
        .single();
    return MealPlanItemLogModel.fromJson(response);
  }

  String _dateOnly(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
