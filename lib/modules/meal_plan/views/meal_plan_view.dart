import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/app_gradient_background.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/hero_page_title.dart';
import '../../../data/models/analysis_model.dart';
import '../../../data/models/meal_plan_model.dart';
import '../controllers/meal_plan_controller.dart';

class MealPlanView extends GetView<MealPlanController> {
  const MealPlanView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
            children: [
              Row(
                children: [
                  Material(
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
                  const Spacer(),
                  _CreatePlanButton(controller: controller),
                ],
              ),
              const SizedBox(height: 18),
              const HeroPageTitle(
                lineOne: 'Plan your',
                lineTwoPrefix: 'daily',
                highlightWord: 'Meals',
              ),
              const SizedBox(height: 18),
              _ViewDaySelector(controller: controller),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openMealPlanHistorySheet(context, controller),
                  icon: const Icon(Icons.query_stats_rounded),
                  label: const Text('View meal plan history'),
                ),
              ),
              const SizedBox(height: 14),
              Obx(
                () => controller.isLoading.value
                    ? const AppLoader()
                    : controller.plans.isEmpty
                        ? const _EmptyPlanCard()
                        : Column(
                            children: controller.plans
                                .map(
                                  (plan) => _SavedMealPlanCard(
                                    plan: plan,
                                    controller: controller,
                                  ),
                                )
                                .toList(),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreatePlanButton extends StatelessWidget {
  const _CreatePlanButton({required this.controller});

  final MealPlanController controller;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF3D5308),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () {
          controller.clearDraft();
          _showCreateMealPlanSheet(context, controller);
        },
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, color: Colors.white, size: 18),
              SizedBox(width: 6),
              Text(
                'Create',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewDaySelector extends StatelessWidget {
  const _ViewDaySelector({required this.controller});

  final MealPlanController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Obx(() {
      final selected = controller.selectedViewDate.value;
      final today = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );
      final isYesterday =
          selected == today.subtract(const Duration(days: 1));
      final isTomorrow = selected == today.add(const Duration(days: 1));
      final isWeekMode = controller.viewMode.value == 'week';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _DayChip(
                  label: 'Yesterday',
                  selected: !isWeekMode && isYesterday,
                  onTap: controller.viewYesterday,
                ),
                _DayChip(
                  label: 'Today',
                  selected: !isWeekMode && controller.isViewingToday,
                  onTap: controller.viewToday,
                ),
                _DayChip(
                  label: 'Tomorrow',
                  selected: !isWeekMode && isTomorrow,
                  onTap: controller.viewTomorrow,
                ),
                _DayChip(
                  label: 'This week',
                  selected: isWeekMode,
                  onTap: controller.viewThisWeek,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isWeekMode
                ? 'This week · ${AppDateUtils.dayDateLabel(controller.currentWeekDays.first)} - ${AppDateUtils.dayDateLabel(controller.currentWeekDays.last)}'
                : AppDateUtils.dayDateLabel(selected),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      );
    });
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: colors.primary,
        labelStyle: TextStyle(
          color: selected ? colors.onPrimary : colors.onSurface,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _EmptyPlanCard extends StatelessWidget {
  const _EmptyPlanCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.calendar_month_outlined, color: colors.primary, size: 36),
          const SizedBox(height: 10),
          Text(
            'No meal plans yet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Create a custom plan or ask AI to review your plan against a purpose.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _SavedMealPlanCard extends StatelessWidget {
  const _SavedMealPlanCard({
    required this.plan,
    required this.controller,
  });

  final MealPlanModel plan;
  final MealPlanController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_month_outlined, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  plan.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Edit meal plan',
                onPressed: () {
                  controller.startEditingPlan(plan);
                  _showCreateMealPlanSheet(context, controller);
                },
                icon: Icon(Icons.edit_outlined, color: colors.primary),
              ),
              Obx(() {
                final isDeleting = controller.deletingPlanId.value == plan.id;
                return IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete meal plan',
                  onPressed: isDeleting
                      ? null
                      : () => controller.confirmDeletePlan(plan),
                  icon: isDeleting
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.error,
                          ),
                        )
                      : Icon(Icons.delete_outline_rounded, color: colors.error),
                );
              }),
              Text(
                plan.source == 'ai_assisted' ? 'AI' : 'Custom',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Purpose: ${plan.purpose}'),
          const SizedBox(height: 10),
          Obx(() {
            if (controller.viewMode.value == 'week') {
              return _WeekMealPlanView(plan: plan, controller: controller);
            }
            final viewDate = controller.selectedViewDate.value;
            final itemsForDay =
                plan.items.where((item) => item.appliesOn(viewDate)).toList();
            if (itemsForDay.isEmpty) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'No meals scheduled for this day.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
              );
            }
            return Column(
              children: itemsForDay.map((item) {
                final status = controller.statusForDate(
                  planId: plan.id,
                  itemId: item.id,
                  date: viewDate,
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _MealPlanItemStatusTile(
                    plan: plan,
                    item: item,
                    status: status,
                    isFutureDay: controller.isViewingFuture,
                    onFollowed: () => controller.markFollowedWithFoodLogPrompt(
                      plan: plan,
                      item: item,
                      date: viewDate,
                    ),
                    onSkipped: () => controller.markItemStatus(
                      plan: plan,
                      item: item,
                      status: 'skipped',
                      date: viewDate,
                    ),
                  ),
                );
              }).toList(),
            );
          }),
          if (plan.aiReview.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.84),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(plan.aiReview),
            ),
          ],
          if (plan.source != 'ai_assisted') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Obx(() {
                    final isChecking =
                        controller.checkingPlanId.value == plan.id;
                    return FilledButton.icon(
                      onPressed: isChecking
                          ? null
                          : () =>
                              _openMealPlanCheckSheet(context, controller, plan),
                      icon: isChecking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.auto_awesome_rounded),
                      label: Text(
                        isChecking ? 'Checking...' : "Check today's meals",
                      ),
                    );
                  }),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () =>
                      _openMealPlanChecksHistorySheet(context, controller, plan),
                  icon: const Icon(Icons.history_rounded),
                  label: const Text('Review'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekMealPlanView extends StatelessWidget {
  const _WeekMealPlanView({required this.plan, required this.controller});

  final MealPlanModel plan;
  final MealPlanController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: controller.currentWeekDays.map((day) {
        final itemsForDay =
            plan.items.where((item) => item.appliesOn(day)).toList()
              ..sort((a, b) {
                final aMinutes = (a.hour * 60) + a.minute;
                final bMinutes = (b.hour * 60) + b.minute;
                return aMinutes.compareTo(bMinutes);
              });
        final isToday = day == today;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    AppDateUtils.dayDateLabel(day),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: isToday ? colors.primary : null,
                        ),
                  ),
                  if (isToday) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Today',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              if (itemsForDay.isEmpty)
                Text(
                  'No meals scheduled.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                )
              else
                ...itemsForDay.map((item) {
                  final status = controller.statusForDate(
                    planId: plan.id,
                    itemId: item.id,
                    date: day,
                  );
                  final isFutureDay = day.isAfter(today);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest
                            .withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.time.format(context)} · ${item.mealType} — ${item.description}',
                              style: Theme.of(context).textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _StatusPill(status: status, isFutureDay: isFutureDay),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      }).toList(),
    );
  }
}

Future<void> _openMealPlanCheckSheet(
  BuildContext context,
  MealPlanController controller,
  MealPlanModel plan,
) {
  final colors = Theme.of(context).colorScheme;
  final future = controller.checkTodayHealth(plan);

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
          heightFactor: 0.7,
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
                      child: Text(
                        '$error',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    );
                  } else {
                    final analysis = snapshot.data!;
                    body = SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (analysis.contextSummary.isNotEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                analysis.contextSummary,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ),
                          const SizedBox(height: 14),
                          Text(
                            analysis.result,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  height: 1.45,
                                ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              'Saved to your AI Insights history.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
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
                              "Today's meal check",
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
                      const SizedBox(height: 18),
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

Future<void> _openMealPlanChecksHistorySheet(
  BuildContext context,
  MealPlanController controller,
  MealPlanModel plan,
) {
  final colors = Theme.of(context).colorScheme;
  final future = controller.getPlanChecks(plan);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: 0.8,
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
              child: Column(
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
                          'AI checks for ${plan.title}',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Get.back<void>(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: FutureBuilder<List<AnalysisModel>>(
                      future: future,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(child: AppLoader());
                        }
                        final error = snapshot.error;
                        if (error != null) {
                          return SingleChildScrollView(
                            child: Text(
                              '$error',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          );
                        }
                        final checks = snapshot.data ?? const <AnalysisModel>[];
                        if (checks.isEmpty) {
                          return Center(
                            child: Text(
                              "No AI checks yet. Tap \"Check today's meals\" to ask AI.",
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          );
                        }
                        return ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          itemCount: checks.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) =>
                              _MealPlanCheckHistoryTile(analysis: checks[index]),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _MealPlanCheckHistoryTile extends StatelessWidget {
  const _MealPlanCheckHistoryTile({required this.analysis});

  final AnalysisModel analysis;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 16, color: colors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${AppDateUtils.shortDate(analysis.createdAt)} · ${AppDateUtils.shortTime(analysis.createdAt)}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
          if (analysis.contextSummary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              analysis.contextSummary,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            analysis.result,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.35,
                ),
          ),
        ],
      ),
    );
  }
}

enum _MealHistoryRangePreset { today, yesterday, week, month, custom }

Future<void> _openMealPlanHistorySheet(
  BuildContext context,
  MealPlanController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MealPlanHistorySheet(controller: controller),
  );
}

class _MealPlanHistorySheet extends StatefulWidget {
  const _MealPlanHistorySheet({required this.controller});

  final MealPlanController controller;

  @override
  State<_MealPlanHistorySheet> createState() => _MealPlanHistorySheetState();
}

class _MealPlanHistorySheetState extends State<_MealPlanHistorySheet> {
  _MealHistoryRangePreset _preset = _MealHistoryRangePreset.week;
  DateTimeRange? _customRange;
  late Future<void> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  ({DateTime start, DateTime end}) _activeRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_preset) {
      case _MealHistoryRangePreset.today:
        return (start: today, end: today);
      case _MealHistoryRangePreset.yesterday:
        final yesterday = today.subtract(const Duration(days: 1));
        return (start: yesterday, end: yesterday);
      case _MealHistoryRangePreset.week:
        return (start: today.subtract(const Duration(days: 6)), end: today);
      case _MealHistoryRangePreset.month:
        return (start: today.subtract(const Duration(days: 29)), end: today);
      case _MealHistoryRangePreset.custom:
        final custom = _customRange;
        if (custom == null) {
          return (start: today, end: today);
        }
        return (
          start: DateTime(
            custom.start.year,
            custom.start.month,
            custom.start.day,
          ),
          end: DateTime(custom.end.year, custom.end.month, custom.end.day),
        );
    }
  }

  Future<void> _load() {
    final range = _activeRange();
    return widget.controller.loadItemLogs(
      start: range.start,
      end: range.end,
      showMessage: false,
    );
  }

  Future<void> _selectPreset(_MealHistoryRangePreset preset) async {
    if (preset == _MealHistoryRangePreset.custom) {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        initialDateRange: _customRange,
      );
      if (picked == null) {
        return;
      }
      setState(() {
        _customRange = picked;
        _preset = preset;
        _loadFuture = _load();
      });
      return;
    }
    setState(() {
      _preset = preset;
      _loadFuture = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final range = _activeRange();

    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: 0.86,
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.query_stats_rounded, color: colors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Meal plan history',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Get.back<void>(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _mealHistoryRangeLabel(range.start, range.end),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _DayChip(
                        label: 'Today',
                        selected: _preset == _MealHistoryRangePreset.today,
                        onTap: () =>
                            _selectPreset(_MealHistoryRangePreset.today),
                      ),
                      _DayChip(
                        label: 'Yesterday',
                        selected: _preset == _MealHistoryRangePreset.yesterday,
                        onTap: () =>
                            _selectPreset(_MealHistoryRangePreset.yesterday),
                      ),
                      _DayChip(
                        label: '7 days',
                        selected: _preset == _MealHistoryRangePreset.week,
                        onTap: () =>
                            _selectPreset(_MealHistoryRangePreset.week),
                      ),
                      _DayChip(
                        label: '30 days',
                        selected: _preset == _MealHistoryRangePreset.month,
                        onTap: () =>
                            _selectPreset(_MealHistoryRangePreset.month),
                      ),
                      _DayChip(
                        label: 'Custom',
                        selected: _preset == _MealHistoryRangePreset.custom,
                        onTap: () =>
                            _selectPreset(_MealHistoryRangePreset.custom),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: FutureBuilder<void>(
                    future: _loadFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(child: AppLoader());
                      }
                      return Obx(() {
                        final stats = _MealAdherenceStats.from(
                          plans: widget.controller.plans.toList(),
                          logs: widget.controller.itemLogs.toList(),
                          start: range.start,
                          end: range.end,
                        );
                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (stats.totalScheduled == 0)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainerHighest
                                        .withValues(alpha: 0.86),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Text(
                                    'No meals were scheduled in this date range.',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                )
                              else ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: colors.primary,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.restaurant_menu_rounded,
                                        color: colors.onPrimary,
                                        size: 30,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Meals followed',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelLarge
                                                  ?.copyWith(
                                                    color: colors.onPrimary
                                                        .withValues(
                                                      alpha: 0.86,
                                                    ),
                                                    fontWeight:
                                                        FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${stats.adherencePercent}%',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .headlineSmall
                                                  ?.copyWith(
                                                    color: colors.onPrimary,
                                                    fontWeight:
                                                        FontWeight.w900,
                                                  ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${stats.followed} followed · ${stats.skipped} skipped · ${stats.missed} missed of ${stats.totalScheduled}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: colors.onPrimary
                                                        .withValues(
                                                      alpha: 0.82,
                                                    ),
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'By plan',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 10),
                                ...stats.perPlan.map(
                                  (detail) => _MealPlanHistoryDetailTile(
                                    detail: detail,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      });
                    },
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

class _MealPlanHistoryDetailTile extends StatelessWidget {
  const _MealPlanHistoryDetailTile({required this.detail});

  final _MealPlanHistoryDetail detail;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                color: colors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  detail.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Text(
                '${detail.followed}/${detail.scheduled} · ${detail.percent}%',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${detail.followed} followed · ${detail.skipped} skipped · ${detail.missed} missed',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _MealAdherenceStats {
  const _MealAdherenceStats({
    required this.totalScheduled,
    required this.followed,
    required this.skipped,
    required this.missed,
    required this.perPlan,
  });

  final int totalScheduled;
  final int followed;
  final int skipped;
  final int missed;
  final List<_MealPlanHistoryDetail> perPlan;

  int get adherencePercent =>
      totalScheduled == 0 ? 0 : ((followed / totalScheduled) * 100).round();

  factory _MealAdherenceStats.from({
    required List<MealPlanModel> plans,
    required List<MealPlanItemLogModel> logs,
    required DateTime start,
    required DateTime end,
  }) {
    final logsByKey = {
      for (final log in logs)
        _mealHistoryLogKey(log.planId, log.itemId, log.logDate): log,
    };
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    var totalScheduled = 0;
    var followed = 0;
    var skipped = 0;
    var missed = 0;
    final details = <_MealPlanHistoryDetail>[];

    for (final plan in plans) {
      final planStart = DateTime(
        plan.createdAt.year,
        plan.createdAt.month,
        plan.createdAt.day,
      );
      final rangeStart = planStart.isAfter(start) ? planStart : start;
      if (rangeStart.isAfter(end)) {
        continue;
      }

      var planScheduled = 0;
      var planFollowed = 0;
      var planSkipped = 0;
      var planMissed = 0;

      var cursor = DateTime(rangeStart.year, rangeStart.month, rangeStart.day);
      final rangeEnd = DateTime(end.year, end.month, end.day);
      while (!cursor.isAfter(rangeEnd)) {
        for (final item in plan.items) {
          if (!item.appliesOn(cursor)) {
            continue;
          }
          planScheduled++;
          final status =
              logsByKey[_mealHistoryLogKey(plan.id, item.id, cursor)]
                      ?.status ??
                  'pending';
          if (status == 'followed') {
            planFollowed++;
          } else if (status == 'skipped') {
            planSkipped++;
          } else if (cursor.isBefore(today)) {
            planMissed++;
          }
        }
        cursor = cursor.add(const Duration(days: 1));
      }

      if (planScheduled == 0) {
        continue;
      }

      totalScheduled += planScheduled;
      followed += planFollowed;
      skipped += planSkipped;
      missed += planMissed;
      details.add(
        _MealPlanHistoryDetail(
          title: plan.title,
          scheduled: planScheduled,
          followed: planFollowed,
          skipped: planSkipped,
          missed: planMissed,
        ),
      );
    }

    details.sort((a, b) => b.followed.compareTo(a.followed));
    return _MealAdherenceStats(
      totalScheduled: totalScheduled,
      followed: followed,
      skipped: skipped,
      missed: missed,
      perPlan: details,
    );
  }
}

class _MealPlanHistoryDetail {
  const _MealPlanHistoryDetail({
    required this.title,
    required this.scheduled,
    required this.followed,
    required this.skipped,
    required this.missed,
  });

  final String title;
  final int scheduled;
  final int followed;
  final int skipped;
  final int missed;

  int get percent => scheduled == 0 ? 0 : ((followed / scheduled) * 100).round();
}

String _mealHistoryLogKey(String planId, String itemId, DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return '$planId|$itemId|${day.toIso8601String()}';
}

String _mealHistoryRangeLabel(DateTime start, DateTime end) {
  if (start.year == end.year &&
      start.month == end.month &&
      start.day == end.day) {
    return _mealDateOnlyLabel(start);
  }
  return '${_mealDateOnlyLabel(start)} to ${_mealDateOnlyLabel(end)}';
}

String _mealDateOnlyLabel(DateTime value) {
  const months = [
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
  return '${value.day} ${months[value.month - 1]} ${value.year}';
}

class _MealPlanItemStatusTile extends StatelessWidget {
  const _MealPlanItemStatusTile({
    required this.plan,
    required this.item,
    required this.status,
    required this.onFollowed,
    required this.onSkipped,
    this.isFutureDay = false,
  });

  final MealPlanModel plan;
  final MealPlanItemModel item;
  final String status;
  final VoidCallback onFollowed;
  final VoidCallback onSkipped;
  final bool isFutureDay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isFollowed = status == 'followed';
    final isSkipped = status == 'skipped';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.time.format(context)} · ${item.mealType}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              _StatusPill(status: status, isFutureDay: isFutureDay),
            ],
          ),
          const SizedBox(height: 4),
          Text(item.description),
          if (item.days.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              item.daysLabel,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: (isFollowed || isFutureDay) ? null : onFollowed,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Followed'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: (isSkipped || isFutureDay) ? null : onSkipped,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Skipped'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, this.isFutureDay = false});

  final String status;
  final bool isFutureDay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final config = switch (status) {
      'followed' => (
          label: 'Followed',
          icon: Icons.check_circle_rounded,
          color: Colors.green,
        ),
      'skipped' => (
          label: 'Skipped',
          icon: Icons.cancel_rounded,
          color: colors.error,
        ),
      _ when isFutureDay => (
          label: 'Upcoming',
          icon: Icons.schedule_rounded,
          color: colors.primary,
        ),
      _ => (
          label: 'Pending',
          icon: Icons.schedule_rounded,
          color: colors.primary,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: config.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(config.icon, size: 14, color: config.color),
          const SizedBox(width: 4),
          Text(
            config.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: config.color,
                  fontWeight: FontWeight.w900,
                ),
          ),
        ],
      ),
    );
  }
}

void _showCreateMealPlanSheet(
  BuildContext context,
  MealPlanController controller,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CreateMealPlanSheet(controller: controller),
  );
}

class _CreateMealPlanSheet extends StatelessWidget {
  const _CreateMealPlanSheet({required this.controller});

  final MealPlanController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: FractionallySizedBox(
        heightFactor: 0.92,
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: colors.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Obx(
                  () => Text(
                    controller.editingPlanId.value == null
                        ? 'Create meal plan'
                        : 'Edit meal plan',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: 16),
                Obx(
                  () => Row(
                    children: [
                      Expanded(
                        child: _ModeCard(
                          label: 'Custom',
                          icon: Icons.edit_note_rounded,
                          selected: !controller.useAiHelp.value,
                          onTap: () => controller.useAiHelp.value = false,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ModeCard(
                          label: 'AI help',
                          icon: Icons.auto_awesome_rounded,
                          selected: controller.useAiHelp.value,
                          onTap: () => controller.useAiHelp.value = true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller.titleController,
                  decoration: const InputDecoration(
                    labelText: 'Plan title',
                    hintText: 'My weekly meal plan',
                  ),
                ),
                const SizedBox(height: 12),
                Obx(
                  () => DropdownButtonFormField<String>(
                    initialValue: controller.selectedPurpose.value,
                    decoration: const InputDecoration(labelText: 'Purpose'),
                    items: controller.purposes
                        .map(
                          (item) =>
                              DropdownMenuItem(value: item, child: Text(item)),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        controller.selectedPurpose.value = value;
                      }
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller.notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Preferences, allergies, routine, doctor advice',
                  ),
                ),
                const SizedBox(height: 18),
                _AddMealBlock(controller: controller),
                const SizedBox(height: 14),
                Obx(() {
                  if (controller.draftItems.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Meals in this plan',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      ...controller.draftItems.asMap().entries.map(
                        (entry) => _DraftMealTile(
                          index: entry.key,
                          item: entry.value,
                          onEdit: () =>
                              controller.startEditingDraftMeal(entry.value),
                          onRemove: () =>
                              controller.removeDraftMeal(entry.value),
                        ),
                      ),
                    ],
                  );
                }),
                Obx(
                  () => controller.useAiHelp.value
                      ? _AiReviewBlock(controller: controller)
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 16),
                Obx(
                  () => SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: controller.isSaving.value
                          ? null
                          : controller.saveMealPlan,
                      child: Text(
                        controller.isSaving.value
                            ? 'Saving...'
                            : controller.editingPlanId.value == null
                                ? 'Save'
                                : 'Save changes',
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

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected ? colors.primary : colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: selected ? colors.onPrimary : colors.primary),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected ? colors.onPrimary : colors.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddMealBlock extends StatelessWidget {
  const _AddMealBlock({required this.controller});

  final MealPlanController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Obx(
                  () => DropdownButtonFormField<String>(
                    initialValue: controller.selectedMealType.value,
                    decoration: const InputDecoration(labelText: 'Meal type'),
                    items: controller.mealTypes
                        .map(
                          (item) =>
                              DropdownMenuItem(value: item, child: Text(item)),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        controller.selectedMealType.value = value;
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Obx(
                () => TextButton.icon(
                  onPressed: () => controller.pickMealTime(context),
                  icon: const Icon(Icons.schedule_outlined),
                  label:
                      Text(controller.selectedMealTime.value.format(context)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller.mealDescriptionController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Meal detail',
              hintText: 'Oats with banana and milk, grilled chicken salad...',
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Which days?',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          const SizedBox(height: 8),
          Obx(
            () => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: controller.dayScopes
                  .map(
                    (scope) => _DayChip(
                      label: scope,
                      selected: controller.selectedMealDayScope.value == scope,
                      onTap: () =>
                          controller.selectedMealDayScope.value = scope,
                    ),
                  )
                  .toList(),
            ),
          ),
          Obx(() {
            if (controller.selectedMealDayScope.value != 'Custom') {
              return const SizedBox.shrink();
            }
            const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(7, (index) {
                  final weekday = index + 1;
                  final selected =
                      controller.selectedCustomDays.contains(weekday);
                  return _DayChip(
                    label: names[index],
                    selected: selected,
                    onTap: () => controller.toggleCustomDay(weekday),
                  );
                }),
              ),
            );
          }),
          const SizedBox(height: 8),
          Obx(
            () => SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Reminder'),
              value: controller.mealReminderEnabled.value,
              onChanged: (value) => controller.mealReminderEnabled.value = value,
            ),
          ),
          const SizedBox(height: 10),
          Obx(() {
            final isEditing = controller.editingDraftItemId.value != null;
            return Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: controller.addDraftMeal,
                    icon: Icon(
                      isEditing ? Icons.check_rounded : Icons.add_rounded,
                    ),
                    label: Text(isEditing ? 'Update meal' : 'Add meal'),
                  ),
                ),
                if (isEditing) ...[
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: controller.cancelEditingDraftMeal,
                    child: const Text('Cancel'),
                  ),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _DraftMealTile extends StatelessWidget {
  const _DraftMealTile({
    required this.index,
    required this.item,
    required this.onEdit,
    required this.onRemove,
  });

  final int index;
  final MealPlanItemModel item;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: colors.onPrimary,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.time.format(context)} · ${item.mealType}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 3),
                Text(item.description),
                const SizedBox(height: 3),
                Text(
                  item.daysLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onEdit,
            icon: Icon(Icons.edit_outlined, color: colors.primary, size: 20),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

class _AiReviewBlock extends StatelessWidget {
  const _AiReviewBlock({required this.controller});

  final MealPlanController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed:
                  controller.isReviewing.value ? null : controller.reviewWithAi,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: Text(
                controller.isReviewing.value
                    ? 'Reviewing...'
                    : 'Review with AI',
              ),
            ),
          ),
          if (controller.aiReview.value.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(controller.aiReview.value),
            ),
          ],
        ],
      ),
    );
  }
}
