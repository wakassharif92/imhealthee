import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/session_service.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/repositories/food_repository.dart';

class FoodController extends GetxController {
  static const _pageSize = 10;

  final _foodRepository = Get.find<FoodRepository>();
  final _session = Get.find<SessionService>();
  Worker? _profileWorker;

  final foodList = <FoodEntryModel>[].obs;
  final isLoading = false.obs;
  final visibleSectionCount = _pageSize.obs;
  final isLoadingMore = false.obs;
  final textController = TextEditingController();
  final useManualTime = false.obs;
  final manualLoggedAt = Rxn<DateTime>();

  void setUseManualTime(bool value) {
    useManualTime.value = value;
    if (!value) {
      clearManualLoggedTime();
    }
  }

  Future<void> pickManualLoggedTime(BuildContext context) async {
    final now = DateTime.now();
    final initial = manualLoggedAt.value ?? now;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (picked == null) {
      return;
    }

    manualLoggedAt.value = DateTime(
      now.year,
      now.month,
      now.day,
      picked.hour,
      picked.minute,
    );
  }

  void clearManualLoggedTime() {
    manualLoggedAt.value = null;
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
    final profileId = _session.activeProfileId.value;
    if (profileId == null || profileId.isEmpty) {
      foodList.clear();
      visibleSectionCount.value = _pageSize;
      return;
    }
    isLoading.value = true;
    try {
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

  Future<void> addFood() async {
    final text = textController.text.trim();
    if (text.isEmpty) {
      Get.snackbar('Food log', 'Please add what you have eaten.');
      return;
    }
    if (useManualTime.value && manualLoggedAt.value == null) {
      Get.snackbar('Food log', 'Please set manual time.');
      return;
    }

    isLoading.value = true;
    try {
      final savedEntry = await _foodRepository.addFood(
        userId: _session.userId.value,
        profileId: _session.activeProfileId.value ?? '',
        text: text,
        imageUrl: null,
        visibility: AppConstants.visibilityPrivate,
        createdAt: useManualTime.value ? manualLoggedAt.value : null,
      );
      final activeProfileId = _session.activeProfileId.value ?? '';
      if (savedEntry.profileId == activeProfileId) {
        foodList.insert(0, savedEntry);
        foodList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      textController.clear();
      setUseManualTime(false);
      clearManualLoggedTime();
      Get.back<void>();
      Get.snackbar('Food log', 'Meal saved successfully.');
    } catch (error) {
      Get.snackbar('Food log', '$error');
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    textController.dispose();
    super.onClose();
  }
}
