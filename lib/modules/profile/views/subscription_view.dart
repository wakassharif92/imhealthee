import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/widgets/app_gradient_background.dart';
import '../../../data/models/subscription_status_model.dart';
import '../controllers/subscription_controller.dart';

class SubscriptionView extends GetView<SubscriptionController> {
  const SubscriptionView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: Obx(() {
            final status = controller.status.value;
            if (controller.isLoading.value || status == null) {
              return const Center(child: CircularProgressIndicator());
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                Row(
                  children: [
                    _BackButton(onTap: Get.back),
                    const SizedBox(width: 14),
                    Text(
                      'Membership',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _SimpleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PillLabel(
                        text: status.plan == SubscriptionPlan.free
                            ? 'Free plan'
                            : status.plan == SubscriptionPlan.monthly
                                ? 'Monthly plan'
                                : 'Yearly plan',
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Active plan',
                        style: textTheme.titleSmall?.copyWith(
                          color: colors.onSurface.withValues(alpha: 0.62),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        status.plan == SubscriptionPlan.free
                            ? 'Free'
                            : status.plan == SubscriptionPlan.monthly
                                ? 'Pro Monthly'
                                : 'Pro Yearly',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        status.isCancelled
                            ? 'Your membership is cancelled and stays active until ${controller.formatDate(status.cancelAt ?? status.renewalDate)}.'
                            : status.isPremium
                                ? 'Your membership renews on ${controller.formatDate(status.renewalDate)}.'
                                : 'You are currently using the free plan.',
                        style: textTheme.bodyMedium?.copyWith(height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _SimpleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Actions',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Open plan details to compare memberships, view benefits, and manage billing options.',
                        style: textTheme.bodyMedium?.copyWith(height: 1.45),
                      ),
                      const SizedBox(height: 22),
                      _PrimaryMembershipButton(
                        label: status.isPremium
                            ? 'View plan details'
                            : 'Buy membership',
                        onTap: () => Get.to(() => const PlanDetailsView()),
                      ),
                      const SizedBox(height: 14),
                      _SecondaryMembershipButton(
                        label: controller.isRestoring.value
                            ? 'Restoring...'
                            : 'Restore purchases',
                        onTap: controller.isRestoring.value
                            ? null
                            : controller.restorePurchases,
                      ),
                      if (status.isPremium) ...[
                        const SizedBox(height: 14),
                        _SecondaryMembershipButton(
                          label: controller.isCancelling.value
                              ? 'Cancelling...'
                              : status.isCancelled
                                  ? 'Cancellation scheduled'
                                  : 'Cancel membership',
                          onTap: controller.isCancelling.value ||
                                  status.isCancelled
                              ? null
                              : controller.cancelMembership,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _SimpleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Remaining tokens',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Your remaining monthly allowance based on the current plan.',
                        style: textTheme.bodyMedium?.copyWith(height: 1.45),
                      ),
                      const SizedBox(height: 24),
                      _TokenRow(
                        label: 'Food image scans',
                        value: '${status.remainingImages} left',
                      ),
                      _TokenRow(
                        label: 'AI insights',
                        value: '${status.remainingAi} left',
                      ),
                      _TokenRow(
                        label: 'Profiles',
                        value: status.profileLimit == null
                            ? 'Unlimited'
                            : '${status.profileLimit} left',
                      ),
                      _TokenRow(
                        label:
                            status.isPremium ? 'Renewal date' : 'Next refill',
                        value: controller.formatDate(
                          status.isPremium
                              ? status.renewalDate
                              : status.nextRefillDate,
                        ),
                      ),
                      if (status.isCancelled)
                        _TokenRow(
                          label: 'Membership ends',
                          value: controller.formatDate(
                            status.cancelAt ?? status.renewalDate,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class PlanDetailsView extends GetView<SubscriptionController> {
  const PlanDetailsView({Key? key}) : super(key: key);

  Future<void> _openExternalLink(String url) async {
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      Get.snackbar('Links', 'Could not open the link right now.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final storeName = defaultTargetPlatform == TargetPlatform.iOS
        ? 'App Store'
        : 'Google Play';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: Obx(() {
            final status = controller.status.value;
            final storeStatus = controller.storeProductsStatus.value;
            if (status == null) {
              return const Center(child: CircularProgressIndicator());
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                Row(
                  children: [
                    _BackButton(onTap: Get.back),
                    const SizedBox(width: 14),
                    Text(
                      'Plan Details',
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Choose your plan',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 18),
                _PlanChoiceCard(
                  isSelected:
                      controller.selectedPlan.value == SubscriptionPlan.monthly,
                  badge: 'Monthly flexibility',
                  title: 'Pro Monthly',
                  price: 'Rs1300',
                  subtitle: 'Flexible month-to-month access',
                  renewLabel: 'Auto-renews every month',
                  footer: '500 AI insights · 100 scans · unlimited profiles',
                  onTap: () => controller.selectPlan(SubscriptionPlan.monthly),
                ),
                const SizedBox(height: 14),
                _PlanChoiceCard(
                  isSelected:
                      controller.selectedPlan.value == SubscriptionPlan.yearly,
                  badge: 'Save 37%',
                  title: 'Pro Yearly',
                  price: 'Rs9900',
                  subtitle: 'Best value for power users',
                  renewLabel: 'Auto-renews every 12 months',
                  footer: 'Only Rs9900 / year',
                  onTap: () => controller.selectPlan(SubscriptionPlan.yearly),
                ),
                const SizedBox(height: 18),
                if (storeStatus != null && !storeStatus.hasAllProducts) ...[
                  _SimpleCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'App Store availability',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          storeStatus.errorMessage ??
                              'Some subscription products are not available right now. Please try again later or restore an existing purchase.',
                          style: textTheme.bodyMedium?.copyWith(height: 1.45),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                _SimpleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Monthly usage limits',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Free is designed for lighter use. Pro Monthly and Pro Yearly raise the ceiling substantially.',
                        style: textTheme.bodyMedium?.copyWith(height: 1.45),
                      ),
                      const SizedBox(height: 18),
                      const _LimitsTable(),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _SimpleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Plan notes',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const _NoteText(
                        'Free accounts can keep using the app within the free monthly limits. Upgrade to Pro anytime for higher usage limits.',
                      ),
                      const SizedBox(height: 14),
                      _NoteText(
                        'Paid plans renew through $storeName. You can cancel from your device subscription settings.',
                      ),
                      const SizedBox(height: 14),
                      const _NoteText(
                        'Auto-renewable subscriptions continue until cancelled. Manage or cancel anytime from your device subscription settings.',
                      ),
                      // const SizedBox(height: 18),
                      // _SubscriptionDetailsBox(
                      //   selectedPlan: controller.selectedPlan.value,
                      // ),
                      // const SizedBox(height: 20),
                      RichText(
                        text: TextSpan(
                          style: textTheme.bodyLarge?.copyWith(
                            fontSize: 15,
                            height: 1.45,
                            color: colors.onSurface,
                          ),
                          children: [
                            const TextSpan(
                              text: 'By continuing, you agree to the ',
                            ),
                            TextSpan(
                              text: 'Privacy Policy',
                              recognizer: TapGestureRecognizer()
                                ..onTap = () => _openExternalLink(
                                      AppConfig.privacyPolicyUrl,
                                    ),
                              style: TextStyle(
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.w700,
                                color: colors.onSurface,
                              ),
                            ),
                            const TextSpan(text: ' and '),
                            TextSpan(
                              text: 'Terms of Use',
                              recognizer: TapGestureRecognizer()
                                ..onTap = () => _openExternalLink(
                                      AppConfig.termsOfUseUrl,
                                    ),
                              style: TextStyle(
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.w700,
                                color: colors.onSurface,
                              ),
                            ),
                            const TextSpan(text: ' (EULA).'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _PrimaryMembershipButton(
                        label: controller.isPurchasing.value
                            ? 'Processing...'
                            : controller.planButtonLabel(),
                        onTap: controller.isPurchasing.value ||
                                !controller.canBuySelectedPlan()
                            ? null
                            : () async {
                                await controller.continueWithSelectedPlan();
                                if (Get.isOverlaysOpen) {
                                  return;
                                }
                                if (Get.currentRoute.isNotEmpty) {
                                  // Get.back();
                                }
                              },
                      ),
                      const SizedBox(height: 14),
                      _SecondaryMembershipButton(
                        label: controller.isRestoring.value
                            ? 'Restoring...'
                            : 'Restore purchases',
                        onTap: controller.isRestoring.value
                            ? null
                            : controller.restorePurchases,
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF3D5308),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: Get.back,
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 18,
          ),
        ),
      ),
    );
  }
}

class _SimpleCard extends StatelessWidget {
  const _SimpleCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.82),
        ),
      ),
      child: child,
    );
  }
}

class _PillLabel extends StatelessWidget {
  const _PillLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _PrimaryMembershipButton extends StatelessWidget {
  const _PrimaryMembershipButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        onPressed: onTap,
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}

class _SecondaryMembershipButton extends StatelessWidget {
  const _SecondaryMembershipButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          side: BorderSide(color: colors.primary, width: 1.2),
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        onPressed: onTap,
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}

class _TokenRow extends StatelessWidget {
  const _TokenRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanChoiceCard extends StatelessWidget {
  const _PlanChoiceCard({
    required this.isSelected,
    required this.badge,
    required this.title,
    required this.price,
    required this.subtitle,
    required this.renewLabel,
    required this.footer,
    required this.onTap,
  });

  final bool isSelected;
  final String badge;
  final String title;
  final String price;
  final String subtitle;
  final String renewLabel;
  final String footer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final background =
        isSelected ? colors.primary : Colors.white.withValues(alpha: 0.55);
    final foreground = isSelected ? Colors.white : colors.onSurface;
    final muted = isSelected
        ? Colors.white.withValues(alpha: 0.7)
        : colors.onSurface.withValues(alpha: 0.5);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: Colors.white.withValues(alpha: isSelected ? 0.18 : 0.86),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : colors.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badge,
                            style: textTheme.titleSmall?.copyWith(
                              color: isSelected ? colors.primary : Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          style: textTheme.titleLarge?.copyWith(
                            color: foreground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        // const SizedBox(height: 10),
                        // Text(
                        //   subtitle,
                        //   style: textTheme.bodyMedium?.copyWith(
                        //     color: muted,
                        //     height: 1.3,
                        //     fontWeight: FontWeight.w500,
                        //   ),
                        // ),
                        // const SizedBox(height: 12),
                        // Text(
                        //   footer,
                        //   style: textTheme.bodyMedium?.copyWith(
                        //     color: foreground,
                        //     fontWeight: FontWeight.w700,
                        //     height: 1.3,
                        //   ),
                        // ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 152,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          price,
                          style: textTheme.titleLarge?.copyWith(
                            color: foreground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          renewLabel,
                          textAlign: TextAlign.right,
                          style: textTheme.bodyMedium?.copyWith(
                            color: muted,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                        ),
                        // const SizedBox(height: 20),
                        // Container(
                        //   width: 28,
                        //   height: 28,
                        //   decoration: BoxDecoration(
                        //     shape: BoxShape.circle,
                        //     border: Border.all(
                        //       color: isSelected
                        //           ? Colors.white
                        //           : Colors.white.withValues(alpha: 0.9),
                        //       width: 1.4,
                        //     ),
                        //   ),
                        //   child: isSelected
                        //       ? const Icon(
                        //           Icons.check_rounded,
                        //           color: Colors.white,
                        //           size: 18,
                        //         )
                        //       : null,
                        // ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LimitsTable extends StatelessWidget {
  const _LimitsTable();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.12),
        ),
      ),
      child: const Column(
        children: [
          _LimitsHeaderRow(),
          _LimitValueRow(
            label: 'AI insights',
            free: '5',
            monthly: '500',
            yearly: '500',
            highlightYearly: true,
          ),
          _LimitValueRow(
            label: 'Food image scans',
            free: '3',
            monthly: '100',
            yearly: '100',
            highlightYearly: true,
          ),
          _LimitValueRow(
            label: 'Profiles',
            free: '1',
            monthly: '∞',
            yearly: '∞',
            highlightYearly: true,
          ),
        ],
      ),
    );
  }
}

class _LimitsHeaderRow extends StatelessWidget {
  const _LimitsHeaderRow();

  @override
  Widget build(BuildContext context) {
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              'Feature',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: muted,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                'Free',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: muted,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                'Monthly',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: muted,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                'Yearly',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: muted,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitValueRow extends StatelessWidget {
  const _LimitValueRow({
    required this.label,
    required this.free,
    required this.monthly,
    required this.yearly,
    this.highlightYearly = false,
  });

  final String label;
  final String free;
  final String monthly;
  final String yearly;
  final bool highlightYearly;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final rowText = Theme.of(context).textTheme.titleSmall?.copyWith(
          color: colors.onSurface,
          fontWeight: FontWeight.w500,
          height: 1.35,
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.black.withValues(alpha: 0.1)),
        ),
      ),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text(label, style: rowText)),
          Expanded(child: Center(child: Text(free, style: rowText))),
          Expanded(
              flex: 2, child: Center(child: Text(monthly, style: rowText))),
          Expanded(
            flex: 2,
            child: Center(
              child: Text(
                yearly,
                style: rowText?.copyWith(
                  fontWeight:
                      highlightYearly ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteText extends StatelessWidget {
  const _NoteText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
    );
  }
}
