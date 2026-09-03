import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/remote_config_service.dart';
import '../../../core/widgets/limited_time_offer_banner.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../../../data/models/subscription_status_model.dart';
import '../controllers/subscription_controller.dart';
import 'subscription_view.dart' show LimitsTable, PlanDetailsView;

class OfferModalView extends GetView<SubscriptionController> {
  const OfferModalView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          final status = controller.status.value;
          final isLoading = controller.isLoading.value || status == null;
          final selectedPlan = controller.selectedPlan.value;
          final remoteConfig = Get.find<RemoteConfigService>();
          final offerActive = remoteConfig.isOfferActive.value;

          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Unlock IMHealthee Family',
                      style: textTheme.headlineMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _roundIconButton(
                    context,
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Upgrade for more AI credits and up to 4 family profiles.',
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.onSurface.withValues(alpha: 0.82),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              if (offerActive) const LimitedTimeOfferBanner(),
              Row(
                children: [
                  Expanded(
                    child: _planCard(
                      context,
                      isSelected: selectedPlan == SubscriptionPlan.monthly,
                      badge: 'Flexible',
                      title: 'Family Monthly',
                      price:
                          controller.planPriceLabel(SubscriptionPlan.monthly),
                      originalPrice: offerActive
                          ? controller.originalPriceLabel(
                              SubscriptionPlan.monthly,
                            )
                          : null,
                      offerBadgeLabel: remoteConfig.offerBadgeLabel.value,
                      subtitle: 'Billed every month',
                      onTap: isLoading
                          ? null
                          : () => controller.selectPlan(
                                SubscriptionPlan.monthly,
                              ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _planCard(
                      context,
                      isSelected: selectedPlan == SubscriptionPlan.yearly,
                      badge: 'Best value',
                      title: 'Family Annual',
                      price: controller.planPriceLabel(SubscriptionPlan.yearly),
                      originalPrice: offerActive
                          ? controller.originalPriceLabel(
                              SubscriptionPlan.yearly,
                            )
                          : null,
                      offerBadgeLabel: remoteConfig.offerBadgeLabel.value,
                      subtitle: 'Billed every 12 months',
                      onTap: isLoading
                          ? null
                          : () => controller.selectPlan(
                                SubscriptionPlan.yearly,
                              ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.85),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Plan preview',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const LimitsTable(),
                    const SizedBox(height: 12),
                    Text(
                      'AI credits renew every month on every plan, including Annual.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurface.withValues(alpha: 0.68),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: isLoading || controller.isPurchasing.value
                      ? null
                      : () {
                          Navigator.of(context).maybePop();
                          Get.to(() => const PlanDetailsView());
                        },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                  child: controller.isPurchasing.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'View plans',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: Text(
                    'Maybe later',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _planCard(
    BuildContext context, {
    required bool isSelected,
    required String badge,
    required String title,
    required String? price,
    required String? originalPrice,
    required String offerBadgeLabel,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.primary
              : colors.surfaceContainerHighest.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _badge(context, label: badge, isLight: !isSelected),
            const SizedBox(height: 14),
            Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                color: isSelected ? colors.onPrimary : colors.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (price == null)
              SkeletonBox(
                width: 84,
                height: 22,
                color: isSelected ? colors.onPrimary : colors.onSurface,
              )
            else ...[
              if (originalPrice != null && originalPrice.isNotEmpty) ...[
                Row(
                  children: [
                    Text(
                      originalPrice,
                      style: textTheme.bodyMedium?.copyWith(
                        color: (isSelected ? colors.onPrimary : colors.onSurface)
                            .withValues(alpha: 0.6),
                        decoration: TextDecoration.lineThrough,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colors.onPrimary.withValues(alpha: 0.18)
                            : colors.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        offerBadgeLabel,
                        style: TextStyle(
                          color: isSelected ? colors.onPrimary : colors.error,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
              ],
              Text(
                price,
                style: textTheme.titleLarge?.copyWith(
                  color: isSelected ? colors.onPrimary : colors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: textTheme.bodySmall?.copyWith(
                color: isSelected
                    ? colors.onPrimary.withValues(alpha: 0.84)
                    : colors.onSurface.withValues(alpha: 0.68),
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(
    BuildContext context, {
    required String label,
    required bool isLight,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isLight ? colors.surface : Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.primary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _roundIconButton(
    BuildContext context, {
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: colors.primary,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: colors.onPrimary,
          size: 18,
        ),
      ),
    );
  }
}
