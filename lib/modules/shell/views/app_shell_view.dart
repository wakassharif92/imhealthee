import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/session_service.dart';
import '../../../core/services/subscription_service.dart';
import '../../../core/widgets/ai_consent_dialog.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/app_gradient_background.dart';
import '../../../data/providers/social_provider.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../routes/app_routes.dart';
import '../../food_log/views/add_food_view.dart';
import '../../food_log/views/food_log_view.dart';

import '../../profile/views/profile_view.dart';
import '../../profile/views/offer_modal_view.dart';
import '../../profile/controllers/subscription_controller.dart';
import '../../social/views/shared_feed_view.dart';
import '../../steps/views/steps_view.dart';
import '../controllers/app_shell_controller.dart';

class AppShellView extends StatefulWidget {
  const AppShellView({
    Key? key,
    this.initialRoute = AppRoutes.home,
  }) : super(key: key);

  final String initialRoute;

  @override
  State<AppShellView> createState() => _AppShellViewState();
}

class _AppShellViewState extends State<AppShellView> {
  late final AppShellController controller;
  late final SessionService _session;
  late final SubscriptionService _subscriptionService;
  late final UserRepository _userRepository;
  late final SocialProvider _socialProvider;

  @override
  void initState() {
    super.initState();
    controller = Get.find<AppShellController>();
    _session = Get.find<SessionService>();
    _subscriptionService = Get.find<SubscriptionService>();
    _userRepository = Get.find<UserRepository>();
    _socialProvider = Get.find<SocialProvider>();
    controller.syncToRoute(widget.initialRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showStartupDialogs();
    });
  }

  Future<void> _showStartupDialogs() async {
    await _showAiConsentIfNeeded();
    await _showOfferIfNeeded();
  }

  Future<void> _showAiConsentIfNeeded() async {
    if (!mounted || _session.hasGrantedAiConsent.value) {
      return;
    }

    final agreed = await AIConsentDialog.show();
    if (!mounted || !agreed) {
      return;
    }

    await _grantAiConsent();
  }

  Future<void> _showOfferIfNeeded() async {
    if (!mounted ||
        _session.hasShownOfferThisLaunch ||
        !_session.hasGrantedAiConsent.value) {
      return;
    }

    final status = await _subscriptionService.loadStatus();
    if (!mounted || status.isPremium) {
      return;
    }

    _session.markOfferShown();

    if (!Get.isRegistered<SubscriptionController>()) {
      Get.put<SubscriptionController>(SubscriptionController());
    }
    final subscriptionController = Get.find<SubscriptionController>();
    subscriptionController.status.value = status;

    await Get.dialog<void>(
      const OfferModalView(),
      barrierDismissible: true,
      useSafeArea: false,
      barrierColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    const pages = [
      FoodLogView(),
      SharedFeedView(),
      StepsView(),
      ProfileView(),
    ];

    return Scaffold(
      extendBody: true,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 30),
        child: FloatingActionButton(
          onPressed: _openAiScreen,
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF3D5308),
          shape: const CircleBorder(),
          child: const Icon(
            Icons.auto_awesome_rounded,
            size: 28,
          ),
        ),
      ),
      body: AppGradientBackground(
        child: Stack(
          children: [
            Positioned(
              top: -120,
              left: -80,
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFDFDF8).withValues(alpha: 0.28),
                ),
              ),
            ),
            Positioned(
              bottom: 120,
              right: -90,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFD7DFC2).withValues(alpha: 0.2),
                ),
              ),
            ),
            Obx(
              () => IndexedStack(
                index: controller.pageIndex.value,
                children: pages,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Obx(
        () => AppBottomNav(
          currentIndex: controller.navIndexForPage(controller.pageIndex.value),
          onTap: controller.goToNavIndex,
          onAddTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const AddFoodSheet(),
          ),
        ),
      ),
    );
  }

  Future<void> _openAiScreen() async {
    if (!_session.hasGrantedAiConsent.value) {
      final agreed = await AIConsentDialog.show();
      if (!agreed) {
        return;
      }
      await _grantAiConsent();
    }

    if (!mounted) {
      return;
    }
    Get.toNamed(AppRoutes.ai);
  }

  Future<void> _grantAiConsent() async {
    final userId = _session.userId.value;
    if (userId.isEmpty) {
      return;
    }

    final grantedAt = DateTime.now();
    await _session.grantAiConsent();

    try {
      final updatedUser = await _userRepository.updateAiConsent(
        userId: userId,
        hasAiConsent: true,
        grantedAt: grantedAt,
      );
      await _socialProvider.upsertAppUser(updatedUser);
    } catch (_) {
      // Local consent should still unblock the user even if remote sync is delayed.
    }
  }
}
