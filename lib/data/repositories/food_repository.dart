import '../../core/constants/app_constants.dart';
import '../models/food_entry_model.dart';
import '../providers/food_provider.dart';

class FoodRepository {
  FoodRepository(this._provider);

  final FoodProvider _provider;

  Future<List<FoodEntryModel>> getFoodLogs({
    required String userId,
    required String profileId,
  }) {
    return _provider.fetchFoodLogs(userId: userId, profileId: profileId);
  }

  Future<FoodEntryModel> addFood({
    required String userId,
    required String profileId,
    String? text,
    String? imageUrl,
    String visibility = AppConstants.visibilityPrivate,
    DateTime? createdAt,
  }) {
    return _provider.addFoodEntry(
      FoodEntryModel(
        id: 'food-${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        profileId: profileId,
        text: text,
        imageUrl: imageUrl,
        createdAt: createdAt ?? DateTime.now(),
        visibility: visibility,
      ),
    );
  }

  Future<List<FoodEntryModel>> getSharedFeed(String userId) {
    return _provider.fetchSharedFeed(userId);
  }

  Future<String> uploadFoodImage({
    required String userId,
    required String profileId,
    required String localPath,
  }) {
    return _provider.uploadFoodImage(
      userId: userId,
      profileId: profileId,
      localPath: localPath,
    );
  }

  Future<void> deleteFoodImage(String imageUrl) {
    return _provider.deleteFoodImage(imageUrl);
  }
}
