import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/notification_service.dart';
import '../../health_hub/controllers/health_hub_controller.dart';
import '../../meal_plan/controllers/meal_plan_controller.dart';
import '../../routine_plan/controllers/routine_plan_controller.dart';

/// Per-module reminder toggles. Turning a module off both stops future
/// scheduling and cancels anything already scheduled for it, by calling
/// straight into that module's controller right after flipping the switch.
class NotificationSettingsView extends StatelessWidget {
  const NotificationSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final notifications = Get.find<NotificationService>();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Choose which reminders you want to receive. These are local '
              'reminders scheduled on your device from the times you set — '
              'no data leaves your phone to send them.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurface.withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 16),
            _SystemPermissionBanner(notifications: notifications),
            Card(
              child: Obx(
                () => SwitchListTile.adaptive(
                  value: notifications.medicineRemindersEnabled.value,
                  onChanged: (value) async {
                    await notifications.setMedicineRemindersEnabled(value);
                    if (Get.isRegistered<HealthHubController>()) {
                      await Get.find<HealthHubController>()
                          .reconcileMedicineReminders();
                    }
                  },
                  title: const Text('Medicine reminders'),
                  subtitle: const Text('Notify me at each dose time.'),
                  secondary: const Icon(Icons.medication_outlined),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  Obx(
                    () => SwitchListTile.adaptive(
                      value: notifications.routineRemindersEnabled.value,
                      onChanged: (value) async {
                        await notifications.setRoutineRemindersEnabled(value);
                        if (Get.isRegistered<RoutinePlanController>()) {
                          await Get.find<RoutinePlanController>()
                              .reconcileAllReminders();
                        }
                      },
                      title: const Text('Routine reminders'),
                      subtitle: const Text(
                        'Notify me when a routine activity is due.',
                      ),
                      secondary: const Icon(Icons.event_repeat_rounded),
                    ),
                  ),
                  const Divider(height: 1),
                  Obx(
                    () => SwitchListTile.adaptive(
                      value: notifications.routineMissedNudgeEnabled.value,
                      onChanged: notifications.routineRemindersEnabled.value
                          ? (value) async {
                              await notifications
                                  .setRoutineMissedNudgeEnabled(value);
                              if (Get.isRegistered<RoutinePlanController>()) {
                                await Get.find<RoutinePlanController>()
                                    .reconcileAllReminders();
                              }
                            }
                          : null,
                      title: const Text('Missed-activity nudge'),
                      subtitle: const Text(
                        "A follow-up if an activity is still not marked "
                        "done shortly after its time.",
                      ),
                      secondary: const Icon(Icons.notifications_active_outlined),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Obx(
                () => SwitchListTile.adaptive(
                  value: notifications.vitalRemindersEnabled.value,
                  onChanged: (value) async {
                    await notifications.setVitalRemindersEnabled(value);
                    if (Get.isRegistered<HealthHubController>()) {
                      await Get.find<HealthHubController>()
                          .reconcileVitalReminders();
                    }
                  },
                  title: const Text('Vital reminders'),
                  subtitle: const Text(
                    'Notify me to take a vital reading (glucose, blood pressure, etc.).',
                  ),
                  secondary: const Icon(Icons.monitor_heart_outlined),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Obx(
                () => SwitchListTile.adaptive(
                  value: notifications.healthRemindersEnabled.value,
                  onChanged: (value) async {
                    await notifications.setHealthRemindersEnabled(value);
                    if (Get.isRegistered<HealthHubController>()) {
                      await Get.find<HealthHubController>()
                          .reconcileHealthReminders();
                    }
                  },
                  title: const Text('Health reminders'),
                  subtitle: const Text(
                    'Operations, tests, therapy sessions and follow-ups.',
                  ),
                  secondary: const Icon(Icons.medical_information_outlined),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Obx(
                () => SwitchListTile.adaptive(
                  value: notifications.appointmentRemindersEnabled.value,
                  onChanged: (value) async {
                    await notifications.setAppointmentRemindersEnabled(value);
                    if (Get.isRegistered<HealthHubController>()) {
                      await Get.find<HealthHubController>()
                          .reconcileAppointmentReminders();
                    }
                  },
                  title: const Text('Appointment reminders'),
                  subtitle: const Text(
                    'Alert me a day before, then 1 hour and 30 minutes before a visit.',
                  ),
                  secondary: const Icon(Icons.event_available_outlined),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Obx(
                () => SwitchListTile.adaptive(
                  value: notifications.mealPlanRemindersEnabled.value,
                  onChanged: (value) async {
                    await notifications.setMealPlanRemindersEnabled(value);
                    if (Get.isRegistered<MealPlanController>()) {
                      await Get.find<MealPlanController>()
                          .reconcileAllMealReminders();
                    }
                  },
                  title: const Text('Meal Plan reminders'),
                  subtitle: const Text('Notify me at each planned meal time.'),
                  secondary: const Icon(Icons.calendar_month_outlined),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown only when the OS itself is blocking notifications for the app, in
/// which case every switch below is a no-op — without this the screen looks
/// like reminders are on while nothing can actually be delivered.
class _SystemPermissionBanner extends StatefulWidget {
  const _SystemPermissionBanner({required this.notifications});

  final NotificationService notifications;

  @override
  State<_SystemPermissionBanner> createState() =>
      _SystemPermissionBannerState();
}

class _SystemPermissionBannerState extends State<_SystemPermissionBanner>
    with WidgetsBindingObserver {
  bool _blocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-check on return from the system settings screen so the banner
    // disappears as soon as the user grants permission there.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final enabled = await widget.notifications.areNotificationsEnabled();
    if (!mounted) return;
    setState(() => _blocked = !enabled);
  }

  @override
  Widget build(BuildContext context) {
    if (!_blocked) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        color: colors.errorContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.notifications_off_rounded,
                    color: colors.onErrorContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Notifications are blocked',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Your phone is blocking notifications for ImHealthee, so none '
                'of the reminders below can reach you until you allow them.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onErrorContainer,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: widget.notifications.openNotificationSettings,
                  child: const Text('Open Settings'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
