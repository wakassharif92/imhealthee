import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/health_hub_models.dart';

class HealthHubProvider {
  HealthHubProvider({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<MedicineReminderModel>> fetchMedicines({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.healthMedicinesTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((item) =>
            MedicineReminderModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<MedicineReminderModel> addMedicine(
      MedicineReminderModel medicine) async {
    final response = await _client
        .from(AppConfig.healthMedicinesTable)
        .insert(medicine.toSupabaseJson())
        .select()
        .single();
    return MedicineReminderModel.fromJson(response);
  }

  Future<MedicineReminderModel> discontinueMedicine(String id) async {
    final response = await _client
        .from(AppConfig.healthMedicinesTable)
        .update({'discontinued_at': DateTime.now().toIso8601String()})
        .eq('id', id)
        .select()
        .single();
    return MedicineReminderModel.fromJson(response);
  }

  Future<MedicineReminderModel> resumeMedicine(String id) async {
    final response = await _client
        .from(AppConfig.healthMedicinesTable)
        .update({'discontinued_at': null})
        .eq('id', id)
        .select()
        .single();
    return MedicineReminderModel.fromJson(response);
  }

  Future<MedicineReminderModel> updateMedicine(
    MedicineReminderModel medicine,
  ) async {
    final response = await _client
        .from(AppConfig.healthMedicinesTable)
        .update(medicine.toSupabaseJson())
        .eq('id', medicine.id)
        .select()
        .single();
    return MedicineReminderModel.fromJson(response);
  }

  Future<void> deleteMedicine(String id) async {
    await _client.from(AppConfig.healthMedicinesTable).delete().eq('id', id);
  }

  Future<String> uploadMedicineImage({
    required String userId,
    required String profileId,
    required String localPath,
  }) async {
    final extension = localPath.contains('.')
        ? localPath.split('.').last.toLowerCase()
        : 'jpg';
    final fileName =
        '$userId/$profileId/medicine/${DateTime.now().microsecondsSinceEpoch}.$extension';

    try {
      final bytes = await File(localPath).readAsBytes();
      await _client.storage.from(AppConfig.foodImagesBucket).uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _contentTypeFor(extension),
            ),
          );
      return _client.storage
          .from(AppConfig.foodImagesBucket)
          .getPublicUrl(fileName);
    } on StorageException catch (error) {
      throw Exception(_formatStorageError(error));
    }
  }

  Future<List<MedicineIntakeLogModel>> fetchIntakeLogs({
    required String userId,
    required String profileId,
    required DateTime start,
    required DateTime end,
  }) async {
    final response = await _client
        .from(AppConfig.healthMedicineIntakeLogsTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .gte('log_date', _dateOnly(start))
        .lte('log_date', _dateOnly(end))
        .order('log_date', ascending: false);
    return (response as List<dynamic>)
        .map(
          (item) =>
              MedicineIntakeLogModel.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  /// As-needed doses are read as a flat "every time this was taken" list
  /// rather than by log_date window, because their whole value is frequency
  /// over a long stretch, not what happened on one day.
  Future<List<MedicineIntakeLogModel>> fetchAsNeededLogs({
    required String userId,
    required String profileId,
    required DateTime start,
    required DateTime end,
  }) async {
    final response = await _client
        .from(AppConfig.healthMedicineIntakeLogsTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .eq('kind', 'as_needed')
        .gte('log_date', _dateOnly(start))
        .lte('log_date', _dateOnly(end))
        .order('taken_at', ascending: false);
    return (response as List<dynamic>)
        .map(
          (item) =>
              MedicineIntakeLogModel.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<MedicineIntakeLogModel> upsertIntakeLog(
    MedicineIntakeLogModel log,
  ) async {
    final response = await _client
        .from(AppConfig.healthMedicineIntakeLogsTable)
        .upsert(
          log.toSupabaseJson(),
          onConflict: 'user_id,profile_id,medicine_id,dose_id,log_date',
        )
        .select()
        .single();
    return MedicineIntakeLogModel.fromJson(response);
  }

  Future<void> deleteIntakeLog(String id) async {
    await _client
        .from(AppConfig.healthMedicineIntakeLogsTable)
        .delete()
        .eq('id', id);
  }

  String _dateOnly(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<List<VitalReadingModel>> fetchVitals({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.healthVitalsTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('logged_at', ascending: false);
    return (response as List<dynamic>)
        .map((item) => VitalReadingModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<VitalReadingModel> addVital(VitalReadingModel vital) async {
    final response = await _client
        .from(AppConfig.healthVitalsTable)
        .insert(vital.toSupabaseJson())
        .select()
        .single();
    return VitalReadingModel.fromJson(response);
  }

  Future<VitalReadingModel> updateVital(VitalReadingModel vital) async {
    final response = await _client
        .from(AppConfig.healthVitalsTable)
        .update(vital.toSupabaseJson())
        .eq('id', vital.id)
        .select()
        .single();
    return VitalReadingModel.fromJson(response);
  }

  Future<void> deleteVital(String id) async {
    await _client.from(AppConfig.healthVitalsTable).delete().eq('id', id);
  }

  Future<List<VitalReminderModel>> fetchVitalReminders({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.healthVitalRemindersTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((item) =>
            VitalReminderModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<VitalReminderModel> addVitalReminder(
      VitalReminderModel reminder) async {
    final response = await _client
        .from(AppConfig.healthVitalRemindersTable)
        .insert(reminder.toSupabaseJson())
        .select()
        .single();
    return VitalReminderModel.fromJson(response);
  }

  Future<VitalReminderModel> discontinueVitalReminder(String id) async {
    final response = await _client
        .from(AppConfig.healthVitalRemindersTable)
        .update({'discontinued_at': DateTime.now().toIso8601String()})
        .eq('id', id)
        .select()
        .single();
    return VitalReminderModel.fromJson(response);
  }

  Future<VitalReminderModel> resumeVitalReminder(String id) async {
    final response = await _client
        .from(AppConfig.healthVitalRemindersTable)
        .update({'discontinued_at': null})
        .eq('id', id)
        .select()
        .single();
    return VitalReminderModel.fromJson(response);
  }

  Future<VitalReminderModel> updateVitalReminder(
    VitalReminderModel reminder,
  ) async {
    final response = await _client
        .from(AppConfig.healthVitalRemindersTable)
        .update(reminder.toSupabaseJson())
        .eq('id', reminder.id)
        .select()
        .single();
    return VitalReminderModel.fromJson(response);
  }

  Future<void> deleteVitalReminder(String id) async {
    await _client
        .from(AppConfig.healthVitalRemindersTable)
        .delete()
        .eq('id', id);
  }

  Future<List<HealthReminderModel>> fetchHealthReminders({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.healthRemindersTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((item) => HealthReminderModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<HealthReminderModel> addHealthReminder(
      HealthReminderModel reminder) async {
    final response = await _client
        .from(AppConfig.healthRemindersTable)
        .insert(reminder.toSupabaseJson())
        .select()
        .single();
    return HealthReminderModel.fromJson(response);
  }

  Future<HealthReminderModel> updateHealthReminder(
      HealthReminderModel reminder) async {
    final response = await _client
        .from(AppConfig.healthRemindersTable)
        .update(reminder.toSupabaseJson())
        .eq('id', reminder.id)
        .select()
        .single();
    return HealthReminderModel.fromJson(response);
  }

  Future<HealthReminderModel> setHealthReminderDiscontinued(
    String id, {
    required bool discontinued,
  }) async {
    final response = await _client
        .from(AppConfig.healthRemindersTable)
        .update({
          'discontinued_at':
              discontinued ? DateTime.now().toIso8601String() : null,
        })
        .eq('id', id)
        .select()
        .single();
    return HealthReminderModel.fromJson(response);
  }

  Future<void> deleteHealthReminder(String id) async {
    await _client.from(AppConfig.healthRemindersTable).delete().eq('id', id);
  }

  Future<List<DoctorAppointmentModel>> fetchAppointments({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.healthAppointmentsTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('appointment_at', ascending: true);
    return (response as List<dynamic>)
        .map((item) =>
            DoctorAppointmentModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<DoctorAppointmentModel> addAppointment(
    DoctorAppointmentModel appointment,
  ) async {
    final response = await _client
        .from(AppConfig.healthAppointmentsTable)
        .insert(appointment.toSupabaseJson())
        .select()
        .single();
    return DoctorAppointmentModel.fromJson(response);
  }

  Future<DoctorAppointmentModel> updateAppointment(
    DoctorAppointmentModel appointment,
  ) async {
    final response = await _client
        .from(AppConfig.healthAppointmentsTable)
        .update(appointment.toSupabaseJson())
        .eq('id', appointment.id)
        .select()
        .single();
    return DoctorAppointmentModel.fromJson(response);
  }

  Future<DoctorAppointmentModel> setAppointmentStatus({
    required String id,
    required String status,
  }) async {
    final response = await _client
        .from(AppConfig.healthAppointmentsTable)
        .update({'status': status})
        .eq('id', id)
        .select()
        .single();
    return DoctorAppointmentModel.fromJson(response);
  }

  Future<void> deleteAppointment(String id) async {
    await _client
        .from(AppConfig.healthAppointmentsTable)
        .delete()
        .eq('id', id);
  }

  Future<List<HealthRecordNoteModel>> fetchNotes({
    required String userId,
    required String profileId,
  }) async {
    final response = await _client
        .from(AppConfig.healthRecordsTable)
        .select()
        .eq('user_id', userId)
        .eq('profile_id', profileId)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((item) =>
            HealthRecordNoteModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<HealthRecordNoteModel> addNote(HealthRecordNoteModel note) async {
    final response = await _client
        .from(AppConfig.healthRecordsTable)
        .insert(note.toSupabaseJson())
        .select()
        .single();
    return HealthRecordNoteModel.fromJson(response);
  }

  Future<HealthRecordNoteModel> updateNote(HealthRecordNoteModel note) async {
    final response = await _client
        .from(AppConfig.healthRecordsTable)
        .update(note.toSupabaseJson())
        .eq('id', note.id)
        .select()
        .single();
    return HealthRecordNoteModel.fromJson(response);
  }

  Future<void> deleteNote(String id) async {
    await _client.from(AppConfig.healthRecordsTable).delete().eq('id', id);
  }

  Future<String> uploadNoteAttachment({
    required String userId,
    required String profileId,
    required String localPath,
  }) async {
    final extension = localPath.contains('.')
        ? localPath.split('.').last.toLowerCase()
        : 'jpg';
    final fileName =
        '$userId/$profileId/records/${DateTime.now().microsecondsSinceEpoch}.$extension';

    try {
      final bytes = await File(localPath).readAsBytes();
      await _client.storage.from(AppConfig.foodImagesBucket).uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _contentTypeFor(extension),
            ),
          );
      return _client.storage
          .from(AppConfig.foodImagesBucket)
          .getPublicUrl(fileName);
    } on StorageException catch (error) {
      throw Exception(_formatStorageError(error));
    }
  }

  String _formatStorageError(StorageException error) {
    final message = error.message.toLowerCase();
    if (message.contains('bucket') && message.contains('not found')) {
      return 'Supabase storage bucket "${AppConfig.foodImagesBucket}" was not found.';
    }
    if (message.contains('permission') || message.contains('policy')) {
      return 'Supabase storage blocked the upload. Check the bucket policies.';
    }
    return error.message;
  }

  String _contentTypeFor(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'heic':
      case 'heif':
        return 'image/heic';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }
}
