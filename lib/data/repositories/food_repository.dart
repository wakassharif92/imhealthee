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
    // Set when the entry arrives from a Quick Check scan, which already got
    // macros from the AI. Storing them here (with nutritionSource set) is what
    // stops "Calculate nutrition" from paying for the same answer twice —
    // FoodEntryModel.hasAiNutrition then reports true.
    int? caloriesKcal,
    int? proteinGrams,
    int? carbsGrams,
    int? fatGrams,
  }) {
    final hasNutrition = caloriesKcal != null &&
        proteinGrams != null &&
        carbsGrams != null &&
        fatGrams != null;
    return _provider.addFoodEntry(
      FoodEntryModel(
        id: 'food-${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        profileId: profileId,
        entryType: FoodEntryType.food,
        text: text,
        imageUrl: imageUrl,
        createdAt: createdAt ?? DateTime.now(),
        visibility: visibility,
        estimatedCaloriesKcal: caloriesKcal,
        estimatedProteinGrams: proteinGrams,
        estimatedCarbsGrams: carbsGrams,
        estimatedFatGrams: fatGrams,
        nutritionSource: hasNutrition ? NutritionSource.atomAi : null,
        nutritionCalculatedAt: hasNutrition ? DateTime.now() : null,
      ),
    );
  }

  Future<FoodEntryModel> addDrink({
    required String userId,
    required String profileId,
    required String drinkName,
    required int amountMl,
    required List<String> tags,
    String? note,
    String visibility = AppConstants.visibilityPrivate,
    DateTime? createdAt,
  }) {
    final amountText = amountMl >= 1000
        ? '${(amountMl / 1000).toStringAsFixed(amountMl % 1000 == 0 ? 0 : 1)} L'
        : '$amountMl ml';
    return _provider.addFoodEntry(
      FoodEntryModel(
        id: 'drink-${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        profileId: profileId,
        entryType: FoodEntryType.drink,
        text: '$drinkName - $amountText',
        imageUrl: null,
        drinkName: drinkName,
        drinkAmountMl: amountMl,
        drinkTags: tags,
        drinkNote: note,
        createdAt: createdAt ?? DateTime.now(),
        visibility: visibility,
      ),
    );
  }

  Future<FoodEntryModel> updateFood({
    required String entryId,
    required String text,
    String? imageUrl,
    required DateTime createdAt,
    required bool clearNutrition,
  }) {
    return _provider.updateFoodEntry(
      entryId: entryId,
      text: text,
      imageUrl: imageUrl,
      createdAt: createdAt,
      clearNutrition: clearNutrition,
    );
  }

  Future<FoodEntryModel> updateDrink({
    required String entryId,
    required String drinkName,
    required int amountMl,
    required List<String> tags,
    String? note,
    required DateTime createdAt,
    required bool clearNutrition,
  }) {
    final amountText = amountMl >= 1000
        ? '${(amountMl / 1000).toStringAsFixed(amountMl % 1000 == 0 ? 0 : 1)} L'
        : '$amountMl ml';
    return _provider.updateFoodEntry(
      entryId: entryId,
      text: '$drinkName - $amountText',
      drinkName: drinkName,
      drinkAmountMl: amountMl,
      drinkTags: tags,
      drinkNote: note,
      createdAt: createdAt,
      clearNutrition: clearNutrition,
    );
  }

  Future<FoodEntryModel> updateNutrition({
    required String entryId,
    required int caloriesKcal,
    required int proteinGrams,
    required int carbsGrams,
    required int fatGrams,
  }) {
    return _provider.updateNutrition(
      entryId: entryId,
      caloriesKcal: caloriesKcal,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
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
