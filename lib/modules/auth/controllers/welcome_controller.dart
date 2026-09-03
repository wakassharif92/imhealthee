import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/session_service.dart';
import '../../../routes/app_routes.dart';

class WelcomeController extends GetxController {
  final _session = Get.find<SessionService>();

  final pageController = PageController();
  final currentPage = 0.obs;
  int totalPages = 1;

  bool get isLastPage => currentPage.value >= totalPages - 1;

  void onPageChanged(int index) {
    currentPage.value = index;
  }

  Future<void> next() async {
    if (isLastPage) {
      await finish();
      return;
    }

    await pageController.nextPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> skip() async {
    await finish();
  }

  Future<void> finish() async {
    await _session.markWelcomeSeen();
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
