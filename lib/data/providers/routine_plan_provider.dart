import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/routine_plan_model.dart';

class RoutinePlanProvider {
  RoutinePlanProvider({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<RoutinePlanModel>> fetchRoutinePlans({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.routinePlansTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((item) => RoutinePlanModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<RoutinePlanModel> addRoutinePlan(RoutinePlanModel plan) async {
    final response = await _client
        .from(AppConfig.routinePlansTable)
        .insert(plan.toSupabaseJson())
        .select()
        .single();
    return RoutinePlanModel.fromJson(response);
  }

  Future<RoutinePlanModel> updateRoutinePlan(RoutinePlanModel plan) async {
    final response = await _client
        .from(AppConfig.routinePlansTable)
        .update(plan.toSupabaseJson())
        .eq('id', plan.id)
        .select()
        .single();
    return RoutinePlanModel.fromJson(response);
  }

  Future<void> deleteRoutinePlan(String id) async {
    await _client.from(AppConfig.routinePlansTable).delete().eq('id', id);
  }

  Future<List<RoutineItemLogModel>> fetchItemLogs({
    required String userId,
    required String profileId,
    required DateTime start,
    required DateTime end,
  }) async {
    final response = await _client
        .from(AppConfig.routineItemLogsTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .gte('log_date', _dateOnly(start))
        .lte('log_date', _dateOnly(end))
        .order('log_date', ascending: false);
    return (response as List<dynamic>)
        .map(
          (item) => RoutineItemLogModel.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<RoutineItemLogModel> upsertItemLog(RoutineItemLogModel log) async {
    final response = await _client
        .from(AppConfig.routineItemLogsTable)
        .upsert(
          log.toSupabaseJson(),
          onConflict: 'user_id,profile_id,plan_id,item_id,log_date',
        )
        .select()
        .single();
    return RoutineItemLogModel.fromJson(response);
  }

  String _dateOnly(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
