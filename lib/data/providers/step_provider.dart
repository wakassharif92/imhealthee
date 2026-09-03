import 'dart:io';

import 'package:health/health.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/step_entry_model.dart';

class StepProvider {
  StepProvider({Health? health, SupabaseClient? client})
      : _health = health ?? Health(),
        _client = client ?? Supabase.instance.client;

  final Health _health;
  final SupabaseClient _client;
  static const _stepTypes = [HealthDataType.STEPS];
  bool _isConfigured = false;

  Future<List<StepEntryModel>> fetchStepLogs({
    required String userId,
    required String profileId,
  }) async {
    final authorized = await ensureStepAccess();
    if (!authorized) {
      throw Exception(
        'Allow Apple Health or Health Connect step access to use the Steps page.',
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final history = <StepEntryModel>[];

    for (var i = 0; i < 730; i++) {
      final dayStart = today.subtract(Duration(days: i));
      final dayEnd = dayStart.add(const Duration(days: 1));
      final steps = await _health.getTotalStepsInInterval(dayStart, dayEnd) ?? 0;

      history.add(
        StepEntryModel(
          id: 'step-$profileId-${dayStart.millisecondsSinceEpoch}',
          userId: userId,
          profileId: profileId,
          date: dayStart,
          steps: steps,
          distanceKm: steps * 0.00075,
          activeMinutes: (steps / 115).round(),
          caloriesBurned: (steps * 0.045).round(),
        ),
      );
    }

    history.sort((a, b) => b.date.compareTo(a.date));
    return history;
  }

  Future<List<StepEntryModel>> fetchStoredStepLogs({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.stepLogsTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('date', ascending: false);

    return (response as List<dynamic>)
        .map((item) => StepEntryModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> syncStepLogs(List<StepEntryModel> logs) async {
    if (logs.isEmpty) {
      return;
    }

    await _client.from(AppConfig.stepLogsTable).upsert(
          logs.map((entry) => entry.toSupabaseJson()).toList(),
          onConflict: 'user_id,profile_id,date',
        );
  }

  Future<List<StepEntryModel>> fetchRemoteStepLogsForUser(String userId) async {
    final response = await _client
        .from(AppConfig.stepLogsTable)
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false);

    return (response as List<dynamic>)
        .map((item) => StepEntryModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<bool> ensureStepAccess() async {
    await _configureHealth();

    if (Platform.isAndroid && !await _health.isHealthConnectAvailable()) {
      await _health.installHealthConnect();
      throw Exception(
        'Install or update Health Connect, then tap Connect Steps again.',
      );
    }

    try {
      final hasPermissions = await _health.hasPermissions(_stepTypes) ?? false;
      if (hasPermissions) {
        await _tryRequestAndroidHistoryAccess();
        return true;
      }
    } catch (_) {
      // Fall through to authorization request.
    }

    final granted = await _health.requestAuthorization(_stepTypes);
    if (granted) {
      await _tryRequestAndroidHistoryAccess();
    }
    return granted;
  }

  Future<void> _configureHealth() async {
    if (_isConfigured) {
      return;
    }
    await _health.configure();
    _isConfigured = true;
  }

  Future<void> _tryRequestAndroidHistoryAccess() async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      final alreadyAuthorized =
          await _health.isHealthDataHistoryAuthorized();
      if (!alreadyAuthorized) {
        await _health.requestHealthDataHistoryAuthorization();
      }
    } catch (_) {
      // Plugin versions and devices may not support history access everywhere.
    }
  }
}
