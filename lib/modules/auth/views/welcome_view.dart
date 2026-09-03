import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_gradient_background.dart';
import '../controllers/welcome_controller.dart';

class WelcomeView extends GetView<WelcomeController> {
  const WelcomeView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const pages = <_WelcomeSlideData>[
      _WelcomeSlideData(
        titlePrefix: 'Ready to build',
        highlight: 'healthier',
        titleSuffix: ' habits?',
        body:
            'Track meals, notice patterns, and start shaping a routine that feels easier to maintain.',
      ),
      _WelcomeSlideData(
        icon: Icons.restaurant_menu_rounded,
        titlePrefix: "Let's make your",
        highlight: 'food habits',
        titleSuffix: ' healthier',
        body:
            'Log meals in seconds — snap a photo or type what you ate and AI estimates calories and macros for you.',
      ),
      _WelcomeSlideData(
        icon: Icons.calendar_month_outlined,
        titlePrefix: 'Plan your',
        highlight: 'daily',
        titleSuffix: ' meals',
        body:
            'Build a weekly meal plan, follow it day by day, and see how closely you stuck to it over time.',
      ),
      _WelcomeSlideData(
        icon: Icons.event_repeat_rounded,
        titlePrefix: 'Shape your',
        highlight: 'daily',
        titleSuffix: ' routine',
        body:
            'Set your work hours, sleep and wake times, and the personal habits you care about, then check them off as you go.',
      ),
      _WelcomeSlideData(
        icon: Icons.health_and_safety_outlined,
        titlePrefix: 'Your personal',
        highlight: 'Health',
        titleSuffix: ' Hub',
        body:
            'Keep medicines, dose reminders, vitals, and doctor visits organized in one place.',
      ),
      _WelcomeSlideData(
        icon: Icons.directions_walk_rounded,
        titlePrefix: "Let's make you",
        highlight: 'more',
        titleSuffix: ' active',
        body:
            'Sync your steps from your phone and watch your activity trends build up week over week.',
      ),
      _WelcomeSlideData(
        icon: Icons.favorite_border_rounded,
        titlePrefix: 'Check your',
        highlight: 'inner',
        titleSuffix: ' weather',
        body:
            'Log how you feel and get warm, practical support from AI whenever you need it.',
      ),
      _WelcomeSlideData(
        icon: Icons.auto_awesome_rounded,
        titlePrefix: 'Let AI',
        highlight: 'analyze your',
        titleSuffix: ' habits',
        body:
            'Get daily insights, week-over-week comparisons, and personalized suggestions powered by AI.',
      ),
      _WelcomeSlideData(
        icon: Icons.diversity_3_outlined,
        titlePrefix: 'Support every',
        highlight: 'profile',
        titleSuffix: ' you care about',
        body:
            'Stay connected with family members, compare routines, and share the right report with a nutritionist.',
      ),
    ];
    controller.totalPages = pages.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            child: Column(
              children: [
                Obx(
                  () => Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Visibility(
                        visible: !controller.isLastPage,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: TextButton(
                          onPressed: controller.skip,
                          child: Text(
                            'Skip',
                            style: TextStyle(
                              color: colors.onSurface.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: controller.pageController,
                    itemCount: pages.length,
                    onPageChanged: controller.onPageChanged,
                    itemBuilder: (context, index) {
                      final icon = pages[index].icon;
                      return icon == null
                          ? const _WelcomeLogoSlide()
                          : _WelcomeFeatureSlide(icon: icon);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Obx(
                  () => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      pages.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: controller.currentPage.value == index ? 20 : 10,
                        height: 10,
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: controller.currentPage.value == index
                              ? colors.primary
                              : colors.primary.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Obx(() {
                  final page = pages[controller.currentPage.value];
                  return _WelcomeBottomCopy(page: page);
                }),
                const SizedBox(height: 22),
                Obx(
                  () => Container(
                    width: 220,
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.48),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primary.withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: InkWell(
                      onTap: controller.next,
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                controller.isLastPage ? 'Get started' : 'Next',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: colors.onSurface,
                                    ),
                              ),
                            ),
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeBottomCopy extends StatelessWidget {
  const _WelcomeBottomCopy({required this.page});

  final _WelcomeSlideData page;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: textTheme.displaySmall?.copyWith(
              color: colors.onSurface,
              height: 1.12,
              fontWeight: FontWeight.w700,
            ),
            children: [
              TextSpan(text: '${page.titlePrefix}\n'),
              TextSpan(
                text: page.highlight,
                style: TextStyle(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextSpan(text: page.titleSuffix),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          page.body,
          style: textTheme.bodyLarge?.copyWith(
            color: const Color(0xFF4F6E67),
            height: 1.45,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _WelcomeLogoSlide extends StatelessWidget {
  const _WelcomeLogoSlide();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.only(bottom: 24),
        child: _WelcomeVisual(),
      ),
    );
  }
}

class _WelcomeVisual extends StatelessWidget {
  const _WelcomeVisual();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Image.asset(
        'lib/assets/imhlogo.png',
        height: 220,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _WelcomeFeatureSlide extends StatelessWidget {
  const _WelcomeFeatureSlide({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.primary.withValues(alpha: 0.12),
            border: Border.all(
              color: colors.primary.withValues(alpha: 0.22),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Container(
              width: 128,
              height: 128,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primary,
                boxShadow: [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: 0.28),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Icon(
                icon,
                color: colors.onPrimary,
                size: 58,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeSlideData {
  const _WelcomeSlideData({
    this.icon,
    required this.titlePrefix,
    required this.highlight,
    required this.titleSuffix,
    required this.body,
  });

  final IconData? icon;
  final String titlePrefix;
  final String highlight;
  final String titleSuffix;
  final String body;
}
