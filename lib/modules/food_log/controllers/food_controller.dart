import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/hydration_environment_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/app_review_service.dart';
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
      _analytics.foodLogged('meal_plan');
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
      if (editingId == null) {
        // Only new entries — an edit is not a fresh log and would double
        // count the same meal in the funnel.
        _analytics.foodLogged(
          selectedImageUrl.value == null ? 'text' : 'photo',
        );
        unawaited(_review.recordMeaningfulAction());
      }
      // Deliberately not awaited. This asks the OS for a location fix, and on
      // a fresh install that means a permission prompt plus a cold GPS fix,
      // which can take minutes — the meal was already saved, so making the
      // user watch the sheet hang for a water-target refinement is the wrong
      // trade. The target updates on its own once the fix arrives.
      unawaited(_updateTodayWaterTargetFromWeatherIfNeeded(savedEntry));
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
      if (editingId == null) {
        // After the sheet has closed and the save is confirmed — a point of
        // completion, not mid-task. Does nothing unless the user has used the
        // app enough to have a view worth giving.
        unawaited(_review.requestReviewIfEarned());
      }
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
      if (editingId == null) {
        _analytics.drinkLogged();
      }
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

  AnalyticsService get _analytics => Get.find<AnalyticsService>();
  AppReviewService get _review => Get.find<AppReviewService>();

  final isQuickChecking = false.obs;

  /// What the Quick Check sheet is doing right now. Shown to the user while
  /// they wait, because a photo scan takes several seconds and a bare spinner
  /// gives no sense of whether anything is happening.
  final quickCheckStage = ''.obs;

  /// Takes the photo and runs the permission and credit checks, before any
  /// sheet is shown. Returns the local file path, or null if the user backed
  /// out or cannot scan.
  Future<String?> pickQuickCheckPhoto() async {
    if (isQuickChecking.value) return null;
    if (!_session.hasGrantedAiConsent.value) {
      Get.snackbar('AI', 'Please allow AI data sharing first to scan food.');
      return null;
    }
    final canScan = await _subscriptionService.canUseAi(
      cost: AiCreditCost.standard,
      featureName: 'Quick Check',
    );
    if (!canScan) return null;

    final pickedFile = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 88,
      maxWidth: 1800,
    );
    if (pickedFile != null) _analytics.quickCheckStarted();
    return pickedFile?.path;
  }

  /// Uploads the photo and scans it, reporting each step through
  /// [quickCheckStage]. Called from inside the sheet so the sheet can appear
  /// immediately and show progress, rather than the app sitting on a blank
  /// screen until the AI replies.
  Future<FoodScanResult?> scanQuickCheckPhoto(String localPath) async {
    isQuickChecking.value = true;
    String? uploadedImageUrl;
    try {
      quickCheckStage.value = 'Uploading your photo…';
      final profileId = _session.activeProfileId.value ?? '';
      uploadedImageUrl = await _foodRepository.uploadFoodImage(
        userId: _session.userId.value,
        profileId: profileId,
        localPath: localPath,
      );

      quickCheckStage.value = 'Looking at what is on the plate…';
      final result =
          await _aiRepository.scanFoodFromImage(imageUrl: uploadedImageUrl);

      if (!result.foodDetected || result.detectedFood.isEmpty) {
        await _foodRepository.deleteFoodImage(uploadedImageUrl);
        return null;
      }

      quickCheckStage.value = 'Estimating calories and macros…';
      await _subscriptionService.consumeAi(cost: AiCreditCost.standard);
      _analytics.quickCheckResultShown();
      quickCheckImageUrl.value = uploadedImageUrl;
      quickCheckImageLocalPath.value = localPath;
      return result;
    } catch (error) {
      if (uploadedImageUrl != null) {
        await _foodRepository.deleteFoodImage(uploadedImageUrl);
      }
      Get.snackbar('Quick Check', '$error');
      return null;
    } finally {
      isQuickChecking.value = false;
      quickCheckStage.value = '';
    }
  }

  /// Re-reads the same photo after the user corrected the food name. The image
  /// still supplies the portion; [hint] overrides what the AI thought it saw.
  Future<FoodScanResult?> recalculateQuickCheck(String hint) async {
    final imageUrl = quickCheckImageUrl.value;
    if (imageUrl == null || isQuickChecking.value) return null;
    final canScan = await _subscriptionService.canUseAi(
      cost: AiCreditCost.standard,
      featureName: 'Quick Check',
    );
    if (!canScan) return null;

    isQuickChecking.value = true;
    quickCheckStage.value = 'Re-estimating for what you entered…';
    try {
      final result = await _aiRepository.scanFoodFromImage(
        imageUrl: imageUrl,
        foodHint: hint,
      );
      if (!result.hasNutrition) {
        Get.snackbar('Quick Check', 'Could not estimate that food.');
        return null;
      }
      await _subscriptionService.consumeAi(cost: AiCreditCost.standard);
      _analytics.quickCheckRecalculated();
      return result;
    } catch (error) {
      Get.snackbar('Quick Check', '$error');
      return null;
    } finally {
      isQuickChecking.value = false;
      quickCheckStage.value = '';
    }
  }

  /// The photo backing the Quick Check result currently on screen. Kept so the
  /// entry can reuse it if the user logs the scan, and so it can be deleted if
  /// they don't.
  final quickCheckImageUrl = RxnString();
  final quickCheckImageLocalPath = RxnString();

  /// Discards the scan's photo when the user leaves without logging it —
  /// otherwise every casual look would leave an image in storage forever.
  Future<void> discardQuickCheck() async {
    _analytics.quickCheckAbandoned();
    final url = quickCheckImageUrl.value;
    quickCheckImageUrl.value = null;
    quickCheckImageLocalPath.value = null;
    if (url == null) return;
    try {
      await _foodRepository.deleteFoodImage(url);
    } catch (_) {
      // A leftover image is not worth interrupting the user for.
    }
  }

  /// Saves a Quick Check result as a real food entry, carrying the macros the
  /// scan already produced. Because they are stored with a nutrition source,
  /// "Calculate nutrition" will skip this entry instead of paying for the same
  /// answer again — and editing it clears them, so a changed meal is re-read.
  Future<bool> addQuickCheckToLog({
    required String text,
    required FoodScanResult result,
  }) async {
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      Get.snackbar('Food', 'Select a profile first.');
      return false;
    }
    isQuickChecking.value = true;
    try {
      final saved = await _foodRepository.addFood(
        userId: userId,
        profileId: profileId,
        text: text.trim(),
        imageUrl: quickCheckImageUrl.value,
        caloriesKcal: result.caloriesKcal,
        proteinGrams: result.proteinGrams,
        carbsGrams: result.carbsGrams,
        fatGrams: result.fatGrams,
      );
      foodList.insert(0, saved);
      foodList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _analytics.quickCheckAddedToLog();
      _analytics.foodLogged('quick_check');
      // Ownership of the photo passes to the entry — clear it without
      // deleting, or the saved log would lose its image.
      quickCheckImageUrl.value = null;
      quickCheckImageLocalPath.value = null;
      return true;
    } catch (error) {
      Get.snackbar('Food', '$error');
      return false;
    } finally {
      isQuickChecking.value = false;
    }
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
