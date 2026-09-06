import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/uuid_utils.dart';
import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/session_service.dart';
import '../../../data/models/analysis_model.dart';
import '../../../data/models/meal_plan_model.dart';
import '../../../data/repositories/meal_plan_repository.dart';
import '../../ai/controllers/ai_controller.dart';
import '../../food_log/controllers/food_controller.dart';

class MealPlanController extends GetxController {
  final _repository = Get.find<MealPlanRepository>();
  final _session = Get.find<SessionService>();
  final _aiController = Get.find<AIController>();
  final _developerGallery = Get.find<DeveloperGalleryService>();
  final _notifications = Get.find<NotificationService>();
  Worker? _profileWorker;

  final plans = <MealPlanModel>[].obs;
  final itemLogs = <MealPlanItemLogModel>[].obs;
  final draftItems = <MealPlanItemModel>[].obs;
  final isLoading = false.obs;
  final isSaving = false.obs;
  final isReviewing = false.obs;
  final checkingPlanId = RxnString();
  final deletingPlanId = RxnString();
  final selectedPurpose = 'Healthy diet'.obs;
  final aiReview = ''.obs;
  final editingPlanId = RxnString();
  DateTime? _editingPlanCreatedAt;

  final titleController = TextEditingController();
  final notesController = TextEditingController();
  final mealDescriptionController = TextEditingController();
  final selectedMealType = 'Breakfast'.obs;
  final selectedMealTime = const TimeOfDay(hour: 8, minute: 0).obs;
  final selectedMealDayScope = 'Every day'.obs;
  final selectedCustomDays = <int>{}.obs;
  final mealReminderEnabled = true.obs;
  final editingDraftItemId = RxnString();

  final selectedViewDate =
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)
          .obs;
  final viewMode = 'day'.obs;

  List<String> get dayScopes => const [
        'Every day',
        'Weekdays',
        'Weekends',
        'Custom',
      ];

  bool get isViewingToday => _isSameDay(selectedViewDate.value, DateTime.now());

  bool get isViewingFuture =>
      selectedViewDate.value.isAfter(_dateOnly(DateTime.now()));

  /// Monday through Sunday of the week containing today.
  List<DateTime> get currentWeekDays {
    final today = _dateOnly(DateTime.now());
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return List.generate(7, (index) => monday.add(Duration(days: index)));
  }

  void viewYesterday() {
    viewMode.value = 'day';
    selectedViewDate.value =
        _dateOnly(DateTime.now().subtract(const Duration(days: 1)));
  }

  void viewToday() {
    viewMode.value = 'day';
    selectedViewDate.value = _dateOnly(DateTime.now());
  }

  void viewTomorrow() {
    viewMode.value = 'day';
    selectedViewDate.value =
        _dateOnly(DateTime.now().add(const Duration(days: 1)));
  }

  void viewThisWeek() {
    viewMode.value = 'week';
  }

  void toggleCustomDay(int weekday) {
    if (selectedCustomDays.contains(weekday)) {
      selectedCustomDays.remove(weekday);
    } else {
      selectedCustomDays.add(weekday);
    }
  }

  List<int> get _draftMealDays {
    switch (selectedMealDayScope.value) {
      case 'Weekdays':
        return const [1, 2, 3, 4, 5];
      case 'Weekends':
        return const [6, 7];
      case 'Custom':
        return selectedCustomDays.toList()..sort();
      case 'Every day':
      default:
        return const [];
    }
  }

  List<String> get purposes => const [
        'Healthy diet',
        'Weight loss',
        'Weight gain',
        'Muscle gain',
        'Pregnancy',
        'Diabetes friendly',
        'Blood pressure friendly',
        'Heart healthy',
        'Kids meal plan',
        'Other',
      ];

  List<String> get mealTypes => const [
        'Breakfast',
        'Snack',
        'Lunch',
        'Dinner',
        'Pre-workout',
        'Post-workout',
        'Other',
      ];

  @override
  void onInit() {
    super.onInit();
    _profileWorker = ever<String?>(
      _session.activeProfileId,
      (_) {
        loadMealPlans();
        loadRecentItemLogs();
      },
    );
    loadMealPlans();
    loadRecentItemLogs();
  }

  Future<void> loadMealPlans() async {
    if (_developerGallery.isPreviewing.value) return;
    final ids = _activeIds(showMessage: false);
    if (ids == null) {
      plans.clear();
      return;
    }
    isLoading.value = true;
    try {
      plans.assignAll(
        await _repository.getMealPlans(
          userId: ids.userId,
          profileId: ids.profileId,
        ),
      );
      for (final plan in plans) {
        unawaited(_reconcileMealReminders(plan, previousItems: const []));
      }
    } catch (error) {
      plans.clear();
      Get.snackbar('Meal Plan', '$error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadRecentItemLogs() async {
    final now = DateTime.now();
    await loadItemLogs(
      start: now.subtract(const Duration(days: 29)),
      end: now,
      showMessage: false,
    );
  }

  Future<void> loadItemLogs({
    required DateTime start,
    required DateTime end,
    bool showMessage = true,
  }) async {
    if (_developerGallery.isPreviewing.value) return;
    final ids = _activeIds(showMessage: showMessage);
    if (ids == null) {
      itemLogs.clear();
      return;
    }
    try {
      final logs = await _repository.getItemLogs(
        userId: ids.userId,
        profileId: ids.profileId,
        start: start,
        end: end,
      );
      for (final log in logs) {
        _replaceItemLog(log);
      }
    } catch (error) {
      if (showMessage) {
        Get.snackbar('Meal Plan', '$error');
      }
    }
  }

  Future<void> pickMealTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedMealTime.value,
    );
    if (picked != null) {
      selectedMealTime.value = picked;
    }
  }

  void addDraftMeal() {
    final description = mealDescriptionController.text.trim();
    if (description.isEmpty) {
      Get.snackbar('Meal Plan', 'Write what the user will eat.');
      return;
    }
    final time = selectedMealTime.value;
    final editingId = editingDraftItemId.value;

    if (editingId != null) {
      final index = draftItems.indexWhere((item) => item.id == editingId);
      if (index != -1) {
        draftItems[index] = MealPlanItemModel(
          id: editingId,
          hour: time.hour,
          minute: time.minute,
          mealType: selectedMealType.value,
          description: description,
          days: _draftMealDays,
          reminderEnabled: mealReminderEnabled.value,
        );
      }
    } else {
      draftItems.add(
        MealPlanItemModel(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          hour: time.hour,
          minute: time.minute,
          mealType: selectedMealType.value,
          description: description,
          days: _draftMealDays,
          reminderEnabled: mealReminderEnabled.value,
        ),
      );
    }

    draftItems.sort((a, b) {
      final aMinutes = (a.hour * 60) + a.minute;
      final bMinutes = (b.hour * 60) + b.minute;
      return aMinutes.compareTo(bMinutes);
    });
    _resetMealComposer();
  }

  void startEditingDraftMeal(MealPlanItemModel item) {
    editingDraftItemId.value = item.id;
    selectedMealType.value = item.mealType;
    selectedMealTime.value = item.time;
    mealDescriptionController.text = item.description;
    selectedMealDayScope.value = _scopeForDays(item.days);
    selectedCustomDays
      ..clear()
      ..addAll(item.days);
    mealReminderEnabled.value = item.reminderEnabled;
  }

  void cancelEditingDraftMeal() {
    _resetMealComposer();
  }

  void _resetMealComposer() {
    mealDescriptionController.clear();
    selectedMealType.value = 'Breakfast';
    selectedMealTime.value = const TimeOfDay(hour: 8, minute: 0);
    selectedMealDayScope.value = 'Every day';
    selectedCustomDays.clear();
    mealReminderEnabled.value = true;
    editingDraftItemId.value = null;
  }

  String _scopeForDays(List<int> days) {
    final unique = days.toSet();
    if (unique.isEmpty || unique.length == 7) {
      return 'Every day';
    }
    if (unique.length == 5 && unique.containsAll(const [1, 2, 3, 4, 5])) {
      return 'Weekdays';
    }
    if (unique.length == 2 && unique.containsAll(const [6, 7])) {
      return 'Weekends';
    }
    return 'Custom';
  }

  void removeDraftMeal(MealPlanItemModel item) {
    draftItems.removeWhere((draft) => draft.id == item.id);
    if (editingDraftItemId.value == item.id) {
      _resetMealComposer();
    }
  }

  String statusForToday({
    required String planId,
    required String itemId,
  }) {
    return statusForDate(
      planId: planId,
      itemId: itemId,
      date: DateTime.now(),
    );
  }

  String statusForDate({
    required String planId,
    required String itemId,
    required DateTime date,
  }) {
    final targetDate = _dateOnly(date);
    final log = itemLogs.firstWhereOrNull(
      (item) =>
          item.planId == planId &&
          item.itemId == itemId &&
          _isSameDay(item.logDate, targetDate),
    );
    return log?.status ?? 'pending';
  }

  Future<void> markItemStatus({
    required MealPlanModel plan,
    required MealPlanItemModel item,
    required String status,
    DateTime? date,
  }) async {
    final ids = _activeIds();
    if (ids == null) return;
    try {
      final saved = await _repository.markItemStatus(
        userId: ids.userId,
        profileId: ids.profileId,
        planId: plan.id,
        itemId: item.id,
        logDate: date ?? DateTime.now(),
        status: status,
      );
      _replaceItemLog(saved);
    } catch (error) {
      Get.snackbar('Meal Plan', '$error');
    }
  }

  Future<void> markFollowedWithFoodLogPrompt({
    required MealPlanModel plan,
    required MealPlanItemModel item,
    DateTime? date,
  }) async {
    final targetDate = _dateOnly(date ?? DateTime.now());
    await markItemStatus(
      plan: plan,
      item: item,
      status: 'followed',
      date: targetDate,
    );

    final dayLabel = _isSameDay(targetDate, DateTime.now())
        ? 'today'
        : 'on ${targetDate.day}/${targetDate.month}/${targetDate.year}';

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Add to food log?'),
        content: Text(
          'Add "${item.description}" to your food log $dayLabel?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Add to log'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    if (!Get.isRegistered<FoodController>()) {
      return;
    }
    final added = await Get.find<FoodController>().addQuickFoodEntry(
      item.description,
      loggedAt: DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        item.hour,
        item.minute,
      ),
    );
    if (added) {
      Get.snackbar('Food log', 'Added to your food log.');
    }
  }

  /// Runs the AI check for the meals planned on [date] and stores the result
  /// against that date, so a check run while viewing yesterday stays on
  /// yesterday. Per-meal macro estimates are saved on the plan itself since
  /// a meal's macros do not change with the date it falls on.
  Future<AnalysisModel> checkPlanForDate(MealPlanModel plan, DateTime date) async {
    checkingPlanId.value = plan.id;
    try {
      final itemsForDay =
          plan.items.where((item) => item.appliesOn(date)).toList();
      if (itemsForDay.isEmpty) {
        throw Exception('No meals are planned for this day to check.');
      }

      final result = await _aiController.checkMealPlan(
        plan,
        items: itemsForDay,
        date: date,
      );

      final updatedItems = plan.items.map((item) {
        final estimate = result.itemEstimates[item.id];
        if (estimate == null) {
          return item;
        }
        return item.copyWithEstimates(
          caloriesKcal: estimate.caloriesKcal,
          proteinGrams: estimate.proteinGrams,
          carbsGrams: estimate.carbsGrams,
          fatGrams: estimate.fatGrams,
        );
      }).toList();

      final checks = Map<String, MealPlanDayCheck>.from(plan.aiChecks);
      checks[mealPlanDayKey(date)] = MealPlanDayCheck(
        score: result.score,
        potentialScore: result.potentialScore,
        tag: result.tag,
        review: result.review,
        checkedAt: DateTime.now(),
      );

      final updatedPlan = MealPlanModel(
        id: plan.id,
        userId: plan.userId,
        profileId: plan.profileId,
        title: plan.title,
        purpose: plan.purpose,
        source: plan.source,
        notes: plan.notes,
        aiReview: plan.aiReview,
        items: updatedItems,
        createdAt: plan.createdAt,
        updatedAt: DateTime.now(),
        aiScore: result.score,
        aiPotentialScore: result.potentialScore,
        aiTag: result.tag,
        aiChecks: checks,
      );

      try {
        final saved = await _repository.savePlan(updatedPlan);
        final index = plans.indexWhere((item) => item.id == plan.id);
        if (index != -1) {
          plans[index] = saved;
        }
      } catch (error) {
        // The check itself succeeded — showing it matters more than
        // persisting it, so surface the save problem without throwing away
        // the review the user just paid a credit for.
        Get.snackbar('Meal Plan', 'Check saved locally only: $error');
        final index = plans.indexWhere((item) => item.id == plan.id);
        if (index != -1) {
          plans[index] = updatedPlan;
        }
      }

      return result.analysis;
    } finally {
      checkingPlanId.value = null;
    }
  }

  /// Checks the whole visible week in one call: fills in every meal's macro
  /// estimate, stores a review for each day, and stores the week-level review
  /// under a `week-` key so it sits alongside the per-day ones.
  Future<AnalysisModel> checkPlanForWeek(MealPlanModel plan) async {
    checkingPlanId.value = plan.id;
    try {
      final weekDays = currentWeekDays;
      final result = await _aiController.checkMealPlanWeek(plan, weekDays);

      final updatedItems = plan.items.map((item) {
        final estimate = result.itemEstimates[item.id];
        if (estimate == null) {
          return item;
        }
        return item.copyWithEstimates(
          caloriesKcal: estimate.caloriesKcal,
          proteinGrams: estimate.proteinGrams,
          carbsGrams: estimate.carbsGrams,
          fatGrams: estimate.fatGrams,
        );
      }).toList();

      // A day with nothing planned gets no card — scoring an empty day is
      // noise, and the week review already says what to put there.
      final plannedKeys = weekDays
          .where((day) => plan.items.any((item) => item.appliesOn(day)))
          .map(mealPlanDayKey)
          .toSet();
      final checks = Map<String, MealPlanDayCheck>.from(plan.aiChecks)
        ..addAll(
          Map.fromEntries(
            result.dayChecks.entries
                .where((entry) => plannedKeys.contains(entry.key)),
          ),
        );
      if (weekDays.isNotEmpty) {
        checks[mealPlanWeekKey(weekDays.first)] = result.weekCheck;
      }

      final updatedPlan = MealPlanModel(
        id: plan.id,
        userId: plan.userId,
        profileId: plan.profileId,
        title: plan.title,
        purpose: plan.purpose,
        source: plan.source,
        notes: plan.notes,
        aiReview: plan.aiReview,
        items: updatedItems,
        createdAt: plan.createdAt,
        updatedAt: DateTime.now(),
        aiScore: result.weekCheck.score,
        aiPotentialScore: result.weekCheck.potentialScore,
        aiTag: result.weekCheck.tag,
        aiChecks: checks,
      );

      try {
        final saved = await _repository.savePlan(updatedPlan);
        final index = plans.indexWhere((item) => item.id == plan.id);
        if (index != -1) {
          plans[index] = saved;
        }
      } catch (error) {
        Get.snackbar('Meal Plan', 'Check saved locally only: $error');
        final index = plans.indexWhere((item) => item.id == plan.id);
        if (index != -1) {
          plans[index] = updatedPlan;
        }
      }

      return result.analysis;
    } finally {
      checkingPlanId.value = null;
    }
  }

  Future<List<AnalysisModel>> getPlanChecks(MealPlanModel plan) {
    return _aiController.getMealPlanChecks(plan);
  }

  void startEditingPlan(MealPlanModel plan) {
    editingPlanId.value = plan.id;
    _editingPlanCreatedAt = plan.createdAt;
    titleController.text = plan.title;
    notesController.text = plan.notes;
    selectedPurpose.value = plan.purpose;
    aiReview.value = plan.aiReview;
    draftItems.assignAll(plan.items);
  }

  Future<void> confirmDeletePlan(MealPlanModel plan) async {
    if (deletingPlanId.value != null) {
      return;
    }

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete meal plan?'),
        content: Text(
          '"${plan.title}" and its followed/skipped history will be permanently deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            style: FilledButton.styleFrom(
              backgroundColor: Get.theme.colorScheme.error,
              foregroundColor: Get.theme.colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    deletingPlanId.value = plan.id;
    try {
      await _repository.deleteMealPlan(plan.id);
      plans.removeWhere((item) => item.id == plan.id);
      itemLogs.removeWhere((log) => log.planId == plan.id);
      if (editingPlanId.value == plan.id) {
        clearDraft();
      }
      unawaited(_cancelMealReminders(plan));
      Get.snackbar('Meal Plan', 'Meal plan deleted.');
    } catch (error) {
      Get.snackbar('Meal Plan', '$error');
    } finally {
      deletingPlanId.value = null;
    }
  }

  Future<void> saveMealPlan() async {
    final ids = _activeIds();
    if (ids == null) return;
    if (draftItems.isEmpty) {
      Get.snackbar('Meal Plan', 'Add at least one meal.');
      return;
    }
    final title = titleController.text.trim().isEmpty
        ? '${selectedPurpose.value} meal plan'
        : titleController.text.trim();
    final editingId = editingPlanId.value;
    isSaving.value = true;
    try {
      final saved = editingId == null
          ? await _repository.addMealPlan(
              userId: ids.userId,
              profileId: ids.profileId,
              title: title,
              purpose: selectedPurpose.value,
              source: 'custom',
              notes: notesController.text.trim(),
              aiReview: aiReview.value,
              items: draftItems.toList(),
            )
          : await _repository.updateMealPlan(
              id: editingId,
              userId: ids.userId,
              profileId: ids.profileId,
              title: title,
              purpose: selectedPurpose.value,
              source: 'custom',
              notes: notesController.text.trim(),
              aiReview: aiReview.value,
              items: draftItems.toList(),
              createdAt: _editingPlanCreatedAt ?? DateTime.now(),
            );

      List<MealPlanItemModel> previousItems = const [];
      if (editingId == null) {
        plans.insert(0, saved);
      } else {
        final index = plans.indexWhere((item) => item.id == editingId);
        if (index != -1) {
          previousItems = plans[index].items;
          plans[index] = saved;
        }
      }
      unawaited(_reconcileMealReminders(saved, previousItems: previousItems));
      clearDraft();
      Get.back<void>();
      Get.snackbar(
        'Meal Plan',
        editingId == null ? 'Meal plan saved.' : 'Meal plan updated.',
      );
      unawaited(_notifications.requestPermission());
    } catch (error) {
      Get.snackbar('Meal Plan', '$error');
    } finally {
      isSaving.value = false;
    }
  }

  void clearDraft() {
    titleController.clear();
    notesController.clear();
    draftItems.clear();
    aiReview.value = '';
    selectedPurpose.value = 'Healthy diet';
    _resetMealComposer();
    editingPlanId.value = null;
    _editingPlanCreatedAt = null;
  }

  void _replaceItemLog(MealPlanItemLogModel log) {
    final index = itemLogs.indexWhere(
      (item) =>
          item.userId == log.userId &&
          item.profileId == log.profileId &&
          item.planId == log.planId &&
          item.itemId == log.itemId &&
          _isSameDay(item.logDate, log.logDate),
    );
    if (index == -1) {
      itemLogs.add(log);
    } else {
      itemLogs[index] = log;
    }
    itemLogs.refresh();
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  bool _isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  _MealPlanIds? _activeIds({bool showMessage = true}) {
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      if (showMessage) {
        Get.snackbar('Meal Plan', 'Select a profile first.');
      }
      return null;
    }
    if (!UuidUtils.isUuid(userId) || !UuidUtils.isUuid(profileId)) {
      if (showMessage) {
        Get.snackbar(
          'Meal Plan',
          'Please log out and sign in again to refresh your account session.',
        );
      }
      return null;
    }
    return _MealPlanIds(userId: userId, profileId: profileId);
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    titleController.dispose();
    notesController.dispose();
    mealDescriptionController.dispose();
    super.onClose();
  }

  static int _mealDailyNotificationId(String planId, String itemId) =>
      NotificationService.idFor('meal-$planId-$itemId');

  static int _mealWeeklyNotificationId(String planId, String itemId, int weekday) =>
      NotificationService.idFor('meal-$planId-$itemId-day$weekday');

  static Iterable<int> _allMealNotificationIdsFor(String planId, String itemId) sync* {
    yield _mealDailyNotificationId(planId, itemId);
    for (var weekday = 1; weekday <= 7; weekday++) {
      yield _mealWeeklyNotificationId(planId, itemId, weekday);
    }
  }

  Future<void> _scheduleMealItemReminder(
    MealPlanModel plan,
    MealPlanItemModel item,
  ) async {
    // Clear any previously scheduled ids first — an item can switch between
    // "every day" and specific weekdays across edits, which changes which
    // ids are actually in use.
    await _notifications.cancelAllForIds(
      _allMealNotificationIdsFor(plan.id, item.id),
    );
    if (!item.reminderEnabled || !_notifications.mealPlanRemindersEnabled.value) {
      return;
    }
    final title = '${item.mealType} time';
    final body = item.description.isEmpty ? plan.title : item.description;
    if (item.days.isEmpty) {
      await _notifications.scheduleDaily(
        id: _mealDailyNotificationId(plan.id, item.id),
        hour: item.hour,
        minute: item.minute,
        title: title,
        body: body,
        type: NotificationReminderType.mealPlan,
      );
    } else {
      for (final weekday in item.days) {
        await _notifications.scheduleWeekly(
          id: _mealWeeklyNotificationId(plan.id, item.id, weekday),
          weekday: weekday,
          hour: item.hour,
          minute: item.minute,
          title: title,
          body: body,
          type: NotificationReminderType.mealPlan,
        );
      }
    }
  }

  Future<void> _reconcileMealReminders(
    MealPlanModel plan, {
    required List<MealPlanItemModel> previousItems,
  }) async {
    final currentIds = plan.items.map((item) => item.id).toSet();
    final removed = previousItems.where((item) => !currentIds.contains(item.id));
    for (final item in removed) {
      await _notifications.cancelAllForIds(
        _allMealNotificationIdsFor(plan.id, item.id),
      );
    }
    for (final item in plan.items) {
      await _scheduleMealItemReminder(plan, item);
    }
  }

  Future<void> _cancelMealReminders(MealPlanModel plan) async {
    for (final item in plan.items) {
      await _notifications.cancelAllForIds(
        _allMealNotificationIdsFor(plan.id, item.id),
      );
    }
  }

  /// Called by the Notification Settings screen right after a toggle
  /// changes, so already-scheduled reminders reflect the new state
  /// immediately instead of waiting for the next save/load.
  Future<void> reconcileAllMealReminders() async {
    for (final plan in plans) {
      await _reconcileMealReminders(plan, previousItems: const []);
    }
  }
}

class _MealPlanIds {
  const _MealPlanIds({
    required this.userId,
    required this.profileId,
  });

  final String userId;
  final String profileId;
}
