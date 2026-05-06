import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/session_service.dart';
import '../../../core/services/subscription_service.dart';
import '../../../data/models/subscription_status_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/user_repository.dart';

class SubscriptionController extends GetxController {
  final _subscriptionService = Get.find<SubscriptionService>();
  final _userRepository = Get.find<UserRepository>();
  final _session = Get.find<SessionService>();

  final isLoading = false.obs;
  final isPurchasing = false.obs;
  final isRestoring = false.obs;
  final isCancelling = false.obs;
  final status = Rxn<SubscriptionStatusModel>();
  final currentUser = Rxn<UserModel>();
  final selectedPlan = SubscriptionPlan.monthly.obs;

  @override
  void onInit() {
    super.onInit();
    loadState();
  }

  Future<void> loadState() async {
    isLoading.value = true;
    try {
      status.value = await _subscriptionService.loadStatus();
      if (_session.userId.value.isNotEmpty) {
        currentUser.value =
            await _userRepository.getCurrentUser(_session.userId.value);
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> buyMonthly() => _buy(SubscriptionPlan.monthly);

  Future<void> buyYearly() => _buy(SubscriptionPlan.yearly);

  void selectPlan(SubscriptionPlan plan) {
    selectedPlan.value = plan;
  }

  Future<void> continueWithSelectedPlan() async {
    if (selectedPlan.value == SubscriptionPlan.yearly) {
      await buyYearly();
      return;
    }
    await buyMonthly();
  }

  Future<void> _buy(SubscriptionPlan plan) async {
    isPurchasing.value = true;
    try {
      status.value = await _subscriptionService.buyPlan(plan);
      Get.snackbar(
        'Membership active',
        plan == SubscriptionPlan.monthly
            ? 'Premium Monthly is now active.'
            : 'Premium Yearly is now active.',
      );
    } finally {
      isPurchasing.value = false;
    }
  }

  Future<void> restorePurchases() async {
    isRestoring.value = true;
    try {
      final restored = await _subscriptionService.restorePurchases();
      status.value = restored;
      if (restored.isPremium) {
        Get.snackbar(
          'Purchases restored',
          '${restored.planName} is available on this account.',
        );
      } else {
        Get.snackbar(
          'No purchases found',
          'No active premium membership was found to restore.',
        );
      }
    } finally {
      isRestoring.value = false;
    }
  }

  Future<void> cancelMembership() async {
    final current = status.value;
    if (current == null || !current.isPremium || current.isCancelled) {
      return;
    }

    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Cancel membership?'),
        content: Text(
          'Your premium access will stay active until ${formatDate(current.renewalDate)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Keep plan'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (confirm != true) {
      return;
    }

    isCancelling.value = true;
    try {
      status.value = await _subscriptionService.cancelMembership();
      Get.snackbar(
        'Membership updated',
        'Your membership will end on ${formatDate(status.value!.renewalDate)}.',
      );
    } finally {
      isCancelling.value = false;
    }
  }

  String formatDate(DateTime value) {
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${value.day} ${monthNames[value.month - 1]} ${value.year}';
  }

  String profileUsageLabel() {
    final totalProfiles = currentUser.value?.profiles.length ?? 0;
    final current = status.value;
    if (current == null) {
      return '$totalProfiles profiles';
    }
    if (current.profileLimit == null) {
      return '$totalProfiles profiles · unlimited allowed';
    }
    return '$totalProfiles of ${current.profileLimit} profile used';
  }

  String planButtonLabel() {
    return selectedPlan.value == SubscriptionPlan.yearly
        ? 'Continue with Pro Yearly'
        : 'Continue with Pro Monthly';
  }
}
