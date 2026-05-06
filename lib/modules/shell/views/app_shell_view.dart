import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/app_gradient_background.dart';
import '../../../routes/app_routes.dart';
import '../../food_log/views/add_food_view.dart';
import '../../food_log/views/food_log_view.dart';

import '../../profile/views/profile_view.dart';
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

  @override
  void initState() {
    super.initState();
    controller = Get.find<AppShellController>();
    controller.syncToRoute(widget.initialRoute);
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
          onPressed: () => Get.toNamed(AppRoutes.ai),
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
}
