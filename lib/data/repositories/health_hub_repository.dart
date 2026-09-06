import '../models/health_hub_models.dart';
import '../providers/health_hub_provider.dart';

class HealthHubRepository {
  HealthHubRepository(this._provider);

  final HealthHubProvider _provider;

  Future<HealthHubBundle> fetchAll({
    required String userId,
    required String profileId,
  }) async {
    final medicines = await _provider.fetchMedicines(
      userId: userId,
      profileId: profileId,
    );
    final vitals = await _provider.fetchVitals(
      userId: userId,
      profileId: profileId,
    );
    final vitalReminders = await _provider.fetchVitalReminders(
      userId: userId,
      profileId: profileId,
    );
    final healthReminders = await _provider.fetchHealthReminders(
      userId: userId,
      profileId: profileId,
    );
    final appointments = await _provider.fetchAppointments(
      userId: userId,
      profileId: profileId,
    );
    final notes = await _provider.fetchNotes(
      userId: userId,
      profileId: profileId,
    );

    return HealthHubBundle(
      medicines: medicines,
      vitals: vitals,
      vitalReminders: vitalReminders,
      healthReminders: healthReminders,
      appointments: appointments,
      notes: notes,
    );
  }

  Future<MedicineReminderModel> addMedicine({
    required String userId,
    required String profileId,
    required String name,
    required String form,
    required String dose,
    required List<MedicineDoseModel> doses,
    required String notes,
    List<String> imageUrls = const [],
    String scheduleType = 'scheduled',
  }) {
    return _provider.addMedicine(
      MedicineReminderModel(
        id: '',
        userId: userId,
        profileId: profileId,
        name: name,
        form: form,
        dose: dose,
        doses: doses,
        notes: notes,
        imageUrls: imageUrls,
        createdAt: DateTime.now(),
        scheduleType: scheduleType,
      ),
    );
  }

  Future<List<MedicineIntakeLogModel>> getAsNeededLogs({
    required String userId,
    required String profileId,
    required DateTime start,
    required DateTime end,
  }) {
    return _provider.fetchAsNeededLogs(
      userId: userId,
      profileId: profileId,
      start: start,
      end: end,
    );
  }

  /// Records a dose that was taken outside any schedule. Each log gets its
  /// own [doseId] so the (medicine, dose, date) unique index never blocks a
  /// second dose on the same day.
  Future<MedicineIntakeLogModel> logAsNeededDose({
    required String userId,
    required String profileId,
    required String medicineId,
    required String doseId,
    required DateTime takenAt,
    required String note,
  }) {
    final now = DateTime.now();
    return _provider.upsertIntakeLog(
      MedicineIntakeLogModel(
        id: '',
        userId: userId,
        profileId: profileId,
        medicineId: medicineId,
        doseId: doseId,
        logDate: DateTime(takenAt.year, takenAt.month, takenAt.day),
        status: 'taken',
        takenAt: takenAt,
        createdAt: now,
        updatedAt: now,
        kind: 'as_needed',
        note: note,
      ),
    );
  }

  Future<MedicineReminderModel> discontinueMedicine(String id) {
    return _provider.discontinueMedicine(id);
  }

  Future<MedicineReminderModel> updateMedicine(MedicineReminderModel medicine) {
    return _provider.updateMedicine(medicine);
  }

  Future<MedicineReminderModel> resumeMedicine(String id) {
    return _provider.resumeMedicine(id);
  }

  Future<void> deleteMedicine(String id) {
    return _provider.deleteMedicine(id);
  }

  Future<String> uploadMedicineImage({
    required String userId,
    required String profileId,
    required String localPath,
  }) {
    return _provider.uploadMedicineImage(
      userId: userId,
      profileId: profileId,
      localPath: localPath,
    );
  }

  Future<List<MedicineIntakeLogModel>> getIntakeLogs({
    required String userId,
    required String profileId,
    required DateTime start,
    required DateTime end,
  }) {
    return _provider.fetchIntakeLogs(
      userId: userId,
      profileId: profileId,
      start: start,
      end: end,
    );
  }

  Future<MedicineIntakeLogModel> markDoseStatus({
    required String userId,
    required String profileId,
    required String medicineId,
    required String doseId,
    required DateTime logDate,
    required String status,
  }) {
    final now = DateTime.now();
    return _provider.upsertIntakeLog(
      MedicineIntakeLogModel(
        id: '',
        userId: userId,
        profileId: profileId,
        medicineId: medicineId,
        doseId: doseId,
        logDate: DateTime(logDate.year, logDate.month, logDate.day),
        status: status,
        takenAt: status == 'taken' ? now : null,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<void> deleteIntakeLog(String id) {
    return _provider.deleteIntakeLog(id);
  }

  Future<VitalReadingModel> addVital({
    required String userId,
    required String profileId,
    required String type,
    required String value,
    required String secondValue,
    required String notes,
    DateTime? loggedAt,
  }) {
    return _provider.addVital(
      VitalReadingModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: type,
        value: value,
        secondValue: secondValue,
        notes: notes,
        loggedAt: loggedAt ?? DateTime.now(),
      ),
    );
  }

  Future<VitalReadingModel> updateVital(VitalReadingModel vital) {
    return _provider.updateVital(vital);
  }

  Future<void> deleteVital(String id) {
    return _provider.deleteVital(id);
  }

  Future<VitalReminderModel> addVitalReminder({
    required String userId,
    required String profileId,
    required String type,
    required List<int> days,
    required List<VitalReminderTimeModel> times,
    required String notes,
  }) {
    return _provider.addVitalReminder(
      VitalReminderModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: type,
        days: days,
        times: times,
        notes: notes,
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<VitalReminderModel> discontinueVitalReminder(String id) {
    return _provider.discontinueVitalReminder(id);
  }

  Future<VitalReminderModel> updateVitalReminder(VitalReminderModel reminder) {
    return _provider.updateVitalReminder(reminder);
  }

  Future<VitalReminderModel> resumeVitalReminder(String id) {
    return _provider.resumeVitalReminder(id);
  }

  Future<void> deleteVitalReminder(String id) {
    return _provider.deleteVitalReminder(id);
  }

  Future<DoctorAppointmentModel> addAppointment({
    required String userId,
    required String profileId,
    required String doctorName,
    required String reason,
    required String notes,
    required DateTime appointmentAt,
  }) {
    return _provider.addAppointment(
      DoctorAppointmentModel(
        id: '',
        userId: userId,
        profileId: profileId,
        doctorName: doctorName,
        reason: reason,
        notes: notes,
        appointmentAt: appointmentAt,
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<HealthReminderModel> addHealthReminder(HealthReminderModel r) =>
      _provider.addHealthReminder(r);

  Future<HealthReminderModel> updateHealthReminder(HealthReminderModel r) =>
      _provider.updateHealthReminder(r);

  Future<HealthReminderModel> setHealthReminderDiscontinued(
    String id, {
    required bool discontinued,
  }) =>
      _provider.setHealthReminderDiscontinued(id, discontinued: discontinued);

  Future<void> deleteHealthReminder(String id) =>
      _provider.deleteHealthReminder(id);

  Future<DoctorAppointmentModel> updateAppointment(
    DoctorAppointmentModel appointment,
  ) {
    return _provider.updateAppointment(appointment);
  }

  Future<DoctorAppointmentModel> setAppointmentStatus({
    required String id,
    required String status,
  }) {
    return _provider.setAppointmentStatus(id: id, status: status);
  }

  Future<void> deleteAppointment(String id) {
    return _provider.deleteAppointment(id);
  }

  Future<HealthRecordNoteModel> addNote({
    required String userId,
    required String profileId,
    required String type,
    required String title,
    required String body,
    List<String> attachmentUrls = const [],
    DateTime? createdAt,
  }) {
    return _provider.addNote(
      HealthRecordNoteModel(
        id: '',
        userId: userId,
        profileId: profileId,
        type: type,
        title: title,
        body: body,
        createdAt: createdAt ?? DateTime.now(),
        attachmentUrls: attachmentUrls,
      ),
    );
  }

  Future<HealthRecordNoteModel> updateNote(HealthRecordNoteModel note) {
    return _provider.updateNote(note);
  }

  Future<void> deleteNote(String id) {
    return _provider.deleteNote(id);
  }

  Future<String> uploadNoteAttachment({
    required String userId,
    required String profileId,
    required String localPath,
  }) {
    return _provider.uploadNoteAttachment(
      userId: userId,
      profileId: profileId,
      localPath: localPath,
    );
  }
}

class HealthHubBundle {
  const HealthHubBundle({
    required this.medicines,
    required this.vitals,
    required this.vitalReminders,
    required this.healthReminders,
    required this.appointments,
    required this.notes,
  });

  final List<MedicineReminderModel> medicines;
  final List<VitalReadingModel> vitals;
  final List<VitalReminderModel> vitalReminders;
  final List<HealthReminderModel> healthReminders;
  final List<DoctorAppointmentModel> appointments;
  final List<HealthRecordNoteModel> notes;
}
