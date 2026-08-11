import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/session_service.dart';
import '../../../core/services/subscription_service.dart';
import '../../../data/models/subscription_status_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../routes/app_routes.dart';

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
  final storeProductsStatus = Rxn<StoreProductsStatus>();
  Worker? _statusWorker;

  @override
  void onInit() {
    super.onInit();
    _statusWorker = ever<SubscriptionStatusModel?>(
      _subscriptionService.currentStatus,
      (value) {
        if (value != null) {
          status.value = value;
        }
      },
    );
    loadState();
  }

  Future<void> loadState() async {
    isLoading.value = true;
    try {
      status.value = await _subscriptionService.loadStatus();
      storeProductsStatus.value =
          await _subscriptionService.loadStoreProductsStatus();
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
    final storeStatus = storeProductsStatus.value;
    if (storeStatus != null) {
      final canBuy = plan == SubscriptionPlan.yearly
          ? storeStatus.canPurchaseYearly
          : storeStatus.canPurchaseMonthly;
      if (!canBuy) {
        Get.snackbar(
          'Membership',
          storeStatus.errorMessage ??
              'This membership is not available from the App Store right now.',
        );
        return;
      }
    }

    isPurchasing.value = true;
    try {
      status.value = await _subscriptionService.buyPlan(plan);
      storeProductsStatus.value =
          await _subscriptionService.loadStoreProductsStatus();
      Get.snackbar(
        'Membership active',
        plan == SubscriptionPlan.monthly
            ? 'Premium Monthly is now active.'
            : 'Premium Yearly is now active.',
      );
      Get.offAllNamed(AppRoutes.foodLog);
    } on PurchaseCancelledException {
      // Closing the App Store sheet is a normal user action, not an error.
    } catch (error) {
      Get.snackbar('Membership', '$error');
    } finally {
      isPurchasing.value = false;
    }
  }

  Future<void> restorePurchases() async {
    isRestoring.value = true;
    try {
      final restored = await _subscriptionService.restorePurchases();
      status.value = restored;
      storeProductsStatus.value =
          await _subscriptionService.loadStoreProductsStatus();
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
    } catch (error) {
      Get.snackbar('Restore purchases', '$error');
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
          'You will be taken to the App Store subscription settings. Any cancellation will still stay active until ${formatDate(current.renewalDate)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Open App Store'),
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
        'Manage membership',
        'Use the App Store page to cancel or manage your subscription. Renewal changes will sync back automatically.',
      );
    } catch (error) {
      Get.snackbar('Membership', '$error');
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

  bool canBuySelectedPlan() {
    final storeStatus = storeProductsStatus.value;
    if (storeStatus == null) {
      return false;
    }
    return selectedPlan.value == SubscriptionPlan.yearly
        ? storeStatus.canPurchaseYearly
        : storeStatus.canPurchaseMonthly;
  }

  @override
  void onClose() {
    _statusWorker?.dispose();
    super.onClose();
  }
}
