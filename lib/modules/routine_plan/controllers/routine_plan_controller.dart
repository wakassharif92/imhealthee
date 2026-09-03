import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/session_service.dart';
import '../../../data/models/routine_plan_model.dart';
import '../../../data/providers/user_provider.dart';
import '../../../data/repositories/routine_plan_repository.dart';
import '../../ai/controllers/ai_controller.dart';

class RoutinePlanController extends GetxController {
  final _repository = Get.find<RoutinePlanRepository>();
  final _session = Get.find<SessionService>();
  final _aiController = Get.find<AIController>();
  final _developerGallery = Get.find<DeveloperGalleryService>();
  final _userProvider = Get.find<UserProvider>();
  final _notifications = Get.find<NotificationService>();
  Worker? _profileWorker;
  Worker? _draftWorker;
  Timer? _autosaveTimer;

  static const _createStepCount = 2;
  static const createStepLabels = ['Basics', 'Want'];

  final plans = <RoutinePlanModel>[].obs;
  final itemLogs = <RoutineItemLogModel>[].obs;
  final draftItems = <RoutinePlanItemModel>[].obs;
  final isLoading = false.obs;
  final isSaving = false.obs;
  final deletingPlanId = Rxn<String>();
  final editingPlanId = Rxn<String>();
  DateTime? _editingPlanCreatedAt;
  String _editingOriginalContext = '';
  String _editingSource = 'custom';
  final reminderEnabled = true.obs;
  final selectedMode = 'Normal routine'.obs;
  final selectedLifeType = 'Office job'.obs;
  final selectedActivityType = 'Wake up'.obs;
  final selectedActivityTime = const TimeOfDay(hour: 7, minute: 0).obs;
  final selectedActivityEndTime = const TimeOfDay(hour: 8, minute: 0).obs;
  final personalPreferences = <String>[].obs;
  final currentStep = 0.obs;
  final jobStartTime = Rxn<TimeOfDay>();
  final jobEndTime = Rxn<TimeOfDay>();
  final wakeTime = Rxn<TimeOfDay>();
  final napTime = Rxn<TimeOfDay>();
  final sleepTime = Rxn<TimeOfDay>();
  final workingDays = <int>{1, 2, 3, 4, 5}.obs;

  bool get isFirstCreateStep => currentStep.value == 0;
  bool get isLastCreateStep => currentStep.value == _createStepCount - 1;

  static const _weekdayShortNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  String weekdayLabel(int weekday) => _weekdayShortNames[weekday - 1];

  List<int> get offDays => List.generate(7, (index) => index + 1)
      .where((day) => !workingDays.contains(day))
      .toList();

  void toggleWorkingDay(int weekday) {
    if (workingDays.contains(weekday)) {
      workingDays.remove(weekday);
    } else {
      workingDays.add(weekday);
    }
  }

  Future<void> pickJobStartTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: jobStartTime.value ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) {
      jobStartTime.value = picked;
    }
  }

  Future<void> pickJobEndTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: jobEndTime.value ?? const TimeOfDay(hour: 18, minute: 0),
    );
    if (picked != null) {
      jobEndTime.value = picked;
    }
  }

  Future<void> pickWakeTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: wakeTime.value ?? const TimeOfDay(hour: 7, minute: 0),
    );
    if (picked != null) {
      wakeTime.value = picked;
    }
  }

  Future<void> pickNapTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: napTime.value ?? const TimeOfDay(hour: 14, minute: 0),
    );
    if (picked != null) {
      napTime.value = picked;
    }
  }

  Future<void> pickSleepTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: sleepTime.value ?? const TimeOfDay(hour: 23, minute: 0),
    );
    if (picked != null) {
      sleepTime.value = picked;
    }
  }

  List<String> get personalPreferenceOptions => const [
        'Exercise',
        'Gym',
        'Reading',
        'Meditation',
        'Journaling',
        'Stretching',
        'Brush teeth',
        'Shower/Bath',
        'Skin care',
        'Family time',
        'Screen-free time',
        'Music',
      ];

  void togglePreferenceOption(String label) {
    if (personalPreferences.contains(label)) {
      personalPreferences.remove(label);
    } else {
      personalPreferences.add(label);
    }
  }

  void addCustomPreference() {
    final value = customPreferenceController.text.trim();
    if (value.isEmpty) {
      return;
    }
    final alreadyAdded = personalPreferences
        .any((item) => item.toLowerCase() == value.toLowerCase());
    if (!alreadyAdded) {
      personalPreferences.add(value);
    }
    customPreferenceController.clear();
  }

  void removePreference(String value) {
    personalPreferences.remove(value);
  }

  final titleController = TextEditingController();
  final customPreferenceController = TextEditingController();
  final goalController = TextEditingController();
  final constraintsController = TextEditingController();
  final activityTitleController = TextEditingController();
  final activityNotesController = TextEditingController();

  List<String> get modes => const [
        'Normal routine',
        'Weekend routine',
        'Holiday routine',
        'Exam mode',
        'Travel mode',
        'Recovery routine',
        'Night shift routine',
        'Custom mode',
      ];

  List<String> get lifeTypes => const [
        'Office job',
        'Remote job',
        'Hybrid job',
        'Business',
        'Student',
        'Stays at home',
        'Shift work',
        'Other',
      ];

  List<String> get activityTypes => const [
        'Wake up',
        'Morning routine',
        'Brush teeth',
        'Shave',
        'Legs shave',
        'Skin care',
        'Sleep',
        'Night routine',
        'Work',
        'Meal',
        'Exercise',
        'Reading',
        'Study',
        'Family',
        'Relax',
        'Medicine',
        'Custom',
      ];

  @override
  void onInit() {
    super.onInit();
    _profileWorker = ever<String?>(
      _session.activeProfileId,
      (_) {
        loadRoutinePlans();
        loadRecentItemLogs();
      },
    );
    loadRoutinePlans();
    loadRecentItemLogs();

    _draftWorker = everAll([
      reminderEnabled,
      selectedMode,
      selectedLifeType,
      selectedActivityType,
      selectedActivityTime,
      selectedActivityEndTime,
      personalPreferences,
      currentStep,
      draftItems,
      editingPlanId,
      jobStartTime,
      jobEndTime,
      wakeTime,
      napTime,
      sleepTime,
      workingDays,
    ], (_) => _persistDraft());

    for (final field in [
      titleController,
      customPreferenceController,
      goalController,
      constraintsController,
      activityTitleController,
      activityNotesController,
    ]) {
      field.addListener(_scheduleAutosave);
    }
  }

  /// Restores an in-progress draft for the create-routine sheet, or resets
  /// to a blank form/step if none exists.
  void beginCreateFlow() {
    if (!_restoreDraft()) {
      clearDraft();
    }
  }

  void nextStep() {
    if (currentStep.value < _createStepCount - 1) {
      currentStep.value++;
    }
  }

  void previousStep() {
    if (currentStep.value > 0) {
      currentStep.value--;
    }
  }

  void goToStep(int step) {
    currentStep.value = step.clamp(0, _createStepCount - 1);
  }

  Future<void> loadRoutinePlans() async {
    if (_developerGallery.isPreviewing.value) return;
    final ids = _activeIds(showMessage: false);
    if (ids == null) {
      plans.clear();
      return;
    }
    isLoading.value = true;
    try {
      plans.assignAll(
        await _repository.getRoutinePlans(
          userId: ids.userId,
          profileId: ids.profileId,
        ),
      );
      for (final plan in plans) {
        unawaited(
          plan.isActive
              ? _reconcilePlanReminders(plan, previousItems: const [])
              : _cancelPlanReminders(plan),
        );
      }
    } catch (error) {
      plans.clear();
      Get.snackbar('Routine Plan', '$error');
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
        Get.snackbar('Routine Plan', '$error');
      }
    }
  }

  Future<void> pickActivityTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedActivityTime.value,
    );
    if (picked != null) {
      selectedActivityTime.value = picked;
    }
  }

  Future<void> pickActivityEndTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedActivityEndTime.value,
    );
    if (picked != null) {
      selectedActivityEndTime.value = picked;
    }
  }

  void addDraftActivity() {
    final title = activityTitleController.text.trim();
    final notes = activityNotesController.text.trim();
    final finalTitle = title.isEmpty ? selectedActivityType.value : title;
    final time = selectedActivityTime.value;
    final endTime = selectedActivityEndTime.value;
    draftItems.add(
      RoutinePlanItemModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        hour: time.hour,
        minute: time.minute,
        endHour: endTime.hour,
        endMinute: endTime.minute,
        activityType: selectedActivityType.value,
        title: finalTitle,
        notes: notes,
        reminderEnabled: reminderEnabled.value,
      ),
    );
    draftItems.sort((a, b) {
      final aMinutes = (a.hour * 60) + a.minute;
      final bMinutes = (b.hour * 60) + b.minute;
      return aMinutes.compareTo(bMinutes);
    });
    activityTitleController.clear();
    activityNotesController.clear();
  }

  void removeDraftActivity(RoutinePlanItemModel item) {
    draftItems.removeWhere((draft) => draft.id == item.id);
  }

  Future<String> reviewSavedPlan(RoutinePlanModel plan) {
    return _aiController.reviewRoutinePlan(
      mode: plan.mode,
      context: plan.context,
      items: plan.items,
    );
  }

  void startEditingPlan(RoutinePlanModel plan) {
    clearDraft();
    editingPlanId.value = plan.id;
    _editingPlanCreatedAt = plan.createdAt;
    _editingOriginalContext = plan.context;
    _editingSource = plan.source.isEmpty ? 'custom' : plan.source;
    titleController.text = plan.title;
    selectedMode.value = modes.contains(plan.mode) ? plan.mode : modes.first;
    draftItems.assignAll(plan.items);
  }

  bool _preferencesTouched() {
    final defaultWorkingDays =
        workingDays.length == 5 && workingDays.containsAll(const [1, 2, 3, 4, 5]);
    return jobStartTime.value != null ||
        jobEndTime.value != null ||
        wakeTime.value != null ||
        napTime.value != null ||
        sleepTime.value != null ||
        !defaultWorkingDays ||
        goalController.text.trim().isNotEmpty ||
        constraintsController.text.trim().isNotEmpty ||
        personalPreferences.isNotEmpty;
  }

  Future<void> saveRoutinePlan() async {
    final ids = _activeIds();
    if (ids == null) return;
    if (draftItems.isEmpty) {
      Get.snackbar('Routine Plan', 'Add at least one routine activity.');
      return;
    }
    final title = titleController.text.trim().isEmpty
        ? selectedMode.value
        : titleController.text.trim();
    final editingId = editingPlanId.value;
    isSaving.value = true;
    try {
      final RoutinePlanModel saved;
      if (editingId != null) {
        final context =
            _preferencesTouched() ? _routineContext() : _editingOriginalContext;
        saved = await _repository.updateRoutinePlan(
          id: editingId,
          userId: ids.userId,
          profileId: ids.profileId,
          title: title,
          mode: selectedMode.value,
          source: _editingSource,
          context: context,
          aiSuggestion: '',
          items: draftItems.toList(),
          isActive: true,
          createdAt: _editingPlanCreatedAt ?? DateTime.now(),
        );
        final index = plans.indexWhere((item) => item.id == editingId);
        final oldItems = index == -1 ? const <RoutinePlanItemModel>[] : plans[index].items;
        if (index == -1) {
          plans.insert(0, saved);
        } else {
          plans[index] = saved;
        }
        unawaited(_reconcilePlanReminders(saved, previousItems: oldItems));
      } else {
        saved = await _repository.addRoutinePlan(
          userId: ids.userId,
          profileId: ids.profileId,
          title: title,
          mode: selectedMode.value,
          source: 'custom',
          context: _routineContext(),
          aiSuggestion: '',
          items: draftItems.toList(),
          isActive: true,
        );
        plans.insert(0, saved);
        unawaited(_reconcilePlanReminders(saved, previousItems: const []));
      }
      clearDraft();
      _discardDraft();
      Get.back<void>();
      Get.snackbar(
        'Routine Plan',
        editingId != null ? 'Routine updated.' : 'Routine saved.',
      );
      unawaited(_notifications.requestPermission());
    } catch (error) {
      Get.snackbar('Routine Plan', '$error');
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> confirmDeletePlan(RoutinePlanModel plan) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete routine plan?'),
        content: Text(
          'This will permanently delete "${plan.title}" and its history. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    deletingPlanId.value = plan.id;
    try {
      await _repository.deleteRoutinePlan(plan.id);
      plans.removeWhere((item) => item.id == plan.id);
      itemLogs.removeWhere((log) => log.planId == plan.id);
      unawaited(_cancelPlanReminders(plan));
      Get.snackbar('Routine Plan', 'Routine deleted.');
    } catch (error) {
      Get.snackbar('Routine Plan', '$error');
    } finally {
      deletingPlanId.value = null;
    }
  }

  String statusForToday({
    required String planId,
    required String itemId,
  }) {
    final targetDate = _dateOnly(DateTime.now());
    final log = itemLogs.firstWhereOrNull(
      (item) =>
          item.planId == planId &&
          item.itemId == itemId &&
          _isSameDay(item.logDate, targetDate),
    );
    return log?.status ?? 'pending';
  }

  Future<void> markItemStatus({
    required RoutinePlanModel plan,
    required RoutinePlanItemModel item,
    required String status,
  }) async {
    final ids = _activeIds();
    if (ids == null) return;
    try {
      final saved = await _repository.markItemStatus(
        userId: ids.userId,
        profileId: ids.profileId,
        planId: plan.id,
        itemId: item.id,
        logDate: DateTime.now(),
        status: status,
      );
      _replaceItemLog(saved);
      unawaited(_syncNudgeForItemToday(plan, item));
    } catch (error) {
      Get.snackbar('Routine Plan', '$error');
    }
  }

  void clearDraft() {
    titleController.clear();
    customPreferenceController.clear();
    goalController.clear();
    constraintsController.clear();
    activityTitleController.clear();
    activityNotesController.clear();
    draftItems.clear();
    personalPreferences.clear();
    reminderEnabled.value = true;
    selectedMode.value = 'Normal routine';
    selectedLifeType.value = 'Office job';
    selectedActivityType.value = 'Wake up';
    jobStartTime.value = null;
    jobEndTime.value = null;
    wakeTime.value = null;
    napTime.value = null;
    sleepTime.value = null;
    workingDays
      ..clear()
      ..addAll(const [1, 2, 3, 4, 5]);
    selectedActivityTime.value = const TimeOfDay(hour: 7, minute: 0);
    selectedActivityEndTime.value = const TimeOfDay(hour: 8, minute: 0);
    currentStep.value = 0;
    editingPlanId.value = null;
    _editingPlanCreatedAt = null;
    _editingOriginalContext = '';
    _editingSource = 'custom';
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 500), _persistDraft);
  }

  void _persistDraft() {
    final data = <String, dynamic>{
      'step': currentStep.value,
      'reminderEnabled': reminderEnabled.value,
      'selectedMode': selectedMode.value,
      'selectedLifeType': selectedLifeType.value,
      'selectedActivityType': selectedActivityType.value,
      'activityHour': selectedActivityTime.value.hour,
      'activityMinute': selectedActivityTime.value.minute,
      'activityEndHour': selectedActivityEndTime.value.hour,
      'activityEndMinute': selectedActivityEndTime.value.minute,
      'personalPreferences': personalPreferences.toList(),
      'customPreferenceDraft': customPreferenceController.text,
      'title': titleController.text,
      'jobStartHour': jobStartTime.value?.hour,
      'jobStartMinute': jobStartTime.value?.minute,
      'jobEndHour': jobEndTime.value?.hour,
      'jobEndMinute': jobEndTime.value?.minute,
      'wakeHour': wakeTime.value?.hour,
      'wakeMinute': wakeTime.value?.minute,
      'napHour': napTime.value?.hour,
      'napMinute': napTime.value?.minute,
      'sleepHour': sleepTime.value?.hour,
      'sleepMinute': sleepTime.value?.minute,
      'workingDays': workingDays.toList(),
      'goal': goalController.text,
      'constraints': constraintsController.text,
      'activityTitle': activityTitleController.text,
      'activityNotes': activityNotesController.text,
      'editingPlanId': editingPlanId.value,
      'editingCreatedAt': _editingPlanCreatedAt?.toIso8601String(),
      'editingOriginalContext': _editingOriginalContext,
      'editingSource': _editingSource,
      'items': draftItems.map((item) => item.toJson()).toList(),
    };
    unawaited(_userProvider.prefs.setString(_draftPrefsKey(), jsonEncode(data)));
  }

  bool _restoreDraft() {
    final raw = _userProvider.prefs.getString(_draftPrefsKey());
    if (raw == null || raw.isEmpty) {
      return false;
    }
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      currentStep.value =
          _intFromJson(data['step']).clamp(0, _createStepCount - 1);
      reminderEnabled.value = data['reminderEnabled'] != false;
      selectedMode.value = '${data['selectedMode'] ?? selectedMode.value}';
      selectedLifeType.value =
          '${data['selectedLifeType'] ?? selectedLifeType.value}';
      selectedActivityType.value =
          '${data['selectedActivityType'] ?? selectedActivityType.value}';
      selectedActivityTime.value = TimeOfDay(
        hour: _intFromJson(data['activityHour'], fallback: 7),
        minute: _intFromJson(data['activityMinute']),
      );
      selectedActivityEndTime.value = TimeOfDay(
        hour: _intFromJson(data['activityEndHour'], fallback: 8),
        minute: _intFromJson(data['activityEndMinute']),
      );
      final rawPrefs = data['personalPreferences'];
      personalPreferences.assignAll(
        rawPrefs is List
            ? rawPrefs.map((item) => '$item').toList()
            : const <String>[],
      );
      customPreferenceController.text = '${data['customPreferenceDraft'] ?? ''}';
      titleController.text = '${data['title'] ?? ''}';
      jobStartTime.value = _timeFromJson(data['jobStartHour'], data['jobStartMinute']);
      jobEndTime.value = _timeFromJson(data['jobEndHour'], data['jobEndMinute']);
      wakeTime.value = _timeFromJson(data['wakeHour'], data['wakeMinute']);
      napTime.value = _timeFromJson(data['napHour'], data['napMinute']);
      sleepTime.value = _timeFromJson(data['sleepHour'], data['sleepMinute']);
      final rawWorkingDays = data['workingDays'];
      workingDays
        ..clear()
        ..addAll(
          rawWorkingDays is List
              ? rawWorkingDays.map((item) => _intFromJson(item)).toSet()
              : const {1, 2, 3, 4, 5},
        );
      goalController.text = '${data['goal'] ?? ''}';
      constraintsController.text = '${data['constraints'] ?? ''}';
      activityTitleController.text = '${data['activityTitle'] ?? ''}';
      activityNotesController.text = '${data['activityNotes'] ?? ''}';
      editingPlanId.value = data['editingPlanId'] as String?;
      final editingCreatedAtRaw = data['editingCreatedAt'];
      _editingPlanCreatedAt = editingCreatedAtRaw is String
          ? DateTime.tryParse(editingCreatedAtRaw)
          : null;
      _editingOriginalContext = '${data['editingOriginalContext'] ?? ''}';
      _editingSource = '${data['editingSource'] ?? 'custom'}';
      final rawItems = data['items'];
      draftItems.assignAll(
        rawItems is List
            ? rawItems
                .whereType<Map>()
                .map(
                  (item) =>
                      RoutinePlanItemModel.fromJson(item.cast<String, dynamic>()),
                )
                .toList()
            : const <RoutinePlanItemModel>[],
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  void _discardDraft() {
    unawaited(_userProvider.prefs.remove(_draftPrefsKey()));
  }

  String _draftPrefsKey() {
    final profileId = _session.activeProfileId.value;
    final scope = (profileId == null || profileId.isEmpty) ? 'default' : profileId;
    return 'routine_draft_v1_$scope';
  }

  TimeOfDay? _timeFromJson(dynamic hour, dynamic minute) {
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: _intFromJson(hour), minute: _intFromJson(minute));
  }

  int _intFromJson(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? fallback;
  }

  String _formatTime(TimeOfDay? time) {
    if (time == null) return '';
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  String _daysLabel(Iterable<int> days) {
    final sorted = days.toList()..sort();
    if (sorted.isEmpty) return '';
    return sorted.map(weekdayLabel).join(', ');
  }

  String _routineContext() {
    final jobTiming = jobStartTime.value == null && jobEndTime.value == null
        ? ''
        : '${_formatTime(jobStartTime.value)} to ${_formatTime(jobEndTime.value)}';
    final sleepPref = wakeTime.value == null &&
            napTime.value == null &&
            sleepTime.value == null
        ? ''
        : [
            if (wakeTime.value != null) 'wake ${_formatTime(wakeTime.value)}',
            if (napTime.value != null) 'nap ${_formatTime(napTime.value)}',
            if (sleepTime.value != null) 'sleep ${_formatTime(sleepTime.value)}',
          ].join(', ');
    return [
      'Life type: ${selectedLifeType.value}',
      'Job/work timing: $jobTiming',
      'Working days: ${_daysLabel(workingDays)}',
      'Off days: ${_daysLabel(offDays)}',
      'Sleep/wake preference: $sleepPref',
      'Goal: ${goalController.text.trim()}',
      'Constraints: ${constraintsController.text.trim()}',
      'Personal preferences: ${personalPreferences.isEmpty ? "" : personalPreferences.join(", ")}',
    ].where((line) => !line.endsWith(': ')).join('\n');
  }

  void _replaceItemLog(RoutineItemLogModel log) {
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

  _RoutinePlanIds? _activeIds({bool showMessage = true}) {
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      if (showMessage) {
        Get.snackbar('Routine Plan', 'Select a profile first.');
      }
      return null;
    }
    return _RoutinePlanIds(userId: userId, profileId: profileId);
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    _draftWorker?.dispose();
    _autosaveTimer?.cancel();
    titleController.dispose();
    customPreferenceController.dispose();
    goalController.dispose();
    constraintsController.dispose();
    activityTitleController.dispose();
    activityNotesController.dispose();
    super.onClose();
  }

  static const _missedNudgeDelay = Duration(minutes: 45);

  static int _itemNotificationId(String planId, String itemId) =>
      NotificationService.idFor('routine-$planId-$itemId');

  static int _nudgeNotificationId(String planId, String itemId, DateTime date) =>
      NotificationService.idFor(
        'routine-nudge-$planId-$itemId-${date.year}-${date.month}-${date.day}',
      );

  Future<void> _reconcilePlanReminders(
    RoutinePlanModel plan, {
    required List<RoutinePlanItemModel> previousItems,
  }) async {
    final currentIds = plan.items.map((item) => item.id).toSet();
    final removed = previousItems.where((item) => !currentIds.contains(item.id));
    for (final item in removed) {
      await _notifications.cancel(_itemNotificationId(plan.id, item.id));
      await _notifications.cancel(
        _nudgeNotificationId(plan.id, item.id, DateTime.now()),
      );
    }
    for (final item in plan.items) {
      final id = _itemNotificationId(plan.id, item.id);
      if (!item.reminderEnabled || !_notifications.routineRemindersEnabled.value) {
        await _notifications.cancel(id);
      } else {
        await _notifications.scheduleDaily(
          id: id,
          hour: item.hour,
          minute: item.minute,
          title: item.title,
          body: '${item.activityType} — ${plan.title}',
          type: NotificationReminderType.routine,
        );
      }
      await _syncNudgeForItemToday(plan, item);
    }
  }

  Future<void> _cancelPlanReminders(RoutinePlanModel plan) async {
    for (final item in plan.items) {
      await _notifications.cancel(_itemNotificationId(plan.id, item.id));
      await _notifications.cancel(
        _nudgeNotificationId(plan.id, item.id, DateTime.now()),
      );
    }
  }

  /// Re-evaluates whether today's "still not done" nudge should be pending
  /// for [item] and (re)schedules or cancels it accordingly. Called after
  /// every reminder reconcile and every time an item's status changes, so
  /// marking something done immediately cancels its pending nudge.
  Future<void> _syncNudgeForItemToday(
    RoutinePlanModel plan,
    RoutinePlanItemModel item,
  ) async {
    final today = DateTime.now();
    final nudgeId = _nudgeNotificationId(plan.id, item.id, today);

    if (!item.reminderEnabled ||
        !_notifications.routineRemindersEnabled.value ||
        !_notifications.routineMissedNudgeEnabled.value) {
      await _notifications.cancel(nudgeId);
      return;
    }
    if (statusForToday(planId: plan.id, itemId: item.id) == 'done') {
      await _notifications.cancel(nudgeId);
      return;
    }
    final nudgeTime = DateTime(
      today.year,
      today.month,
      today.day,
      item.hour,
      item.minute,
    ).add(_missedNudgeDelay);
    if (nudgeTime.isBefore(today)) {
      await _notifications.cancel(nudgeId);
      return;
    }
    await _notifications.scheduleOnceAt(
      id: nudgeId,
      dateTime: nudgeTime,
      title: 'Still haven\'t done "${item.title}"?',
      body: 'You marked this pending earlier today — check it off if you\'ve done it.',
      type: NotificationReminderType.routine,
    );
  }

  /// Called by the Notification Settings screen right after a toggle
  /// changes, so already-scheduled reminders reflect the new state
  /// immediately instead of waiting for the next save/load.
  Future<void> reconcileAllReminders() async {
    for (final plan in plans) {
      if (plan.isActive) {
        await _reconcilePlanReminders(plan, previousItems: const []);
      } else {
        await _cancelPlanReminders(plan);
      }
    }
  }
}

class _RoutinePlanIds {
  const _RoutinePlanIds({
    required this.userId,
    required this.profileId,
  });

  final String userId;
  final String profileId;
}
