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
        titlePrefix: 'See your',
        highlight: 'progress',
        titleSuffix: ' clearly',
        body:
            'Follow food, steps, and small wins in one place so your habits feel visible and motivating.',
      ),
      _WelcomeSlideData(
        titlePrefix: 'Support every',
        highlight: 'profile',
        titleSuffix: ' you care about',
        body:
            'Stay connected with family members, compare routines, and share the right report with a nutritionist.',
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            child: Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: controller.pageController,
                    itemCount: pages.length,
                    onPageChanged: controller.onPageChanged,
                    itemBuilder: (context, index) {
                      return const _WelcomeLogoSlide();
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

class _WelcomeSlideData {
  const _WelcomeSlideData({
    required this.titlePrefix,
    required this.highlight,
    required this.titleSuffix,
    required this.body,
  });

  final String titlePrefix;
  final String highlight;
  final String titleSuffix;
  final String body;
}
