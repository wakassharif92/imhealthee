import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Schedules and cancels local, on-device reminders (medicine doses, routine
/// plan activities, meal plan meals). Nothing here talks to a server —
/// every notification is scheduled directly by the OS from a time already
/// stored on the medicine dose / routine item / meal item.
class NotificationService extends GetxService {
  NotificationService(this._prefs) {
    medicineRemindersEnabled.value =
        _prefs.getBool(_medicineEnabledKey) ?? true;
    routineRemindersEnabled.value =
        _prefs.getBool(_routineEnabledKey) ?? true;
    routineMissedNudgeEnabled.value =
        _prefs.getBool(_routineNudgeEnabledKey) ?? true;
    mealPlanRemindersEnabled.value =
        _prefs.getBool(_mealPlanEnabledKey) ?? true;
    vitalRemindersEnabled.value = _prefs.getBool(_vitalEnabledKey) ?? true;
    healthRemindersEnabled.value = _prefs.getBool(_healthEnabledKey) ?? true;
    appointmentRemindersEnabled.value =
        _prefs.getBool(_appointmentEnabledKey) ?? true;
  }

  final SharedPreferences _prefs;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // _v2: Android notification channels are immutable once created — bumping
  // the id forces a fresh channel with the new alarm sound/volume-stream
  // instead of silently keeping the old channel's settings on devices that
  // already ran the app.
  static const _medicineChannelId = 'medicine_reminders_v2';
  static const _routineChannelId = 'routine_reminders_v2';
  static const _mealPlanChannelId = 'meal_plan_reminders_v2';
  static const _vitalChannelId = 'vital_reminders_v2';
  static const _healthChannelId = 'health_reminders_v2';
  static const _appointmentChannelId = 'appointment_reminders_v1';

  static const _medicineEnabledKey = 'notif_medicine_enabled_v1';
  static const _routineEnabledKey = 'notif_routine_enabled_v1';
  static const _routineNudgeEnabledKey = 'notif_routine_nudge_enabled_v1';
  static const _mealPlanEnabledKey = 'notif_meal_plan_enabled_v1';
  static const _vitalEnabledKey = 'notif_vital_enabled_v1';
  static const _healthEnabledKey = 'notif_health_enabled_v1';
  static const _appointmentEnabledKey = 'notif_appointment_enabled_v1';
  static const _permissionAskedKey = 'notif_permission_asked_v1';

  /// Opens the OS's per-app notification settings screen. Needed because
  /// Android only ever shows its own permission prompt a limited number of
  /// times — once the user has denied it, [requestPermission] returns false
  /// without showing anything, and app settings is the only way back.
  static const _settingsChannel =
      MethodChannel('com.imhealthee.app/notification_settings');

  /// Master, per-module switches. Each controller checks the relevant one
  /// before scheduling; the Notification Settings screen calls the matching
  /// controller's reconcile method right after flipping one, so turning a
  /// module off also cancels anything already scheduled for it.
  final medicineRemindersEnabled = true.obs;
  final routineRemindersEnabled = true.obs;
  final routineMissedNudgeEnabled = true.obs;
  final mealPlanRemindersEnabled = true.obs;
  final vitalRemindersEnabled = true.obs;
  final healthRemindersEnabled = true.obs;
  final appointmentRemindersEnabled = true.obs;

  Future<void> setMedicineRemindersEnabled(bool value) async {
    medicineRemindersEnabled.value = value;
    await _prefs.setBool(_medicineEnabledKey, value);
  }

  Future<void> setRoutineRemindersEnabled(bool value) async {
    routineRemindersEnabled.value = value;
    await _prefs.setBool(_routineEnabledKey, value);
  }

  Future<void> setRoutineMissedNudgeEnabled(bool value) async {
    routineMissedNudgeEnabled.value = value;
    await _prefs.setBool(_routineNudgeEnabledKey, value);
  }

  Future<void> setMealPlanRemindersEnabled(bool value) async {
    mealPlanRemindersEnabled.value = value;
    await _prefs.setBool(_mealPlanEnabledKey, value);
  }

  Future<void> setVitalRemindersEnabled(bool value) async {
    vitalRemindersEnabled.value = value;
    await _prefs.setBool(_vitalEnabledKey, value);
  }

  Future<void> setHealthRemindersEnabled(bool value) async {
    healthRemindersEnabled.value = value;
    await _prefs.setBool(_healthEnabledKey, value);
  }

  Future<void> setAppointmentRemindersEnabled(bool value) async {
    appointmentRemindersEnabled.value = value;
    await _prefs.setBool(_appointmentEnabledKey, value);
  }

  Future<NotificationService> init() async {
    if (_initialized) return this;

    tz_data.initializeTimeZones();
    try {
      final localZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localZone));
    } catch (_) {
      // Falls back to UTC scheduling if the platform timezone lookup fails;
      // reminders will still fire, just anchored to UTC instead of local time.
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    // Plays through the phone's alarm volume (not notification/ringer
    // volume) using a short beep sound bundled at
    // android/app/src/main/res/raw/beep_beep.mp3 — closer to a real alarm
    // than the silent-when-muted default notification chime.
    const alarmSound = RawResourceAndroidNotificationSound('beep_beep');
    const alarmAudioAttributes = AudioAttributesUsage.alarm;
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _medicineChannelId,
        'Medicine reminders',
        description: 'Reminders to take a scheduled medicine dose.',
        importance: Importance.max,
        sound: alarmSound,
        audioAttributesUsage: alarmAudioAttributes,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _routineChannelId,
        'Routine reminders',
        description: 'Reminders for a scheduled routine plan activity.',
        importance: Importance.high,
        sound: alarmSound,
        audioAttributesUsage: alarmAudioAttributes,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _mealPlanChannelId,
        'Meal plan reminders',
        description: 'Reminders for a scheduled meal plan meal.',
        importance: Importance.high,
        sound: alarmSound,
        audioAttributesUsage: alarmAudioAttributes,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _vitalChannelId,
        'Vital reminders',
        description: 'Reminders to take a scheduled vital reading.',
        importance: Importance.max,
        sound: alarmSound,
        audioAttributesUsage: alarmAudioAttributes,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _healthChannelId,
        'Health reminders',
        description:
            'Reminders for an operation, test, therapy session or other '
            'health event.',
        importance: Importance.max,
        sound: alarmSound,
        audioAttributesUsage: alarmAudioAttributes,
      ),
    );

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _appointmentChannelId,
        'Appointment reminders',
        description:
            'Countdown reminders before a doctor appointment or visit.',
        importance: Importance.max,
        sound: alarmSound,
        audioAttributesUsage: alarmAudioAttributes,
      ),
    );

    _initialized = true;
    return this;
  }

  /// Whether the OS currently lets this app post notifications, checked
  /// without prompting. Used to decide if the post-login primer is worth
  /// showing at all.
  Future<bool> areNotificationsEnabled() async {
    if (Platform.isAndroid) {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      return await androidPlugin?.areNotificationsEnabled() ?? false;
    }
    // iOS has no silent "are they on?" check in this plugin, so treat it as
    // unknown and let the primer decide from [hasAskedPermission] instead.
    return false;
  }

  /// True once the post-login primer has run, so it is only ever shown once
  /// per install rather than on every launch.
  bool get hasAskedPermission => _prefs.getBool(_permissionAskedKey) ?? false;

  Future<void> markPermissionAsked() =>
      _prefs.setBool(_permissionAskedKey, true);

  /// Opens this app's notification settings page. The only recovery path
  /// once Android has stopped showing its own permission prompt.
  Future<void> openNotificationSettings() async {
    try {
      await _settingsChannel.invokeMethod<void>('open');
    } on PlatformException {
      // Nothing else to fall back to — the caller has already told the user
      // what to look for in Settings.
    } on MissingPluginException {
      // Older build without the native handler; same as above.
    }
  }

  /// Must be called from a user gesture (e.g. toggling a reminder switch on),
  /// not silently at app start, so the OS permission prompt has context.
  Future<bool> requestPermission() async {
    if (Platform.isIOS || Platform.isMacOS) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? false;
    }
    if (Platform.isAndroid) {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final notificationsGranted =
          await androidPlugin?.requestNotificationsPermission() ?? false;
      await androidPlugin?.requestExactAlarmsPermission();
      return notificationsGranted;
    }
    return true;
  }

  /// Schedules (or replaces) a notification that repeats every day at
  /// [hour]:[minute] local time.
  Future<void> scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required NotificationReminderType type,
  }) async {
    if (!_initialized) await init();

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      _nextInstanceOf(hour, minute),
      _detailsFor(type),
      // alarmClock (not exactAllowWhileIdle) gives these the same OS
      // priority as a real alarm — shows the status-bar alarm icon, is
      // exempt from battery/Doze restrictions without needing the
      // SCHEDULE_EXACT_ALARM runtime check, and on most devices is allowed
      // to sound even in Do Not Disturb mode.
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Schedules (or replaces) a notification that repeats weekly on
  /// [weekday] (1 = Monday ... 7 = Sunday) at [hour]:[minute] local time.
  Future<void> scheduleWeekly({
    required int id,
    required int weekday,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required NotificationReminderType type,
  }) async {
    if (!_initialized) await init();

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      _nextInstanceOfWeekday(weekday, hour, minute),
      _detailsFor(type),
      // alarmClock (not exactAllowWhileIdle) gives these the same OS
      // priority as a real alarm — shows the status-bar alarm icon, is
      // exempt from battery/Doze restrictions without needing the
      // SCHEDULE_EXACT_ALARM runtime check, and on most devices is allowed
      // to sound even in Do Not Disturb mode.
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Schedules a one-shot (non-repeating) notification at an exact date and
  /// time — used for the "routine activity still not marked done" nudge,
  /// which is re-evaluated and re-scheduled fresh each day rather than
  /// repeating blindly.
  Future<void> scheduleOnceAt({
    required int id,
    required DateTime dateTime,
    required String title,
    required String body,
    required NotificationReminderType type,
  }) async {
    if (!_initialized) await init();
    final scheduled = tz.TZDateTime.from(dateTime, tz.local);
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) {
      return;
    }
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      _detailsFor(type),
      // alarmClock (not exactAllowWhileIdle) gives these the same OS
      // priority as a real alarm — shows the status-bar alarm icon, is
      // exempt from battery/Doze restrictions without needing the
      // SCHEDULE_EXACT_ALARM runtime check, and on most devices is allowed
      // to sound even in Do Not Disturb mode.
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  NotificationDetails _detailsFor(NotificationReminderType type) {
    final (channelId, channelName) = switch (type) {
      NotificationReminderType.medicine => (_medicineChannelId, 'Medicine reminders'),
      NotificationReminderType.routine => (_routineChannelId, 'Routine reminders'),
      NotificationReminderType.mealPlan => (_mealPlanChannelId, 'Meal plan reminders'),
      NotificationReminderType.vital => (_vitalChannelId, 'Vital reminders'),
      NotificationReminderType.health => (_healthChannelId, 'Health reminders'),
      NotificationReminderType.appointment => (
          _appointmentChannelId,
          'Appointment reminders'
        ),
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  Future<void> cancel(int id) async {
    if (!_initialized) await init();
    await _plugin.cancel(id);
  }

  Future<void> cancelAllForIds(Iterable<int> ids) async {
    for (final id in ids) {
      await cancel(id);
    }
  }

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextInstanceOfWeekday(int weekday, int hour, int minute) {
    var scheduled = _nextInstanceOf(hour, minute);
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// Stable, positive 31-bit notification id derived from a string key, so
  /// the same dose/item always maps to the same id (needed to update or
  /// cancel a specific reminder later).
  static int idFor(String key) => key.hashCode & 0x7FFFFFFF;
}

enum NotificationReminderType {
  medicine,
  routine,
  mealPlan,
  vital,
  health,
  appointment,
}
