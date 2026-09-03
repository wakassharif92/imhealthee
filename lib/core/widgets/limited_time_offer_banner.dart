import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/remote_config_service.dart';

/// Self-contained "limited time offer" strip shown above subscription plan
/// choices while a backend-driven promotional offer is active. Deliberately
/// avoids stating a percentage — the discount amount varies slightly by
/// country/currency, so a fixed "50% OFF" style claim would be inaccurate
/// for some regions.
class LimitedTimeOfferBanner extends StatelessWidget {
  const LimitedTimeOfferBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final remoteConfig = Get.find<RemoteConfigService>();
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Obx(() {
      if (!remoteConfig.isOfferActive.value) {
        return const SizedBox.shrink();
      }

      return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: colors.error.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.error.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.error,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LIMITED TIME OFFER',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Lock in this price before it goes back up.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurface.withValues(alpha: 0.72),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
