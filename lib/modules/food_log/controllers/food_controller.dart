import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/hydration_environment_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/subscription_service.dart';
import '../../../data/repositories/ai_repository.dart';
import '../../../data/models/account_profile_model.dart';
import '../../../data/models/analysis_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/nutrition_targets_model.dart';
import '../../../data/repositories/food_repository.dart';
import '../../../data/repositories/user_repository.dart';

class FoodController extends GetxController {
  static const _pageSize = 10;

  final _foodRepository = Get.find<FoodRepository>();
  final _session = Get.find<SessionService>();
  final _developerGallery = Get.find<DeveloperGalleryService>();
  final _subscriptionService = Get.find<SubscriptionService>();
  final _aiRepository = Get.find<AIRepository>();
  final _userRepository = Get.find<UserRepository>();
  final _hydrationEnvironment = Get.find<HydrationEnvironmentService>();
  final _imagePicker = ImagePicker();
  Worker? _profileWorker;

  final foodList = <FoodEntryModel>[].obs;
  final isLoading = false.obs;
  final visibleSectionCount = _pageSize.obs;
  final isLoadingMore = false.obs;
  final textController = TextEditingController();
  final useManualTime = false.obs;
  final manualLoggedAt = Rxn<DateTime>();
  final selectedImageUrl = RxnString();
  final selectedImageLocalPath = RxnString();
  final isScanningImage = false.obs;
  final calculatingNutritionEntryId = RxnString();
  final calculatingNutritionTotal = 0.obs;
  final calculatingNutritionIndex = 0.obs;
  final editingEntryId = RxnString();
  final nutritionTargets = Rxn<NutritionTargetsModel>();
  final activeProfile = Rxn<AccountProfileModel>();
  RxString get hydrationWeatherSummary => _hydrationEnvironment.weatherSummary;
  RxString get hydrationWeatherAttribution =>
      _hydrationEnvironment.weatherAttribution;

  void setUseManualTime(bool value) {
    useManualTime.value = value;
    if (!value) {
      clearManualLoggedTime();
    }
  }

  Future<void> pickManualLoggedDateTime(BuildContext context) async {
    final now = DateTime.now();
    final initial = manualLoggedAt.value ?? now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (pickedDate == null) {
      return;
    }
    if (!context.mounted) {
      return;
    }

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (pickedTime == null) {
      return;
    }

    manualLoggedAt.value = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
  }

  void clearManualLoggedTime() {
    manualLoggedAt.value = null;
  }

  Future<void> clearSelectedImage({bool deleteRemote = true}) async {
    final imageUrl = selectedImageUrl.value;
    if (deleteRemote && imageUrl != null && imageUrl.isNotEmpty) {
      await _foodRepository.deleteFoodImage(imageUrl);
    }
    selectedImageUrl.value = null;
    selectedImageLocalPath.value = null;
  }

  /// Prefills the shared add-food state from an existing entry so the same
  /// bottom sheet can be reopened in "edit" mode.
  void startEditFood(FoodEntryModel entry) {
    editingEntryId.value = entry.id;
    textController.text = entry.text ?? '';
    selectedImageUrl.value = entry.imageUrl;
    selectedImageLocalPath.value = null;
    manualLoggedAt.value = entry.createdAt;
    useManualTime.value = true;
  }

  /// Only the shared time state lives on the controller — drink-specific
  /// fields (name/amount/tags/note) are prefilled directly by the sheet
  /// from the entry it was opened with.
  void startEditDrink(FoodEntryModel entry) {
    editingEntryId.value = entry.id;
    manualLoggedAt.value = entry.createdAt;
    useManualTime.value = true;
  }

  /// Clears any in-progress edit state. Called both on explicit cancel and
  /// defensively before opening a fresh "add" sheet, since a sheet can be
  /// dismissed (swipe/backdrop) without going through a save/cancel button.
  Future<void> cancelEdit() async {
    editingEntryId.value = null;
    textController.clear();
    setUseManualTime(false);
    clearManualLoggedTime();
    await clearSelectedImage(deleteRemote: false);
  }

  @override
  void onInit() {
    super.onInit();
    _profileWorker = ever<String?>(
      _session.activeProfileId,
      (_) => fetchFoodLogs(),
    );
    fetchFoodLogs();
  }

  Future<void> fetchFoodLogs() async {
    if (_developerGallery.isPreviewing.value) return;
    final profileId = _session.activeProfileId.value;
    if (profileId == null || profileId.isEmpty) {
      foodList.clear();
      nutritionTargets.value = null;
      activeProfile.value = null;
      visibleSectionCount.value = _pageSize;
      return;
    }
    isLoading.value = true;
    try {
      await _loadNutritionTargets(profileId);
      final data = await _foodRepository.getFoodLogs(
        userId: _session.userId.value,
        profileId: profileId,
      );
      foodList.assignAll(data);
      visibleSectionCount.value = _pageSize;
    } catch (error) {
      Get.snackbar('Food log', '$error');
      foodList.clear();
      visibleSectionCount.value = _pageSize;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadNutritionTargets(String profileId) async {
    try {
      final user = await _userRepository.getCurrentUser(_session.userId.value);
      final profile = user.profiles.firstWhere((item) => item.id == profileId);
      activeProfile.value = profile;
      nutritionTargets.value = NutritionTargetsCalculator.forProfile(
        profile,
        locationClimateAdjustmentMlPerKg:
            _hydrationEnvironment.waterAdjustmentMlPerKg,
      );
    } catch (_) {
      activeProfile.value = null;
      nutritionTargets.value = null;
    }
  }

  Future<bool> updateNutritionTargetPreferences({
    required NutritionGoal nutritionGoal,
    required ActivityLevel activityLevel,
  }) async {
    final profileId = _session.activeProfileId.value;
    final userId = _session.userId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      return false;
    }

    try {
      final user = await _userRepository.updateNutritionTargetPreferences(
        userId: userId,
        profileId: profileId,
        nutritionGoal: nutritionGoal,
        activityLevel: activityLevel,
      );
      final profile = user.profiles.firstWhere((item) => item.id == profileId);
      activeProfile.value = profile;
      nutritionTargets.value = NutritionTargetsCalculator.forProfile(
        profile,
        locationClimateAdjustmentMlPerKg:
            _hydrationEnvironment.waterAdjustmentMlPerKg,
      );
      return true;
    } catch (error) {
      Get.snackbar('Nutrition target', '$error');
      return false;
    }
  }

  Future<void> _updateTodayWaterTargetFromWeatherIfNeeded(
    FoodEntryModel entry,
  ) async {
    if (entry.isDrink ||
        !_isToday(entry.createdAt) ||
        _hydrationEnvironment.hasLiveWeatherToday) {
      return;
    }

    final profile = activeProfile.value;
    if (profile == null) {
      return;
    }

    try {
      await _hydrationEnvironment.requestTodayWeatherAdjustmentIfNeeded();
      nutritionTargets.value = NutritionTargetsCalculator.forProfile(
        profile,
        locationClimateAdjustmentMlPerKg:
            _hydrationEnvironment.waterAdjustmentMlPerKg,
      );
    } catch (_) {
      // Hydration weather is a helpful enhancement. Food/drink logging should
      // never fail because location or weather is unavailable.
    }
  }

  bool _isToday(DateTime value) {
    final now = DateTime.now();
    return value.year == now.year &&
        value.month == now.month &&
        value.day == now.day;
  }

  void loadMoreSections(int totalSections) {
    if (isLoading.value ||
        isLoadingMore.value ||
        visibleSectionCount.value >= totalSections) {
      return;
    }

    isLoadingMore.value = true;
    Future<void>.delayed(const Duration(milliseconds: 120), () {
      visibleSectionCount.value =
          (visibleSectionCount.value + _pageSize).clamp(0, totalSections);
      isLoadingMore.value = false;
    });
  }

  /// Adds a food log entry directly from a piece of text (no sheet/UI),
  /// used by other modules such as Meal Plan's "add to food log" prompt.
  Future<bool> addQuickFoodEntry(String text, {DateTime? loggedAt}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    try {
      final savedEntry = await _foodRepository.addFood(
        userId: _session.userId.value,
        profileId: _session.activeProfileId.value ?? '',
        text: trimmed,
        visibility: AppConstants.visibilityPrivate,
        createdAt: loggedAt,
      );
      final activeProfileId = _session.activeProfileId.value ?? '';
      if (savedEntry.profileId == activeProfileId) {
        foodList.insert(0, savedEntry);
        foodList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      return true;
    } catch (error) {
      Get.snackbar('Food log', '$error');
      return false;
    }
  }

  Future<void> addFood() async {
    final text = textController.text.trim();
    if (text.isEmpty) {
      Get.snackbar('Food log', 'Please add what you have eaten.');
      return;
    }
    if (useManualTime.value && manualLoggedAt.value == null) {
      Get.snackbar('Food log', 'Please set date and time.');
      return;
    }

    isLoading.value = true;
    try {
      final editingId = editingEntryId.value;
      final savedEntry = editingId == null
          ? await _foodRepository.addFood(
              userId: _session.userId.value,
              profileId: _session.activeProfileId.value ?? '',
              text: text,
              imageUrl: selectedImageUrl.value,
              visibility: AppConstants.visibilityPrivate,
              createdAt: useManualTime.value ? manualLoggedAt.value : null,
            )
          : await _foodRepository.updateFood(
              entryId: editingId,
              text: text,
              imageUrl: selectedImageUrl.value,
              createdAt: useManualTime.value
                  ? manualLoggedAt.value ?? DateTime.now()
                  : DateTime.now(),
              // The user explicitly edited this log — it needs a fresh AI
              // pass, not the calorie estimate for the old content.
              clearNutrition: true,
            );
      final activeProfileId = _session.activeProfileId.value ?? '';
      final existingIndex =
          foodList.indexWhere((item) => item.id == savedEntry.id);
      if (existingIndex != -1) {
        foodList[existingIndex] = savedEntry;
      } else if (savedEntry.profileId == activeProfileId) {
        foodList.insert(0, savedEntry);
      }
      foodList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      await _updateTodayWaterTargetFromWeatherIfNeeded(savedEntry);
      textController.clear();
      setUseManualTime(false);
      clearManualLoggedTime();
      await clearSelectedImage(deleteRemote: false);
      editingEntryId.value = null;
      Get.back<void>();
      Get.snackbar(
        'Food log',
        editingId == null
            ? 'Meal saved successfully.'
            : 'Meal updated successfully.',
      );
    } catch (error) {
      Get.snackbar('Food log', '$error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> addDrink({
    required String drinkName,
    required int amountMl,
    required List<String> tags,
    String? note,
  }) async {
    final normalizedName = drinkName.trim();
    if (normalizedName.isEmpty) {
      Get.snackbar('Drink log', 'Please choose a drink.');
      return;
    }
    if (useManualTime.value && manualLoggedAt.value == null) {
      Get.snackbar('Drink log', 'Please set date and time.');
      return;
    }

    isLoading.value = true;
    try {
      final editingId = editingEntryId.value;
      final savedEntry = editingId == null
          ? await _foodRepository.addDrink(
              userId: _session.userId.value,
              profileId: _session.activeProfileId.value ?? '',
              drinkName: normalizedName,
              amountMl: amountMl,
              tags: tags,
              note: note,
              createdAt: useManualTime.value ? manualLoggedAt.value : null,
            )
          : await _foodRepository.updateDrink(
              entryId: editingId,
              drinkName: normalizedName,
              amountMl: amountMl,
              tags: tags,
              note: note,
              createdAt: useManualTime.value
                  ? manualLoggedAt.value ?? DateTime.now()
                  : DateTime.now(),
              clearNutrition: true,
            );
      final activeProfileId = _session.activeProfileId.value ?? '';
      final existingIndex =
          foodList.indexWhere((item) => item.id == savedEntry.id);
      if (existingIndex != -1) {
        foodList[existingIndex] = savedEntry;
      } else if (savedEntry.profileId == activeProfileId) {
        foodList.insert(0, savedEntry);
      }
      foodList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      setUseManualTime(false);
      clearManualLoggedTime();
      editingEntryId.value = null;
      Get.back<void>();
      Get.snackbar(
        'Drink log',
        editingId == null
            ? 'Drink saved successfully.'
            : 'Drink updated successfully.',
      );
    } catch (error) {
      Get.snackbar('Drink log', '$error');
    } finally {
      isLoading.value = false;
    }
  }

  /// [chargeCredits] is false when this runs as a bundled prerequisite of
  /// another already-priced action (e.g. Day Insight, which now guarantees
  /// macros are filled in before it summarizes the day) — otherwise a user
  /// tapping one Day Insight could get charged standard-cost credits for
  /// every uncalculated log on top of the insight's own cost, which stacks
  /// into a surprisingly large deduction for something they didn't
  /// explicitly ask for. Direct use from the Food Log "Calculate nutrition"
  /// button keeps charging normally.
  Future<void> calculateMissingNutrition(
    List<FoodEntryModel> entries, {
    bool chargeCredits = true,
  }) async {
    final pendingEntries = entries.where(_canCalculateNutrition).toList();
    if (pendingEntries.isEmpty) {
      return;
    }
    if (chargeCredits) {
      if (!_session.hasGrantedAiConsent.value) {
        Get.snackbar(
          'AI',
          'Please allow AI data sharing first to calculate nutrition.',
        );
        return;
      }
      final canCalculate = await _subscriptionService.canUseAi(
        cost: AiCreditCost.standard,
        featureName: 'Nutrition calculation',
      );
      if (!canCalculate) {
        return;
      }
    }

    var calculatedCount = 0;
    calculatingNutritionTotal.value = pendingEntries.length;
    try {
      for (var i = 0; i < pendingEntries.length; i++) {
        calculatingNutritionIndex.value = i + 1;
        final didCalculate = await _calculateNutrition(
          pendingEntries[i],
          chargeCredits: chargeCredits,
        );
        if (didCalculate) {
          calculatedCount++;
        }
      }
    } finally {
      calculatingNutritionTotal.value = 0;
      calculatingNutritionIndex.value = 0;
    }

    if (calculatedCount > 0 && chargeCredits) {
      Get.snackbar('AI', 'Nutrition updated for $calculatedCount logs.');
    }
  }

  bool _canCalculateNutrition(FoodEntryModel entry) {
    if (entry.hasAiNutrition) {
      return false;
    }
    if (entry.isDrink && entry.drinkTags.contains('hydration')) {
      return false;
    }
    return true;
  }

  Future<bool> _calculateNutrition(
    FoodEntryModel entry, {
    bool chargeCredits = true,
  }) async {
    if (entry.hasAiNutrition || calculatingNutritionEntryId.value != null) {
      return false;
    }

    calculatingNutritionEntryId.value = entry.id;
    try {
      final outcome = await _aiRepository.createFoodEntryInsight(
        userId: _session.userId.value,
        profileId: _session.activeProfileId.value ?? '',
        entry: entry,
      );
      final macros = _macrosFromAnalysis(outcome.analysis, entry);
      final updatedEntry = await _foodRepository.updateNutrition(
        entryId: entry.id,
        caloriesKcal: macros.caloriesKcal,
        proteinGrams: macros.proteinGrams,
        carbsGrams: macros.carbsGrams,
        fatGrams: macros.fatGrams,
      );
      if (chargeCredits && !outcome.usedFallback) {
        await _subscriptionService.consumeAi(cost: AiCreditCost.standard);
      }
      final index = foodList.indexWhere((item) => item.id == entry.id);
      if (index != -1) {
        foodList[index] = updatedEntry;
        foodList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      return true;
    } catch (error) {
      Get.snackbar('AI', '$error');
      return false;
    } finally {
      calculatingNutritionEntryId.value = null;
    }
  }

  _CalculatedMacros _macrosFromAnalysis(
    AnalysisModel analysis,
    FoodEntryModel entry,
  ) {
    final details = analysis.details;
    final caloriesKcal = _numberFromText(details?.estimatedCalories);
    if (caloriesKcal <= 0) {
      throw Exception(
        'AI could not calculate nutrition for "${entry.displayText}". Please try again.',
      );
    }

    return _CalculatedMacros(
      caloriesKcal: caloriesKcal.clamp(0, 3000),
      proteinGrams: _numberFromText(details?.estimatedProtein).clamp(0, 250),
      carbsGrams: _numberFromText(details?.estimatedCarbs).clamp(0, 500),
      fatGrams: _numberFromText(details?.estimatedFat).clamp(0, 250),
    );
  }

  int _numberFromText(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) {
      return 0;
    }
    final match = RegExp(r'\d+(\.\d+)?').firstMatch(text);
    if (match == null) {
      return 0;
    }
    return double.parse(match.group(0)!).round();
  }

  Future<void> onTapCamera() async {
    if (isScanningImage.value) {
      return;
    }
    final canUseImage = await _subscriptionService.canUseAi(
      cost: AiCreditCost.heavy,
      featureName: 'Food photo scan',
    );
    if (!canUseImage) {
      return;
    }

    final pickedFile = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 88,
      maxWidth: 1800,
    );
    if (pickedFile == null) {
      return;
    }

    isScanningImage.value = true;
    String? uploadedImageUrl;
    try {
      final profileId = _session.activeProfileId.value ?? '';
      uploadedImageUrl = await _foodRepository.uploadFoodImage(
        userId: _session.userId.value,
        profileId: profileId,
        localPath: pickedFile.path,
      );

      final scanResult =
          await _aiRepository.scanFoodFromImage(imageUrl: uploadedImageUrl);

      if (!scanResult.foodDetected || scanResult.detectedFood.isEmpty) {
        await _foodRepository.deleteFoodImage(uploadedImageUrl);
        await _showNoFoodDetectedDialog();
        return;
      }

      selectedImageLocalPath.value = pickedFile.path;
      selectedImageUrl.value = uploadedImageUrl;
      textController.text = [
        scanResult.detectedFood,
        if (scanResult.estimatedAmount.isNotEmpty) scanResult.estimatedAmount,
      ].join(' - ');
      textController.selection = TextSelection.fromPosition(
        TextPosition(offset: textController.text.length),
      );
      await _subscriptionService.consumeAi(cost: AiCreditCost.heavy);
    } catch (error) {
      if (uploadedImageUrl != null) {
        await _foodRepository.deleteFoodImage(uploadedImageUrl);
      }
      Get.snackbar('Camera', '$error');
    } finally {
      isScanningImage.value = false;
    }
  }

  Future<void> _showNoFoodDetectedDialog() async {
    await Get.dialog<void>(
      AlertDialog(
        title: const Text('No food detected'),
        content: const Text(
          'Our AI did not detect any food in this image. Please try again with a clearer meal photo.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Get.back<void>(),
            child: const Text('OK'),
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    textController.dispose();
    super.onClose();
  }
}

class _CalculatedMacros {
  const _CalculatedMacros({
    required this.caloriesKcal,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
  });

  final int caloriesKcal;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
}
