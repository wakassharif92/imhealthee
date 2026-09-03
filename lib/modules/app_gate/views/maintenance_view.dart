import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/remote_config_service.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/app_gradient_background.dart';

/// Full-screen, non-dismissible blocker shown when the server has
/// maintenance_mode enabled. There is deliberately no way to bypass this.
class MaintenanceView extends StatelessWidget {
  const MaintenanceView({super.key});

  @override
  Widget build(BuildContext context) {
    final remoteConfig = Get.find<RemoteConfigService>();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.build_circle_outlined,
                      color: colors.onPrimary,
                      size: 44,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Obx(
                    () => Text(
                      remoteConfig.maintenanceTitle.value,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colors.onSurface,
                          ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Obx(
                    () => Text(
                      remoteConfig.maintenanceMessage.value,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: colors.onSurface.withValues(alpha: 0.75),
                            height: 1.45,
                          ),
                    ),
                  ),
                  Obx(() {
                    final until = remoteConfig.maintenanceUntil.value;
                    if (until == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Text(
                        'Expected back by ${AppDateUtils.dayDateLabel(until.toLocal())}, ${AppDateUtils.shortTime(until.toLocal())}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colors.onSurface.withValues(alpha: 0.6),
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
