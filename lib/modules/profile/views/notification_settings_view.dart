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
