import '../models/emotion_check_in_model.dart';
import '../providers/emotions_provider.dart';

class EmotionsRepository {
  EmotionsRepository(this._provider);

  final EmotionsProvider _provider;

  Future<List<EmotionCheckInModel>> getCheckIns({
    required String userId,
    required String profileId,
  }) {
    return _provider.fetchCheckIns(userId: userId, profileId: profileId);
  }

  Future<EmotionCheckInModel> addCheckIn({
    required String userId,
    required String profileId,
    required String emotion,
    required int intensity,
    required String reason,
    required String aiAdvice,
  }) {
    return _provider.addCheckIn(
      EmotionCheckInModel(
        id: '',
        userId: userId,
        profileId: profileId,
        emotion: emotion,
        intensity: intensity,
        reason: reason,
        aiAdvice: aiAdvice,
        createdAt: DateTime.now(),
      ),
    );
  }
}
