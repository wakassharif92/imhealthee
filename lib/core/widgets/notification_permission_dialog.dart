import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/notification_service.dart';

/// Asks for notification permission right after login, so the user never has
/// to discover it themselves in phone settings.
///
/// This deliberately shows an in-app explainer *before* triggering the OS
/// prompt. Android only offers its own permission dialog a limited number of
/// times — once the user denies it, [NotificationService.requestPermission]
/// returns false without showing anything and app settings becomes the only
/// way back. Explaining first means the OS prompt is only spent when the user
/// has already said yes here, and if it turns out to be spent already we can
/// send them straight to the settings page instead of leaving them stuck.
class NotificationPermissionDialog extends StatelessWidget {
  const NotificationPermissionDialog({super.key});

  /// Shows the primer if it is still useful: never twice, and never when
  /// notifications are already allowed.
  ///
  /// Returns true/false for the outcome when the user was actually asked, and
  /// **null when nothing was shown** — the caller reports this to analytics,
  /// and treating "already asked on a previous launch" as a denial would log a
  /// false refusal on every single app start.
  static Future<bool?> showIfNeeded(NotificationService notifications) async {
    if (await notifications.areNotificationsEnabled()) {
      await notifications.markPermissionAsked();
      return null;
    }
    if (notifications.hasAskedPermission) return null;

    await notifications.markPermissionAsked();

    final wantsReminders = await Get.dialog<bool>(
          const NotificationPermissionDialog(),
          barrierDismissible: false,
        ) ??
        false;
    if (!wantsReminders) return false;

    final granted = await notifications.requestPermission();
    if (granted) return true;

    // The OS prompt either was declined just now or had already been spent
    // on a previous install run, in which case nothing appeared at all.
    // Either way, settings is the only remaining path.
    await _showBlockedSheet(notifications);
    return false;
  }

  static Future<void> _showBlockedSheet(
    NotificationService notifications,
  ) async {
    await Get.dialog<void>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Turn reminders on in Settings'),
        content: const Text(
          'Notifications are currently blocked for ImHealthee, so medicine, '
          'vital and appointment reminders will not alert you.\n\n'
          'Open Settings and allow notifications to switch them back on.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<void>(),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () async {
              Get.back<void>();
              await notifications.openNotificationSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.notifications_active_rounded,
              color: colors.onPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Turn on reminders?',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ImHealthee can alert you at the times you set, so nothing gets '
            'missed:',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          Text(
            '- Medicine doses\n'
            '- Vital readings\n'
            '- Doctor appointments and health events\n'
            '- Planned meals and routine activities',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          Text(
            'These are scheduled on your phone from times you enter — no data '
            'leaves your device to send them. You can change any of this later '
            'in Profile > Notifications.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back<bool>(result: false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Get.back<bool>(result: true),
          child: const Text('Turn on'),
        ),
      ],
    );
  }
}
