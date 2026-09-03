import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/remote_config_service.dart';

/// Dismissible banner driven by the server's `is_announcement` flag.
/// Dismissing only hides it for the current app session — it reappears on
/// next launch as long as the flag stays on, matching "show whenever
/// enabled" rather than a permanent per-user dismiss.
class AnnouncementBanner extends StatefulWidget {
  const AnnouncementBanner({super.key});

  @override
  State<AnnouncementBanner> createState() => _AnnouncementBannerState();
}

class _AnnouncementBannerState extends State<AnnouncementBanner> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<RemoteConfigService>()) {
      return const SizedBox.shrink();
    }
    final remoteConfig = Get.find<RemoteConfigService>();
    final colors = Theme.of(context).colorScheme;

    return Obx(() {
      final message = remoteConfig.announcementMessage.value;
      if (_dismissed || !remoteConfig.isAnnouncementEnabled.value || message.isEmpty) {
        return const SizedBox.shrink();
      }
      final title = remoteConfig.announcementTitle.value;

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.campaign_outlined, color: colors.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title.isNotEmpty) ...[
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      message,
                      style: TextStyle(
                        color: colors.onSurface.withValues(alpha: 0.85),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => setState(() => _dismissed = true),
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colors.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
