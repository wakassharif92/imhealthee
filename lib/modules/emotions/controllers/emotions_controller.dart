import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/session_service.dart';
import '../../../data/models/emotion_check_in_model.dart';
import '../../../data/repositories/emotions_repository.dart';
import '../../ai/controllers/ai_controller.dart';

class EmotionsController extends GetxController {
  final _repository = Get.find<EmotionsRepository>();
  final _session = Get.find<SessionService>();
  final _aiController = Get.find<AIController>();
  final _developerGallery = Get.find<DeveloperGalleryService>();
  Worker? _profileWorker;

  final checkIns = <EmotionCheckInModel>[].obs;
  final selectedEmotion = 'Sad'.obs;
  final intensity = 5.0.obs;
  final aiAdvice = ''.obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final reasonController = TextEditingController();

  List<String> get emotions => const [
        'Sad',
        'Angry',
        'Anxious',
        'Stressed',
        'Lonely',
        'Tired',
        'Unmotivated',
        'Overwhelmed',
        'Confused',
        'Happy',
        'Grateful',
        'Custom',
      ];

  @override
  void onInit() {
    super.onInit();
    _profileWorker = ever<String?>(
      _session.activeProfileId,
      (_) => loadCheckIns(),
    );
    loadCheckIns();
  }

  Future<void> loadCheckIns() async {
    if (_developerGallery.isPreviewing.value) return;
    final ids = _activeIds(showMessage: false);
    if (ids == null) {
      checkIns.clear();
      return;
    }
    isLoading.value = true;
    try {
      checkIns.assignAll(
        await _repository.getCheckIns(
          userId: ids.userId,
          profileId: ids.profileId,
        ),
      );
    } catch (error) {
      checkIns.clear();
      Get.snackbar('Emotions Hub', '$error');
    } finally {
      isLoading.value = false;
    }
  }

  /// What the AI step is doing right now, shown in the blocking dialog while
  /// the user waits — the call takes several seconds and a disabled button
  /// alone gave no sign that anything was happening.
  final aiStage = ''.obs;

  Future<void> askAtomAi() async {
    isSubmitting.value = true;
    aiStage.value = 'Reading how you are feeling…';
    try {
      // Stages are time-based rather than tied to real callbacks: there is a
      // single AI request with no intermediate progress to report, so this
      // narrates the wait honestly without pretending to track it.
      final narrator = Timer(const Duration(seconds: 3), () {
        if (isSubmitting.value) {
          aiStage.value = 'Thinking about what might help…';
        }
      });
      final narrator2 = Timer(const Duration(seconds: 8), () {
        if (isSubmitting.value) {
          aiStage.value = 'Putting the response together…';
        }
      });
      try {
        aiAdvice.value = await _aiController.supportEmotion(
          emotion: selectedEmotion.value,
          intensity: intensity.value.round(),
          reason: reasonController.text.trim(),
        );
      } finally {
        narrator.cancel();
        narrator2.cancel();
      }
    } catch (error) {
      Get.snackbar('Emotions Hub', '$error');
    } finally {
      isSubmitting.value = false;
      aiStage.value = '';
    }
  }

  Future<void> saveCheckIn() async {
    final ids = _activeIds();
    if (ids == null) return;
    final advice = aiAdvice.value.trim();
    if (advice.isEmpty) {
      await askAtomAi();
    }
    final finalAdvice = aiAdvice.value.trim();
    if (finalAdvice.isEmpty) {
      return;
    }
    isSubmitting.value = true;
    try {
      final saved = await _repository.addCheckIn(
        userId: ids.userId,
        profileId: ids.profileId,
        emotion: selectedEmotion.value,
        intensity: intensity.value.round(),
        reason: reasonController.text.trim(),
        aiAdvice: finalAdvice,
      );
      checkIns.insert(0, saved);
      Get.find<AnalyticsService>().emotionCheckInSaved();
      clearDraft();
      Get.snackbar('Emotions Hub', 'Check-in saved.');
    } catch (error) {
      Get.snackbar('Emotions Hub', '$error');
    } finally {
      isSubmitting.value = false;
    }
  }

  void clearDraft() {
    selectedEmotion.value = 'Sad';
    intensity.value = 5;
    aiAdvice.value = '';
    reasonController.clear();
  }

  _EmotionIds? _activeIds({bool showMessage = true}) {
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      if (showMessage) {
        Get.snackbar('Emotions Hub', 'Select a profile first.');
      }
      return null;
    }
    return _EmotionIds(userId: userId, profileId: profileId);
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    reasonController.dispose();
    super.onClose();
  }
}

class _EmotionIds {
  const _EmotionIds({
    required this.userId,
    required this.profileId,
  });

  final String userId;
  final String profileId;
}
