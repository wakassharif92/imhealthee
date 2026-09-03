import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_gradient_background.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/hero_page_title.dart';
import '../../../data/models/analysis_model.dart';
import '../controllers/ai_controller.dart';
import 'ai_summary_view.dart';

class AIAnalysisView extends GetView<AIController> {
  const AIAnalysisView({Key? key}) : super(key: key);

  Future<void> _handlePromptAction(
    BuildContext context,
    String title,
    Future<AnalysisModel> Function() action,
    Future<String?> Function() unavailableReason,
  ) async {
    final noDataMessage = await unavailableReason();
    if (noDataMessage != null && noDataMessage.trim().isNotEmpty) {
      if (!context.mounted) {
        return;
      }
      await _showDataUnavailableDialog(
        context: context,
        title: 'Data not available',
        message: noDataMessage,
      );
      return;
    }

    final canUseAi = await controller.canUseAi(title);
    if (!canUseAi) {
      return;
    }
    if (!context.mounted) {
      return;
    }
    await _showPendingAnalysisSheet(
      context: context,
      title: title,
      future: action(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: Obx(
            () => NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.pixels >=
                    notification.metrics.maxScrollExtent - 200) {
                  controller.loadMoreHistory();
                }
                return false;
              },
              child: RefreshIndicator(
                onRefresh: controller.loadHistory,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Material(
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
                      ),
                    ),
                    const SizedBox(height: 16),
                    const HeroPageTitle(
                      lineOne: 'Let AI',
                      lineTwoPrefix: 'analyze your',
                      highlightWord: 'habits',
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ask AI',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Save comparisons of your habits over time and keep every answer in one place.',
                            style:
                                Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      height: 1.35,
                                    ),
                          ),
                          const SizedBox(height: 18),
                          _PromptButton(
                            label: "Today's insights",
                            isLoading: controller.actionInProgress.value ==
                                'today_insight',
                            onTap: () => _handlePromptAction(
                              context,
                              "Today's insight",
                              controller.runTodayInsight,
                              () => controller.unavailableReasonForDailyInsight(
                                date: DateTime.now(),
                                label: 'today',
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _PromptButton(
                            label: "Yesterday's insights",
                            isLoading: controller.actionInProgress.value ==
                                'yesterday_insight',
                            onTap: () => _handlePromptAction(
                              context,
                              "Yesterday's insight",
                              controller.runYesterdayInsight,
                              () => controller.unavailableReasonForDailyInsight(
                                date: DateTime.now().subtract(
                                  const Duration(days: 1),
                                ),
                                label: 'yesterday',
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _PromptButton(
                            label: 'Compare this week to previous week',
                            isLoading: controller.actionInProgress.value ==
                                AppConstants.analysisWeekly,
                            onTap: () => _handlePromptAction(
                              context,
                              'This week vs previous week',
                              () => controller.runComparison(
                                AppConstants.analysisWeekly,
                              ),
                              () => controller.unavailableReasonForComparison(
                                AppConstants.analysisWeekly,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _PromptButton(
                            label: 'Compare this month to previous month',
                            isLoading: controller.actionInProgress.value ==
                                AppConstants.analysisMonthly,
                            onTap: () => _handlePromptAction(
                              context,
                              'This month vs previous month',
                              () => controller.runComparison(
                                AppConstants.analysisMonthly,
                              ),
                              () => controller.unavailableReasonForComparison(
                                AppConstants.analysisMonthly,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _PromptButton(
                            label: 'Compare this year to previous year',
                            isLoading: controller.actionInProgress.value ==
                                AppConstants.analysisYearly,
                            onTap: () => _handlePromptAction(
                              context,
                              'This year vs previous year',
                              () => controller.runComparison(
                                AppConstants.analysisYearly,
                              ),
                              () => controller.unavailableReasonForComparison(
                                AppConstants.analysisYearly,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'AI history',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 12),
                    if (controller.isLoading.value)
                      const Padding(
                        padding: EdgeInsets.only(top: 36),
                        child: AppLoader(),
                      )
                    else if (controller.analyses.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: EmptyState(
                          title: 'No saved AI insights yet',
                          message:
                              'Tap AI Insights, Today\'s Inights, or one of the compare prompts to start building your history.',
                          icon: Icons.auto_awesome_outlined,
                        ),
                      )
                    else
                      ...controller.analyses.map(
                        (analysis) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: AISummaryView(analysis: analysis),
                        ),
                      ),
                    if (controller.isLoadingMore.value)
                      const Padding(
                        padding: EdgeInsets.only(top: 8, bottom: 8),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: AppLoader(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showDataUnavailableDialog({
  required BuildContext context,
  required String title,
  required String message,
}) {
  final colors = Theme.of(context).colorScheme;

  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: colors.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(alpha: 0.16),
              blurRadius: 30,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3D5308).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFF3D5308),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    height: 1.35,
                    color: colors.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Got it'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PromptButton extends StatelessWidget {
  const _PromptButton({
    required this.label,
    required this.onTap,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: const Color(0xFF3D5308),
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: isLoading ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: SizedBox(
              height: 24,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: isLoading
                    ? const Center(
                        key: ValueKey('loader'),
                        child: ButtonLoadingIndicator(
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        key: const ValueKey('content'),
                        children: [
                          const Icon(
                            Icons.auto_awesome_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              label,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showPendingAnalysisSheet({
  required BuildContext context,
  required String title,
  required Future<AnalysisModel> future,
}) {
  final colors = Theme.of(context).colorScheme;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: 0.82,
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: FutureBuilder<AnalysisModel>(
                future: future,
                builder: (context, snapshot) {
                  final isLoading =
                      snapshot.connectionState == ConnectionState.waiting;

                  Widget body;
                  final error = snapshot.error;
                  if (isLoading) {
                    body = const Center(child: AppLoader());
                  } else if (error != null) {
                    body = SingleChildScrollView(
                      child: EmptyState(
                        title: 'AI could not finish',
                        message: '$error',
                        icon: Icons.error_outline_rounded,
                      ),
                    );
                  } else {
                    body = SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: AISummaryView(analysis: snapshot.data!),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: colors.outlineVariant,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          IconButton(
                            onPressed:
                                isLoading ? null : () => Get.back<void>(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(child: body),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    },
  );
}
