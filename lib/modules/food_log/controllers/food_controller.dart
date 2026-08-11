import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/subscription_service.dart';
import '../../../data/repositories/ai_repository.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/repositories/food_repository.dart';

class FoodController extends GetxController {
  static const _pageSize = 10;

  final _foodRepository = Get.find<FoodRepository>();
  final _session = Get.find<SessionService>();
  final _subscriptionService = Get.find<SubscriptionService>();
  final _aiRepository = Get.find<AIRepository>();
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
      Get.snackbar('Food log', 'Please set date and time.');
      return;
    }

    isLoading.value = true;
    try {
      final savedEntry = await _foodRepository.addFood(
        userId: _session.userId.value,
        profileId: _session.activeProfileId.value ?? '',
        text: text,
        imageUrl: selectedImageUrl.value,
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
      await clearSelectedImage(deleteRemote: false);
      Get.back<void>();
      Get.snackbar('Food log', 'Meal saved successfully.');
    } catch (error) {
      Get.snackbar('Food log', '$error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> onTapCamera() async {
    if (isScanningImage.value) {
      return;
    }
    final canUseImage = await _subscriptionService.canUseImageScan();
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
      await _subscriptionService.consumeImageScan();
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
