import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/utils/uuid_utils.dart';
import '../../../data/models/health_hub_models.dart';
import '../../../data/repositories/health_hub_repository.dart';

class HealthHubController extends GetxController {
  final _repository = Get.find<HealthHubRepository>();
  final _session = Get.find<SessionService>();
  final _developerGallery = Get.find<DeveloperGalleryService>();
  final _notifications = Get.find<NotificationService>();
  AnalyticsService get _analytics => Get.find<AnalyticsService>();
  final _imagePicker = ImagePicker();
  Worker? _profileWorker;

  final medicines = <MedicineReminderModel>[].obs;
  final vitals = <VitalReadingModel>[].obs;
  final vitalReminders = <VitalReminderModel>[].obs;
  final healthReminders = <HealthReminderModel>[].obs;
  final appointments = <DoctorAppointmentModel>[].obs;
  final notes = <HealthRecordNoteModel>[].obs;
  final medicineIntakeLogs = <MedicineIntakeLogModel>[].obs;
  final asNeededLogs = <MedicineIntakeLogModel>[].obs;
  final isLoggingAsNeeded = false.obs;
  final isLoading = false.obs;
  final isSaving = false.obs;
  final isLoadingHistory = false.obs;
  final discontinuingMedicineId = RxnString();
  final discontinuingVitalReminderId = RxnString();
  final editingMedicineId = RxnString();
  final editingVitalId = RxnString();
  final editingAppointmentId = RxnString();
  final markingAppointmentId = RxnString();
  final editingNoteId = RxnString();
  final editingVitalReminderId = RxnString();
  MedicineReminderModel? _editingMedicineOriginal;
  VitalReminderModel? _editingVitalReminderOriginal;

  final medicineNameController = TextEditingController();
  final medicineDoseController = TextEditingController();
  final medicineNotesController = TextEditingController();
  final selectedMedicineForm = 'Tablet'.obs;
  final selectedMedicineImagePaths = <String>[].obs;
  final draftDoses = <MedicineDoseModel>[].obs;
  final isCustomFrequency = false.obs;
  // false (default) = doses repeat every day, matching the original
  // behavior. true = each dose fires once on its own specific date — for
  // one-off or short, non-daily schedules like a single injection, or two
  // doses a day apart.
  final isSpecificDateSchedule = false.obs;
  final customDoseCountController = TextEditingController();
  int _doseSequence = 0;

  final vitalValueController = TextEditingController();
  final vitalSecondValueController = TextEditingController();
  final vitalNotesController = TextEditingController();
  final selectedVitalType = 'Blood pressure'.obs;
  final useManualVitalTime = false.obs;
  final manualVitalLoggedAt = Rxn<DateTime>();

  final selectedVitalReminderType = 'Blood pressure'.obs;

  final healthReminderTitleController = TextEditingController();
  final healthReminderNotesController = TextEditingController();
  final selectedHealthReminderCategory = 'Operation / Surgery'.obs;
  final isHealthReminderOneOff = true.obs;
  final healthReminderDate = Rxn<DateTime>();
  final draftHealthReminderDays = <int>{}.obs;
  final draftHealthReminderTimes = <VitalReminderTimeModel>[].obs;
  final editingHealthReminderId = RxnString();
  final togglingHealthReminderId = RxnString();
  int _healthReminderTimeSequence = 0;

  List<String> get healthReminderCategories => const [
        'Operation / Surgery',
        'Medical test',
        'Physiotherapy',
        'Dressing / Wound care',
        'Follow-up',
        'Vaccination',
        'Other',
      ];
  final vitalReminderNotesController = TextEditingController();
  final draftVitalReminderDays = <int>{}.obs;
  final draftVitalReminderTimes = <VitalReminderTimeModel>[].obs;
  int _vitalReminderTimeSequence = 0;

  final doctorNameController = TextEditingController();
  final appointmentReasonController = TextEditingController();
  final appointmentNotesController = TextEditingController();
  final selectedAppointmentAt = Rxn<DateTime>();

  final noteTitleController = TextEditingController();
  final noteBodyController = TextEditingController();
  final selectedNoteType = 'Doctor note'.obs;
  final selectedNoteAttachmentPaths = <String>[].obs;
  final useManualNoteTime = false.obs;
  final manualNoteLoggedAt = Rxn<DateTime>();
  static const maxNoteAttachments = 4;

  List<String> get medicineForms => const [
        'Tablet',
        'Capsule',
        'Liquid',
        'Injection',
        'Inhaler',
        'Drops',
        'Cream',
        'Powder',
        'Sachet',
        'Patch',
        'Spray',
        'Other',
      ];

  List<String> get vitalTypes => const [
        'Blood pressure',
        'Glucose',
        'Temperature',
        'Weight',
        'Oxygen',
        'Pulse',
      ];

  List<String> get noteTypes => const [
        'Doctor note',
        'Doctor recommendation',
        'Lab report',
        'Prescription',
        'Image/report',
        'Other',
      ];

  /// Medicines that run on a schedule — these drive the daily checklist and
  /// the reminders. As-needed medicines are deliberately excluded: they have
  /// no dose times, so a checklist row for them would never be tickable and a
  /// reminder would fire for a medicine taken only occasionally.
  List<MedicineReminderModel> get scheduledMedicines =>
      medicines.where((item) => !item.isAsNeeded).toList();

  List<MedicineReminderModel> get asNeededMedicines =>
      medicines.where((item) => item.isAsNeeded).toList();

  /// Offered as chips on the log sheet. Free text is still allowed — these
  /// exist so the common reasons stay spelled consistently enough to count.
  List<String> get asNeededReasons => const [
        'Fever',
        'Pain',
        'Headache',
        'Allergy',
        'Infection',
        'Nausea',
        'Other',
      ];

  /// Names already logged before, for the log sheet's autocomplete. Keeping
  /// users picking an existing name is what makes "how often" countable —
  /// free typing would scatter the same medicine across several spellings.
  List<String> get asNeededMedicineNames {
    final names = asNeededMedicines.map((item) => item.name).toSet().toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return names;
  }

  int asNeededCountFor(String medicineId, {int days = 30}) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return asNeededLogs
        .where(
          (log) =>
              log.medicineId == medicineId &&
              (log.takenAt ?? log.createdAt).isAfter(cutoff),
        )
        .length;
  }

  List<MedicineIntakeLogModel> asNeededLogsFor(String medicineId) =>
      asNeededLogs.where((log) => log.medicineId == medicineId).toList();

  List<String> get doseLabels => const [
        'Morning',
        'Afternoon',
        'Evening',
        'Night',
        'Custom',
      ];

  @override
  void onInit() {
    super.onInit();
    _profileWorker = ever<String?>(
      _session.activeProfileId,
      (_) => loadHealthHub(),
    );
    loadHealthHub();
  }

  /// Requests notification permission and only then schedules. The result
  /// used to be discarded, so a denied permission meant reminders silently
  /// never fired with nothing shown to the user.
  Future<void> _scheduleAfterPermission(Future<void> Function() schedule) async {
    final granted = await _notifications.requestPermission();
    if (!granted) {
      Get.snackbar(
        'Reminders off',
        'Notifications are blocked for ImHealthee, so this reminder cannot '
        'alert you. Turn notifications on in your phone settings.',
        duration: const Duration(seconds: 6),
      );
      return;
    }
    await schedule();
  }

  Future<void> loadHealthHub() async {
    if (_developerGallery.isPreviewing.value) return;
    final ids = _activeIds(showMessage: false);
    if (ids == null) {
      _clearLists();
      return;
    }

    isLoading.value = true;
    try {
      final bundle = await _repository.fetchAll(
        userId: ids.userId,
        profileId: ids.profileId,
      );
      medicines.assignAll(bundle.medicines);
      vitals.assignAll(bundle.vitals);
      vitalReminders.assignAll(bundle.vitalReminders);
      healthReminders.assignAll(bundle.healthReminders);
      appointments.assignAll(bundle.appointments);
      notes.assignAll(bundle.notes);
      await _loadRecentIntakeLogs(ids);
      await _loadAsNeededLogs(ids);
      unawaited(reconcileMedicineReminders());
      unawaited(reconcileVitalReminders());
      unawaited(reconcileHealthReminders());
      unawaited(reconcileAppointmentReminders());
    } catch (error) {
      _clearLists();
      Get.snackbar('Health Hub', '$error');
    } finally {
      isLoading.value = false;
    }
  }

  /// Loaded over a long window (not the 7 days scheduled logs use) because
  /// the point of these is frequency — "11 times this month" needs the month.
  Future<void> _loadAsNeededLogs(_ActiveHealthIds ids) async {
    final now = DateTime.now();
    try {
      final logs = await _repository.getAsNeededLogs(
        userId: ids.userId,
        profileId: ids.profileId,
        start: now.subtract(const Duration(days: 365)),
        end: now,
      );
      asNeededLogs.assignAll(logs);
    } catch (_) {
      asNeededLogs.clear();
    }
  }

  /// Records a dose taken outside any schedule. Reuses an existing as-needed
  /// medicine when the name matches so repeat doses of the same thing stay
  /// countable, and only creates a new record the first time a name is used.
  Future<void> logAsNeededDose({
    required String name,
    required String form,
    required String dose,
    required String note,
    required DateTime takenAt,
  }) async {
    final ids = _activeIds();
    if (ids == null) return;
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      Get.snackbar('Health Hub', 'Enter the medicine name.');
      return;
    }

    isLoggingAsNeeded.value = true;
    try {
      var medicine = asNeededMedicines.firstWhereOrNull(
        (item) =>
            item.name.trim().toLowerCase() == trimmedName.toLowerCase(),
      );
      if (medicine == null) {
        medicine = await _repository.addMedicine(
          userId: ids.userId,
          profileId: ids.profileId,
          name: trimmedName,
          form: form,
          dose: dose.trim(),
          doses: const [],
          notes: '',
          scheduleType: 'as_needed',
        );
        medicines.add(medicine);
      }

      final log = await _repository.logAsNeededDose(
        userId: ids.userId,
        profileId: ids.profileId,
        medicineId: medicine.id,
        doseId: UuidUtils.v4(),
        takenAt: takenAt,
        note: note.trim(),
      );
      asNeededLogs.insert(0, log);
      _analytics.medicineAdded('as_needed');
      Get.back<void>();
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      isLoggingAsNeeded.value = false;
    }
  }

  Future<void> confirmDeleteAsNeededLog(MedicineIntakeLogModel log) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete this entry?'),
        content: const Text('This logged dose will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.deleteIntakeLog(log.id);
      asNeededLogs.removeWhere((item) => item.id == log.id);
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    }
  }

  Future<void> _loadRecentIntakeLogs(_ActiveHealthIds ids) async {
    final now = DateTime.now();
    try {
      final logs = await _repository.getIntakeLogs(
        userId: ids.userId,
        profileId: ids.profileId,
        start: now.subtract(const Duration(days: 6)),
        end: now,
      );
      medicineIntakeLogs.assignAll(logs);
    } catch (_) {
      // Today's checkbox state is a convenience layer; keep the medicine
      // list usable even if the intake-log fetch fails.
    }
  }

  Future<List<MedicineIntakeLogModel>> loadIntakeLogs({
    required DateTime start,
    required DateTime end,
  }) async {
    final ids = _activeIds(showMessage: false);
    if (ids == null) {
      return const <MedicineIntakeLogModel>[];
    }
    isLoadingHistory.value = true;
    try {
      return await _repository.getIntakeLogs(
        userId: ids.userId,
        profileId: ids.profileId,
        start: start,
        end: end,
      );
    } finally {
      isLoadingHistory.value = false;
    }
  }

  String statusForDose({
    required String medicineId,
    required String doseId,
    required DateTime date,
  }) {
    final targetDate = _dateOnly(date);
    final log = medicineIntakeLogs.firstWhereOrNull(
      (item) =>
          item.medicineId == medicineId &&
          item.doseId == doseId &&
          _isSameDay(item.logDate, targetDate),
    );
    return log?.status ?? 'pending';
  }

  Future<void> toggleDoseTaken({
    required MedicineReminderModel medicine,
    required MedicineDoseModel dose,
    DateTime? date,
  }) async {
    final ids = _activeIds();
    if (ids == null) return;
    final targetDate = _dateOnly(date ?? DateTime.now());
    final isTaken =
        statusForDose(medicineId: medicine.id, doseId: dose.id, date: targetDate) ==
            'taken';
    try {
      final saved = await _repository.markDoseStatus(
        userId: ids.userId,
        profileId: ids.profileId,
        medicineId: medicine.id,
        doseId: dose.id,
        logDate: targetDate,
        status: isTaken ? 'pending' : 'taken',
      );
      _replaceIntakeLog(saved);
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    }
  }

  void _replaceIntakeLog(MedicineIntakeLogModel log) {
    final index = medicineIntakeLogs.indexWhere(
      (item) =>
          item.medicineId == log.medicineId &&
          item.doseId == log.doseId &&
          _isSameDay(item.logDate, log.logDate),
    );
    if (index == -1) {
      medicineIntakeLogs.add(log);
    } else {
      medicineIntakeLogs[index] = log;
    }
    medicineIntakeLogs.refresh();
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  bool _isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  static const _maxCustomDosesPerDay = 12;
  static const _namedDoseSlots = [
    (label: 'Morning', hour: 8, minute: 0),
    (label: 'Afternoon', hour: 13, minute: 0),
    (label: 'Evening', hour: 18, minute: 0),
    (label: 'Night', hour: 22, minute: 0),
  ];

  /// Switches between "repeats daily" and "specific date(s)" for the
  /// medicine currently being added. Re-stamps existing draft doses so
  /// toggling doesn't lose the times/labels already chosen.
  void setScheduleMode({required bool specificDates}) {
    if (isSpecificDateSchedule.value == specificDates) return;
    isSpecificDateSchedule.value = specificDates;
    if (draftDoses.isEmpty) return;
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    draftDoses.assignAll(
      draftDoses.map(
        (dose) => MedicineDoseModel(
          id: dose.id,
          label: dose.label,
          hour: dose.hour,
          minute: dose.minute,
          specificDate: specificDates
              ? DateTime(tomorrow.year, tomorrow.month, tomorrow.day)
              : null,
        ),
      ),
    );
  }

  void applyFrequencyPreset(int timesPerDay) {
    isCustomFrequency.value = false;
    customDoseCountController.clear();
    _generateDraftDoses(timesPerDay);
  }

  void enableCustomFrequency() {
    isCustomFrequency.value = true;
    final parsed = int.tryParse(customDoseCountController.text.trim());
    if (parsed != null && parsed > 0) {
      _generateDraftDoses(parsed);
    } else {
      draftDoses.clear();
    }
  }

  void applyCustomFrequency() {
    final parsed = int.tryParse(customDoseCountController.text.trim());
    if (parsed == null || parsed <= 0) {
      Get.snackbar('Health Hub', 'Enter how many times a day (1 or more).');
      return;
    }
    isCustomFrequency.value = true;
    _generateDraftDoses(parsed);
  }

  void _generateDraftDoses(int timesPerDay) {
    final count = timesPerDay.clamp(1, _maxCustomDosesPerDay);
    final specificDate = isSpecificDateSchedule.value
        ? _dateOnly(DateTime.now().add(const Duration(days: 1)))
        : null;
    draftDoses.assignAll(
      List.generate(count, (index) {
        if (index < _namedDoseSlots.length) {
          final slot = _namedDoseSlots[index];
          return MedicineDoseModel(
            id: 'dose-${_doseSequence++}',
            label: slot.label,
            hour: slot.hour,
            minute: slot.minute,
            specificDate: specificDate,
          );
        }
        final extraHour = (9 + (index - _namedDoseSlots.length) * 3) % 24;
        return MedicineDoseModel(
          id: 'dose-${_doseSequence++}',
          label: 'Custom',
          hour: extraHour,
          minute: 0,
          specificDate: specificDate,
        );
      }),
    );
  }

  /// Adds one dose row for [isSpecificDateSchedule] mode, prompting for its
  /// date and time right away — the "+ Add dose" flow, used instead of the
  /// "how many times a day" preset since specific-date doses are one-off
  /// entries rather than a repeating daily count.
  Future<void> addSpecificDoseDraft(BuildContext context) async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: DateTime(now.year + 3),
    );
    if (pickedDate == null || !context.mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (pickedTime == null) return;
    draftDoses.add(
      MedicineDoseModel(
        id: 'dose-${_doseSequence++}',
        label: 'Custom',
        hour: pickedTime.hour,
        minute: pickedTime.minute,
        specificDate: _dateOnly(pickedDate),
      ),
    );
  }

  void removeDraftDose(int index) {
    if (index < 0 || index >= draftDoses.length) return;
    draftDoses.removeAt(index);
  }

  void updateDraftDoseLabel(int index, String label) {
    if (index < 0 || index >= draftDoses.length) return;
    final current = draftDoses[index];
    draftDoses[index] = MedicineDoseModel(
      id: current.id,
      label: label,
      hour: current.hour,
      minute: current.minute,
      specificDate: current.specificDate,
    );
  }

  Future<void> pickDraftDoseTime(BuildContext context, int index) async {
    if (index < 0 || index >= draftDoses.length) return;
    final current = draftDoses[index];
    final picked = await showTimePicker(
      context: context,
      initialTime: current.time,
    );
    if (picked == null) return;
    draftDoses[index] = MedicineDoseModel(
      id: current.id,
      label: current.label,
      hour: picked.hour,
      minute: picked.minute,
      specificDate: current.specificDate,
    );
  }

  /// Date+time picker used instead of [pickDraftDoseTime] when
  /// [isSpecificDateSchedule] is on — this dose fires once, on this exact
  /// date and time, rather than repeating daily.
  Future<void> pickDraftDoseDateTime(BuildContext context, int index) async {
    if (index < 0 || index >= draftDoses.length) return;
    final current = draftDoses[index];
    final now = DateTime.now();
    final initialDate = current.specificDate ?? now.add(const Duration(days: 1));
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(now) ? now : initialDate,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
    );
    if (pickedDate == null || !context.mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: current.time,
    );
    if (pickedTime == null) return;
    draftDoses[index] = MedicineDoseModel(
      id: current.id,
      label: current.label,
      hour: pickedTime.hour,
      minute: pickedTime.minute,
      specificDate: _dateOnly(pickedDate),
    );
  }

  Future<void> pickAppointmentDateTime(BuildContext context) async {
    final now = DateTime.now();
    final initial =
        selectedAppointmentAt.value ?? now.add(const Duration(days: 1));
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
    );
    if (pickedDate == null || !context.mounted) {
      return;
    }
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (pickedTime == null) {
      return;
    }
    selectedAppointmentAt.value = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
  }

  /// Populates the draft fields from [medicine] and switches [saveMedicine]
  /// into update mode. Existing images are kept as-is — only new images
  /// picked from here on top up whatever slots remain under the 2-image cap.
  void startEditMedicine(MedicineReminderModel medicine) {
    _editingMedicineOriginal = medicine;
    editingMedicineId.value = medicine.id;
    medicineNameController.text = medicine.name;
    medicineDoseController.text = medicine.dose;
    medicineNotesController.text = medicine.notes;
    selectedMedicineForm.value = medicine.form;
    selectedMedicineImagePaths.clear();
    draftDoses.assignAll(medicine.doses);
    isSpecificDateSchedule.value =
        medicine.doses.any((dose) => !dose.isRecurring);
    isCustomFrequency.value = true;
  }

  Future<void> saveMedicine() async {
    final ids = _activeIds();
    if (ids == null) return;
    final name = medicineNameController.text.trim();
    final dose = medicineDoseController.text.trim();
    if (name.isEmpty || dose.isEmpty) {
      Get.snackbar('Health Hub', 'Enter medicine name and dose.');
      return;
    }
    if (draftDoses.isEmpty) {
      Get.snackbar(
        'Health Hub',
        'Add at least one dose time (how many times a day and when).',
      );
      return;
    }
    if (isSpecificDateSchedule.value &&
        draftDoses.any((dose) => dose.specificDate == null)) {
      Get.snackbar('Health Hub', 'Choose a date for every dose.');
      return;
    }

    isSaving.value = true;
    try {
      final original = _editingMedicineOriginal;
      final existingUrls = original?.imageUrls ?? const <String>[];
      final remainingSlots = (2 - existingUrls.length).clamp(0, 2);
      final newUrls = <String>[];
      for (final path in selectedMedicineImagePaths.take(remainingSlots)) {
        newUrls.add(
          await _repository.uploadMedicineImage(
            userId: ids.userId,
            profileId: ids.profileId,
            localPath: path,
          ),
        );
      }
      final imageUrls = [...existingUrls, ...newUrls];

      MedicineReminderModel saved;
      if (original != null) {
        saved = await _repository.updateMedicine(
          MedicineReminderModel(
            id: original.id,
            userId: ids.userId,
            profileId: ids.profileId,
            name: name,
            form: selectedMedicineForm.value,
            dose: dose,
            doses: draftDoses.toList(),
            notes: medicineNotesController.text.trim(),
            imageUrls: imageUrls,
            createdAt: original.createdAt,
            discontinuedAt: original.discontinuedAt,
          ),
        );
        final index = medicines.indexWhere((item) => item.id == saved.id);
        if (index != -1) {
          medicines[index] = saved;
        }
        unawaited(_cancelMedicineReminders(original));
      } else {
        saved = await _repository.addMedicine(
          userId: ids.userId,
          profileId: ids.profileId,
          name: name,
          form: selectedMedicineForm.value,
          dose: dose,
          doses: draftDoses.toList(),
          notes: medicineNotesController.text.trim(),
          imageUrls: imageUrls,
        );
        medicines.insert(0, saved);
        _analytics.medicineAdded('scheduled');
      }
      clearMedicineDraft();
      Get.back<void>();
      unawaited(_scheduleAfterPermission(() => _scheduleMedicineReminders(saved)));
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> confirmDeleteMedicine(MedicineReminderModel medicine) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete medicine?'),
        content: Text(
          '${medicine.name} and its intake history will be permanently deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.deleteMedicine(medicine.id);
      medicines.removeWhere((item) => item.id == medicine.id);
      unawaited(_cancelMedicineReminders(medicine));
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    }
  }

  Future<void> confirmDiscontinueMedicine(MedicineReminderModel medicine) async {
    if (medicine.isDiscontinued || discontinuingMedicineId.value != null) {
      return;
    }

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Discontinue medicine?'),
        content: Text(
          '${medicine.name} will stop showing up in your daily checklist from tomorrow. '
          "Today's doses and its past history stay as they are.",
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Discontinue'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    discontinuingMedicineId.value = medicine.id;
    try {
      final updated = await _repository.discontinueMedicine(medicine.id);
      final index = medicines.indexWhere((item) => item.id == medicine.id);
      if (index != -1) {
        medicines[index] = updated;
      }
      unawaited(_cancelMedicineReminders(medicine));
      Get.snackbar('Health Hub', '${medicine.name} was discontinued.');
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      discontinuingMedicineId.value = null;
    }
  }

  Future<void> resumeMedicine(MedicineReminderModel medicine) async {
    if (!medicine.isDiscontinued || discontinuingMedicineId.value != null) {
      return;
    }
    discontinuingMedicineId.value = medicine.id;
    try {
      final updated = await _repository.resumeMedicine(medicine.id);
      final index = medicines.indexWhere((item) => item.id == medicine.id);
      if (index != -1) {
        medicines[index] = updated;
      }
      Get.snackbar('Health Hub', '${medicine.name} was resumed.');
      unawaited(
        _scheduleAfterPermission(() => _scheduleMedicineReminders(updated)),
      );
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      discontinuingMedicineId.value = null;
    }
  }

  Future<void> pickMedicineImage(ImageSource source) async {
    if (selectedMedicineImagePaths.length >= 2) {
      Get.snackbar('Health Hub', 'You can add up to 2 medicine images.');
      return;
    }
    final pickedFile = await _imagePicker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1600,
    );
    if (pickedFile == null) {
      return;
    }
    selectedMedicineImagePaths.add(pickedFile.path);
  }

  void removeMedicineImage(String path) {
    selectedMedicineImagePaths.remove(path);
  }

  void clearMedicineDraft() {
    medicineNameController.clear();
    medicineDoseController.clear();
    medicineNotesController.clear();
    selectedMedicineForm.value = 'Tablet';
    selectedMedicineImagePaths.clear();
    draftDoses.clear();
    isCustomFrequency.value = false;
    isSpecificDateSchedule.value = false;
    customDoseCountController.clear();
    editingMedicineId.value = null;
    _editingMedicineOriginal = null;
  }

  void setUseManualVitalTime(bool value) {
    useManualVitalTime.value = value;
    if (!value) {
      manualVitalLoggedAt.value = null;
    }
  }

  Future<void> pickManualVitalDateTime(BuildContext context) async {
    final now = DateTime.now();
    final initial = manualVitalLoggedAt.value ?? now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (pickedDate == null || !context.mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (pickedTime == null) return;

    manualVitalLoggedAt.value = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
  }

  void clearVitalDraftTime() {
    useManualVitalTime.value = false;
    manualVitalLoggedAt.value = null;
  }

  void clearVitalDraft() {
    vitalValueController.clear();
    vitalSecondValueController.clear();
    vitalNotesController.clear();
    selectedVitalType.value = 'Blood pressure';
    clearVitalDraftTime();
    editingVitalId.value = null;
  }

  void startEditVital(VitalReadingModel vital) {
    editingVitalId.value = vital.id;
    selectedVitalType.value = vital.type;
    vitalValueController.text = vital.value;
    vitalSecondValueController.text = vital.secondValue;
    vitalNotesController.text = vital.notes;
    useManualVitalTime.value = true;
    manualVitalLoggedAt.value = vital.loggedAt;
  }

  Future<void> saveVital() async {
    final ids = _activeIds();
    if (ids == null) return;
    final value = vitalValueController.text.trim();
    if (value.isEmpty) {
      Get.snackbar('Health Hub', 'Enter the reading value.');
      return;
    }
    if (useManualVitalTime.value && manualVitalLoggedAt.value == null) {
      Get.snackbar('Health Hub', 'Pick a date and time, or switch to Now.');
      return;
    }

    isSaving.value = true;
    try {
      VitalReadingModel saved;
      final editingId = editingVitalId.value;
      if (editingId != null) {
        saved = await _repository.updateVital(
          VitalReadingModel(
            id: editingId,
            userId: ids.userId,
            profileId: ids.profileId,
            type: selectedVitalType.value,
            value: value,
            secondValue: vitalSecondValueController.text.trim(),
            notes: vitalNotesController.text.trim(),
            loggedAt: manualVitalLoggedAt.value ?? DateTime.now(),
          ),
        );
        final index = vitals.indexWhere((item) => item.id == saved.id);
        if (index != -1) {
          vitals[index] = saved;
        }
        vitals.sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
      } else {
        saved = await _repository.addVital(
          userId: ids.userId,
          profileId: ids.profileId,
          type: selectedVitalType.value,
          value: value,
          secondValue: vitalSecondValueController.text.trim(),
          notes: vitalNotesController.text.trim(),
          loggedAt: useManualVitalTime.value ? manualVitalLoggedAt.value : null,
        );
        vitals.insert(0, saved);
        _analytics.vitalLogged();
      }
      clearVitalDraft();
      Get.back<void>();
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> confirmDeleteVital(VitalReadingModel vital) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete this reading?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.deleteVital(vital.id);
      vitals.removeWhere((item) => item.id == vital.id);
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    }
  }

  void toggleDraftVitalReminderDay(int weekday) {
    if (draftVitalReminderDays.contains(weekday)) {
      draftVitalReminderDays.remove(weekday);
    } else {
      draftVitalReminderDays.add(weekday);
    }
  }

  Future<void> addDraftVitalReminderTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked == null) return;
    draftVitalReminderTimes.add(
      VitalReminderTimeModel(
        id: 'vital-time-${_vitalReminderTimeSequence++}',
        label: selectedVitalReminderType.value,
        hour: picked.hour,
        minute: picked.minute,
      ),
    );
  }

  void removeDraftVitalReminderTime(String id) {
    draftVitalReminderTimes.removeWhere((item) => item.id == id);
  }

  void clearVitalReminderDraft() {
    selectedVitalReminderType.value = 'Blood pressure';
    vitalReminderNotesController.clear();
    draftVitalReminderDays.clear();
    draftVitalReminderTimes.clear();
    editingVitalReminderId.value = null;
    _editingVitalReminderOriginal = null;
  }

  void startEditVitalReminder(VitalReminderModel reminder) {
    _editingVitalReminderOriginal = reminder;
    editingVitalReminderId.value = reminder.id;
    selectedVitalReminderType.value = reminder.type;
    vitalReminderNotesController.text = reminder.notes;
    draftVitalReminderDays
      ..clear()
      ..addAll(reminder.days);
    draftVitalReminderTimes.assignAll(reminder.times);
  }

  Future<void> saveVitalReminder() async {
    final ids = _activeIds();
    if (ids == null) return;
    if (draftVitalReminderDays.isEmpty) {
      Get.snackbar('Health Hub', 'Choose at least one day for this reminder.');
      return;
    }
    if (draftVitalReminderTimes.isEmpty) {
      Get.snackbar('Health Hub', 'Add at least one reminder time.');
      return;
    }

    isSaving.value = true;
    try {
      final original = _editingVitalReminderOriginal;
      VitalReminderModel saved;
      if (original != null) {
        saved = await _repository.updateVitalReminder(
          VitalReminderModel(
            id: original.id,
            userId: ids.userId,
            profileId: ids.profileId,
            type: selectedVitalReminderType.value,
            days: draftVitalReminderDays.toList()..sort(),
            times: draftVitalReminderTimes.toList(),
            notes: vitalReminderNotesController.text.trim(),
            createdAt: original.createdAt,
            discontinuedAt: original.discontinuedAt,
          ),
        );
        final index = vitalReminders.indexWhere((item) => item.id == saved.id);
        if (index != -1) {
          vitalReminders[index] = saved;
        }
        unawaited(_cancelVitalReminder(original));
      } else {
        saved = await _repository.addVitalReminder(
          userId: ids.userId,
          profileId: ids.profileId,
          type: selectedVitalReminderType.value,
          days: draftVitalReminderDays.toList()..sort(),
          times: draftVitalReminderTimes.toList(),
          notes: vitalReminderNotesController.text.trim(),
        );
        vitalReminders.insert(0, saved);
      }
      clearVitalReminderDraft();
      Get.back<void>();
      unawaited(_scheduleAfterPermission(() => _scheduleVitalReminder(saved)));
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> confirmDeleteVitalReminder(VitalReminderModel reminder) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete this reminder?'),
        content: Text(
          '${reminder.type} reminders on ${reminder.daysLabel} will be permanently deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.deleteVitalReminder(reminder.id);
      vitalReminders.removeWhere((item) => item.id == reminder.id);
      unawaited(_cancelVitalReminder(reminder));
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    }
  }

  Future<void> confirmDiscontinueVitalReminder(
    VitalReminderModel reminder,
  ) async {
    if (reminder.isDiscontinued || discontinuingVitalReminderId.value != null) {
      return;
    }

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Stop this reminder?'),
        content: Text(
          '${reminder.type} reminders on ${reminder.daysLabel} will stop firing.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Stop'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    discontinuingVitalReminderId.value = reminder.id;
    try {
      final updated = await _repository.discontinueVitalReminder(reminder.id);
      final index = vitalReminders.indexWhere((item) => item.id == reminder.id);
      if (index != -1) {
        vitalReminders[index] = updated;
      }
      unawaited(_cancelVitalReminder(reminder));
      Get.snackbar('Health Hub', '${reminder.type} reminder stopped.');
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      discontinuingVitalReminderId.value = null;
    }
  }

  Future<void> resumeVitalReminder(VitalReminderModel reminder) async {
    if (!reminder.isDiscontinued ||
        discontinuingVitalReminderId.value != null) {
      return;
    }
    discontinuingVitalReminderId.value = reminder.id;
    try {
      final updated = await _repository.resumeVitalReminder(reminder.id);
      final index = vitalReminders.indexWhere((item) => item.id == reminder.id);
      if (index != -1) {
        vitalReminders[index] = updated;
      }
      Get.snackbar('Health Hub', '${reminder.type} reminder resumed.');
      unawaited(
        _scheduleAfterPermission(() => _scheduleVitalReminder(updated)),
      );
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      discontinuingVitalReminderId.value = null;
    }
  }

  static int _vitalReminderNotificationId(
    String reminderId,
    int weekday,
    String timeId,
  ) =>
      NotificationService.idFor('vital-$reminderId-$weekday-$timeId');

  Future<void> _scheduleVitalReminder(VitalReminderModel reminder) async {
    if (reminder.isDiscontinued) return;
    if (!_notifications.vitalRemindersEnabled.value) {
      await _cancelVitalReminder(reminder);
      return;
    }
    final days = reminder.days.isEmpty
        ? const [1, 2, 3, 4, 5, 6, 7]
        : reminder.days;
    for (final weekday in days) {
      for (final time in reminder.times) {
        await _notifications.scheduleWeekly(
          id: _vitalReminderNotificationId(reminder.id, weekday, time.id),
          weekday: weekday,
          hour: time.hour,
          minute: time.minute,
          title: 'Time for your ${reminder.type.toLowerCase()} reading',
          body: time.label,
          type: NotificationReminderType.vital,
        );
      }
    }
  }

  Future<void> _cancelVitalReminder(VitalReminderModel reminder) async {
    final days = reminder.days.isEmpty
        ? const [1, 2, 3, 4, 5, 6, 7]
        : reminder.days;
    final ids = <int>[
      for (final weekday in days)
        for (final time in reminder.times)
          _vitalReminderNotificationId(reminder.id, weekday, time.id),
    ];
    await _notifications.cancelAllForIds(ids);
  }

  Future<void> reconcileVitalReminders() async {
    for (final reminder in vitalReminders) {
      if (reminder.isDiscontinued) {
        await _cancelVitalReminder(reminder);
      } else {
        await _scheduleVitalReminder(reminder);
      }
    }
  }

  void clearAppointmentDraft() {
    doctorNameController.clear();
    appointmentReasonController.clear();
    appointmentNotesController.clear();
    selectedAppointmentAt.value = null;
    editingAppointmentId.value = null;
  }

  void startEditAppointment(DoctorAppointmentModel appointment) {
    editingAppointmentId.value = appointment.id;
    doctorNameController.text = appointment.doctorName;
    appointmentReasonController.text = appointment.reason;
    appointmentNotesController.text = appointment.notes;
    selectedAppointmentAt.value = appointment.appointmentAt;
  }

  void clearHealthReminderDraft() {
    healthReminderTitleController.clear();
    healthReminderNotesController.clear();
    selectedHealthReminderCategory.value = 'Operation / Surgery';
    isHealthReminderOneOff.value = true;
    healthReminderDate.value = null;
    draftHealthReminderDays.clear();
    draftHealthReminderTimes.clear();
    editingHealthReminderId.value = null;
  }

  void startEditHealthReminder(HealthReminderModel reminder) {
    editingHealthReminderId.value = reminder.id;
    healthReminderTitleController.text = reminder.title;
    healthReminderNotesController.text = reminder.notes;
    selectedHealthReminderCategory.value = reminder.category;
    isHealthReminderOneOff.value = reminder.isOneOff;
    healthReminderDate.value = reminder.specificDate;
    draftHealthReminderDays
      ..clear()
      ..addAll(reminder.days);
    draftHealthReminderTimes.assignAll(reminder.times);
  }

  void toggleDraftHealthReminderDay(int weekday) {
    if (draftHealthReminderDays.contains(weekday)) {
      draftHealthReminderDays.remove(weekday);
    } else {
      draftHealthReminderDays.add(weekday);
    }
  }

  Future<void> addDraftHealthReminderTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked == null) return;
    draftHealthReminderTimes.add(
      VitalReminderTimeModel(
        id: 'health-time-${_healthReminderTimeSequence++}',
        label: healthReminderTitleController.text.trim().isEmpty
            ? selectedHealthReminderCategory.value
            : healthReminderTitleController.text.trim(),
        hour: picked.hour,
        minute: picked.minute,
      ),
    );
  }

  void removeDraftHealthReminderTime(String id) {
    draftHealthReminderTimes.removeWhere((item) => item.id == id);
  }

  Future<void> pickHealthReminderDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: healthReminderDate.value ?? now.add(const Duration(days: 1)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    healthReminderDate.value = _dateOnly(picked);
  }

  Future<void> saveHealthReminder() async {
    final ids = _activeIds();
    if (ids == null) return;
    final title = healthReminderTitleController.text.trim();
    if (title.isEmpty) {
      Get.snackbar('Health Hub', 'Give this reminder a title.');
      return;
    }
    if (draftHealthReminderTimes.isEmpty) {
      Get.snackbar('Health Hub', 'Add at least one reminder time.');
      return;
    }
    if (isHealthReminderOneOff.value && healthReminderDate.value == null) {
      Get.snackbar('Health Hub', 'Pick the date for this event.');
      return;
    }
    if (!isHealthReminderOneOff.value && draftHealthReminderDays.isEmpty) {
      Get.snackbar('Health Hub', 'Choose at least one day.');
      return;
    }

    isSaving.value = true;
    try {
      final editingId = editingHealthReminderId.value;
      final original = editingId == null
          ? null
          : healthReminders.firstWhereOrNull((item) => item.id == editingId);

      final reminder = HealthReminderModel(
        id: editingId ?? '',
        userId: ids.userId,
        profileId: ids.profileId,
        title: title,
        category: selectedHealthReminderCategory.value,
        days: isHealthReminderOneOff.value
            ? const <int>[]
            : (draftHealthReminderDays.toList()..sort()),
        times: draftHealthReminderTimes.toList(),
        notes: healthReminderNotesController.text.trim(),
        createdAt: original?.createdAt ?? DateTime.now(),
        specificDate:
            isHealthReminderOneOff.value ? healthReminderDate.value : null,
        discontinuedAt: original?.discontinuedAt,
      );

      final saved = editingId == null
          ? await _repository.addHealthReminder(reminder)
          : await _repository.updateHealthReminder(reminder);

      if (editingId == null) {
        healthReminders.insert(0, saved);
      } else {
        final index =
            healthReminders.indexWhere((item) => item.id == saved.id);
        if (index != -1) healthReminders[index] = saved;
        if (original != null) {
          unawaited(_cancelHealthReminder(original));
        }
      }

      clearHealthReminderDraft();
      Get.back<void>();
      unawaited(_scheduleAfterPermission(() => _scheduleHealthReminder(saved)));
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> setHealthReminderStopped(
    HealthReminderModel reminder, {
    required bool stopped,
  }) async {
    if (togglingHealthReminderId.value != null) return;
    togglingHealthReminderId.value = reminder.id;
    try {
      final updated = await _repository.setHealthReminderDiscontinued(
        reminder.id,
        discontinued: stopped,
      );
      final index = healthReminders.indexWhere((item) => item.id == reminder.id);
      if (index != -1) healthReminders[index] = updated;
      if (stopped) {
        unawaited(_cancelHealthReminder(reminder));
      } else {
        unawaited(
          _scheduleAfterPermission(() => _scheduleHealthReminder(updated)),
        );
      }
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      togglingHealthReminderId.value = null;
    }
  }

  Future<void> confirmDeleteHealthReminder(HealthReminderModel reminder) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete this reminder?'),
        content: Text('"${reminder.title}" will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.deleteHealthReminder(reminder.id);
      healthReminders.removeWhere((item) => item.id == reminder.id);
      unawaited(_cancelHealthReminder(reminder));
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    }
  }

  static int _healthReminderNotificationId(
    String reminderId,
    int slot,
    String timeId,
  ) =>
      NotificationService.idFor('health-$reminderId-$slot-$timeId');

  Future<void> _scheduleHealthReminder(HealthReminderModel reminder) async {
    if (reminder.isDiscontinued) return;
    if (!_notifications.healthRemindersEnabled.value) {
      await _cancelHealthReminder(reminder);
      return;
    }

    final body = reminder.notes.trim().isEmpty
        ? reminder.category
        : '${reminder.category} — ${reminder.notes.trim()}';

    if (reminder.isOneOff) {
      final date = reminder.specificDate!;
      for (final time in reminder.times) {
        await _notifications.scheduleOnceAt(
          id: _healthReminderNotificationId(reminder.id, 0, time.id),
          dateTime: DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          ),
          title: reminder.title,
          body: body,
          type: NotificationReminderType.health,
        );
      }
      return;
    }

    final days =
        reminder.days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : reminder.days;
    for (final weekday in days) {
      for (final time in reminder.times) {
        await _notifications.scheduleWeekly(
          id: _healthReminderNotificationId(reminder.id, weekday, time.id),
          weekday: weekday,
          hour: time.hour,
          minute: time.minute,
          title: reminder.title,
          body: body,
          type: NotificationReminderType.health,
        );
      }
    }
  }

  Future<void> _cancelHealthReminder(HealthReminderModel reminder) async {
    final slots = reminder.isOneOff
        ? const [0]
        : (reminder.days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : reminder.days);
    await _notifications.cancelAllForIds([
      for (final slot in slots)
        for (final time in reminder.times)
          _healthReminderNotificationId(reminder.id, slot, time.id),
    ]);
  }

  Future<void> reconcileHealthReminders() async {
    for (final reminder in healthReminders) {
      if (reminder.isDiscontinued) {
        await _cancelHealthReminder(reminder);
      } else {
        await _scheduleHealthReminder(reminder);
      }
    }
  }

  /// How long before a visit each reminder fires: a day ahead to plan around,
  /// an hour to set off, then a last call. A single alert at the appointment
  /// time itself would be useless — you are already late by then — and
  /// anything tighter than 30 minutes arrives too late to act on.
  static const _appointmentLeadMinutes = [1440, 60, 30];

  static int _appointmentNotificationId(String appointmentId, int leadMinutes) =>
      NotificationService.idFor('appointment-$appointmentId-$leadMinutes');

  Future<void> _scheduleAppointmentReminders(
    DoctorAppointmentModel appointment,
  ) async {
    await _cancelAppointmentReminders(appointment);
    if (!_notifications.appointmentRemindersEnabled.value) return;
    // Nothing to remind about once the visit is recorded as done or skipped.
    if (!appointment.isPending) return;

    for (final lead in _appointmentLeadMinutes) {
      final fireAt =
          appointment.appointmentAt.subtract(Duration(minutes: lead));
      // scheduleOnceAt drops times already in the past on its own, so an
      // appointment booked an hour from now simply gets the later stages.
      await _notifications.scheduleOnceAt(
        id: _appointmentNotificationId(appointment.id, lead),
        dateTime: fireAt,
        title: switch (lead) {
          1440 => 'Appointment tomorrow',
          60 => 'Appointment in 1 hour',
          _ => 'Appointment in $lead minutes',
        },
        body: appointment.reason.trim().isEmpty
            ? appointment.doctorName
            : '${appointment.doctorName} — ${appointment.reason.trim()}',
        type: NotificationReminderType.appointment,
      );
    }
  }

  Future<void> _cancelAppointmentReminders(
    DoctorAppointmentModel appointment,
  ) async {
    await _notifications.cancelAllForIds([
      for (final lead in _appointmentLeadMinutes)
        _appointmentNotificationId(appointment.id, lead),
    ]);
  }

  Future<void> reconcileAppointmentReminders() async {
    for (final appointment in appointments) {
      await _scheduleAppointmentReminders(appointment);
    }
  }

  Future<void> saveAppointment() async {
    final ids = _activeIds();
    if (ids == null) return;
    final doctor = doctorNameController.text.trim();
    final at = selectedAppointmentAt.value;
    if (doctor.isEmpty || at == null) {
      Get.snackbar('Health Hub', 'Enter doctor name and appointment time.');
      return;
    }

    isSaving.value = true;
    try {
      DoctorAppointmentModel saved;
      final editingId = editingAppointmentId.value;
      if (editingId != null) {
        final original =
            appointments.firstWhereOrNull((item) => item.id == editingId);
        saved = await _repository.updateAppointment(
          DoctorAppointmentModel(
            id: editingId,
            userId: ids.userId,
            profileId: ids.profileId,
            doctorName: doctor,
            reason: appointmentReasonController.text.trim(),
            notes: appointmentNotesController.text.trim(),
            appointmentAt: at,
            createdAt: original?.createdAt ?? DateTime.now(),
          ),
        );
        final index = appointments.indexWhere((item) => item.id == saved.id);
        if (index != -1) {
          appointments[index] = saved;
        }
      } else {
        saved = await _repository.addAppointment(
          userId: ids.userId,
          profileId: ids.profileId,
          doctorName: doctor,
          reason: appointmentReasonController.text.trim(),
          notes: appointmentNotesController.text.trim(),
          appointmentAt: at,
        );
        appointments.insert(0, saved);
      }
      appointments.sort((a, b) => a.appointmentAt.compareTo(b.appointmentAt));
      final scheduled = saved;
      unawaited(
        _scheduleAfterPermission(
          () => _scheduleAppointmentReminders(scheduled),
        ),
      );
      clearAppointmentDraft();
      Get.back<void>();
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      isSaving.value = false;
    }
  }

  /// Records what happened at a visit once its time has passed. Tapping the
  /// status that is already set clears it back to pending, so a mistake is
  /// one tap to undo rather than needing an edit.
  Future<void> markAppointmentStatus(
    DoctorAppointmentModel appointment,
    String status,
  ) async {
    if (markingAppointmentId.value != null) return;
    final next = appointment.status == status ? 'pending' : status;
    markingAppointmentId.value = appointment.id;
    try {
      final updated = await _repository.setAppointmentStatus(
        id: appointment.id,
        status: next,
      );
      final index =
          appointments.indexWhere((item) => item.id == appointment.id);
      if (index != -1) {
        appointments[index] = updated;
      }
      unawaited(_scheduleAppointmentReminders(updated));
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      markingAppointmentId.value = null;
    }
  }

  Future<void> confirmDeleteAppointment(
    DoctorAppointmentModel appointment,
  ) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete appointment?'),
        content: Text(
          'The appointment with ${appointment.doctorName} will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.deleteAppointment(appointment.id);
      appointments.removeWhere((item) => item.id == appointment.id);
      unawaited(_cancelAppointmentReminders(appointment));
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    }
  }

  void setUseManualNoteTime(bool value) {
    useManualNoteTime.value = value;
    if (!value) {
      manualNoteLoggedAt.value = null;
    }
  }

  Future<void> pickManualNoteDateTime(BuildContext context) async {
    final now = DateTime.now();
    final initial = manualNoteLoggedAt.value ?? now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (pickedDate == null || !context.mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (pickedTime == null) return;

    manualNoteLoggedAt.value = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
  }

  void clearNoteDraftTime() {
    useManualNoteTime.value = false;
    manualNoteLoggedAt.value = null;
  }

  void clearNoteDraft() {
    noteTitleController.clear();
    noteBodyController.clear();
    selectedNoteType.value = 'Doctor note';
    selectedNoteAttachmentPaths.clear();
    clearNoteDraftTime();
    editingNoteId.value = null;
  }

  void startEditNote(HealthRecordNoteModel note) {
    editingNoteId.value = note.id;
    noteTitleController.text = note.title;
    noteBodyController.text = note.body;
    selectedNoteType.value = note.type;
    selectedNoteAttachmentPaths.clear();
    useManualNoteTime.value = true;
    manualNoteLoggedAt.value = note.createdAt;
  }

  Future<void> saveNote() async {
    final ids = _activeIds();
    if (ids == null) return;
    final title = noteTitleController.text.trim();
    final body = noteBodyController.text.trim();
    if (title.isEmpty && body.isEmpty) {
      Get.snackbar('Health Hub', 'Add a title or note.');
      return;
    }
    if (useManualNoteTime.value && manualNoteLoggedAt.value == null) {
      Get.snackbar('Health Hub', 'Pick a date and time, or switch to Now.');
      return;
    }

    isSaving.value = true;
    try {
      final editingId = editingNoteId.value;
      final original = editingId == null
          ? null
          : notes.firstWhereOrNull((item) => item.id == editingId);
      final existingUrls = original?.attachmentUrls ?? const <String>[];
      final remainingSlots =
          (maxNoteAttachments - existingUrls.length).clamp(0, maxNoteAttachments);
      final newUrls = <String>[];
      for (final path in selectedNoteAttachmentPaths.take(remainingSlots)) {
        newUrls.add(
          await _repository.uploadNoteAttachment(
            userId: ids.userId,
            profileId: ids.profileId,
            localPath: path,
          ),
        );
      }
      final attachmentUrls = [...existingUrls, ...newUrls];

      HealthRecordNoteModel saved;
      if (editingId != null) {
        saved = await _repository.updateNote(
          HealthRecordNoteModel(
            id: editingId,
            userId: ids.userId,
            profileId: ids.profileId,
            type: selectedNoteType.value,
            title: title.isEmpty ? selectedNoteType.value : title,
            body: body,
            createdAt: manualNoteLoggedAt.value ??
                original?.createdAt ??
                DateTime.now(),
            attachmentUrls: attachmentUrls,
          ),
        );
        final index = notes.indexWhere((item) => item.id == saved.id);
        if (index != -1) {
          notes[index] = saved;
        }
        notes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } else {
        saved = await _repository.addNote(
          userId: ids.userId,
          profileId: ids.profileId,
          type: selectedNoteType.value,
          title: title.isEmpty ? selectedNoteType.value : title,
          body: body,
          attachmentUrls: attachmentUrls,
          createdAt: useManualNoteTime.value ? manualNoteLoggedAt.value : null,
        );
        notes.insert(0, saved);
      }
      clearNoteDraft();
      Get.back<void>();
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> confirmDeleteNote(HealthRecordNoteModel note) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete this record?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.deleteNote(note.id);
      notes.removeWhere((item) => item.id == note.id);
    } catch (error) {
      Get.snackbar('Health Hub', '$error');
    }
  }

  bool get canAddMoreNoteAttachments =>
      selectedNoteAttachmentPaths.length < maxNoteAttachments;

  Future<void> pickNoteImage(ImageSource source) async {
    if (!canAddMoreNoteAttachments) {
      Get.snackbar(
        'Health Hub',
        'You can add up to $maxNoteAttachments attachments.',
      );
      return;
    }
    final pickedFile = await _imagePicker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1600,
    );
    if (pickedFile == null) {
      return;
    }
    selectedNoteAttachmentPaths.add(pickedFile.path);
  }

  Future<void> pickNoteDocument() async {
    if (!canAddMoreNoteAttachments) {
      Get.snackbar(
        'Health Hub',
        'You can add up to $maxNoteAttachments attachments.',
      );
      return;
    }
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: false,
    );
    final path = result?.files.single.path;
    if (path == null) {
      return;
    }
    selectedNoteAttachmentPaths.add(path);
  }

  void removeNoteAttachment(String path) {
    selectedNoteAttachmentPaths.remove(path);
  }

  _ActiveHealthIds? _activeIds({bool showMessage = true}) {
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      if (showMessage) {
        Get.snackbar('Health Hub', 'Select a profile first.');
      }
      return null;
    }
    if (!UuidUtils.isUuid(userId) || !UuidUtils.isUuid(profileId)) {
      if (showMessage) {
        Get.snackbar(
          'Health Hub',
          'Please log out and sign in again to refresh your account session.',
        );
      }
      return null;
    }
    return _ActiveHealthIds(userId: userId, profileId: profileId);
  }

  void _clearLists() {
    medicines.clear();
    vitals.clear();
    vitalReminders.clear();
    healthReminders.clear();
    appointments.clear();
    notes.clear();
    medicineIntakeLogs.clear();
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    medicineNameController.dispose();
    medicineDoseController.dispose();
    medicineNotesController.dispose();
    customDoseCountController.dispose();
    vitalValueController.dispose();
    vitalSecondValueController.dispose();
    vitalNotesController.dispose();
    vitalReminderNotesController.dispose();
    healthReminderTitleController.dispose();
    healthReminderNotesController.dispose();
    doctorNameController.dispose();
    appointmentReasonController.dispose();
    appointmentNotesController.dispose();
    noteTitleController.dispose();
    noteBodyController.dispose();
    super.onClose();
  }

  static int _doseNotificationId(String medicineId, String doseId) =>
      NotificationService.idFor('medicine-$medicineId-$doseId');

  Future<void> _scheduleMedicineReminders(MedicineReminderModel medicine) async {
    // An as-needed medicine has no dose times to schedule from, and alerting
    // daily for something taken occasionally is exactly what this feature
    // exists to avoid.
    if (medicine.isAsNeeded) return;
    if (medicine.isDiscontinued) return;
    if (!_notifications.medicineRemindersEnabled.value) {
      await _cancelMedicineReminders(medicine);
      return;
    }
    for (final dose in medicine.doses) {
      if (dose.isRecurring) {
        await _notifications.scheduleDaily(
          id: _doseNotificationId(medicine.id, dose.id),
          hour: dose.hour,
          minute: dose.minute,
          title: 'Time for ${medicine.name}',
          body:
              '${dose.label} dose — ${medicine.dose} ${medicine.form.toLowerCase()}',
          type: NotificationReminderType.medicine,
        );
      } else {
        final scheduledAt = dose.scheduledAt;
        if (scheduledAt == null) continue;
        await _notifications.scheduleOnceAt(
          id: _doseNotificationId(medicine.id, dose.id),
          dateTime: scheduledAt,
          title: 'Time for ${medicine.name}',
          body:
              '${dose.label} dose — ${medicine.dose} ${medicine.form.toLowerCase()}',
          type: NotificationReminderType.medicine,
        );
      }
    }
  }

  Future<void> _cancelMedicineReminders(MedicineReminderModel medicine) async {
    await _notifications.cancelAllForIds(
      medicine.doses.map((dose) => _doseNotificationId(medicine.id, dose.id)),
    );
  }

  Future<void> reconcileMedicineReminders() async {
    for (final medicine in medicines) {
      if (medicine.isDiscontinued) {
        await _cancelMedicineReminders(medicine);
      } else {
        await _scheduleMedicineReminders(medicine);
      }
    }
  }
}

class _ActiveHealthIds {
  const _ActiveHealthIds({
    required this.userId,
    required this.profileId,
  });

  final String userId;
  final String profileId;
}
