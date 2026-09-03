import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/emotion_check_in_model.dart';

class EmotionsProvider {
  EmotionsProvider({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<EmotionCheckInModel>> fetchCheckIns({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.emotionCheckInsTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('created_at', ascending: false)
        .limit(50);
    return (response as List<dynamic>)
        .map(
          (item) => EmotionCheckInModel.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<EmotionCheckInModel> addCheckIn(EmotionCheckInModel checkIn) async {
    final response = await _client
        .from(AppConfig.emotionCheckInsTable)
        .insert(checkIn.toSupabaseJson())
        .select()
        .single();
    return EmotionCheckInModel.fromJson(response);
  }
}
