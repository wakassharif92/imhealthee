import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/macro_education.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/meal_timing_analyzer.dart';
import '../../../core/widgets/announcement_banner.dart';
import '../../../core/widgets/app_button.dart';
import '../../../data/models/analysis_model.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/hero_page_title.dart';
import '../../../data/models/account_profile_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/nutrition_targets_model.dart';
import '../../../data/models/nutrition_totals_model.dart';
import '../../ai/controllers/ai_controller.dart';
import '../controllers/food_controller.dart';
import 'add_food_view.dart';
import 'macro_breakdown_sheet.dart';

class FoodLogView extends GetView<FoodController> {
  const FoodLogView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Obx(() {
          final isCalculating = controller.calculatingNutritionTotal.value > 0;
          return Stack(
            children: [
              AbsorbPointer(
                absorbing: isCalculating,
                child: Column(
                  children: [
                    const AnnouncementBanner(),
                    Expanded(
                      child: Obx(() {
                        if (controller.isLoading.value)
                          return const AppLoader();
                        if (controller.foodList.isEmpty) {
                          return RefreshIndicator(
                            onRefresh: controller.fetchFoodLogs,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16),
                              children: const [
                                Padding(
                                  padding: EdgeInsets.only(top: 4),
                                  child: HeroPageTitle(
                                    lineOne: "Let's Make your",
                                    lineTwoPrefix: 'food habits',
                                    highlightWord: 'Healthier',
                                  ),
                                ),
                                SizedBox(height: 28),
                                EmptyState(
                                  title: 'No food yet',
                                  message:
                                      'Add your first meal to build a useful timeline.',
                                  icon: Icons.restaurant_menu,
                                ),
                              ],
                            ),
                          );
                        }

                        final daySections =
                            _buildDaySections(controller.foodList);
                        final visibleSections = daySections
                            .take(controller.visibleSectionCount.value)
                            .toList();

                        return RefreshIndicator(
                          onRefresh: controller.fetchFoodLogs,
                          child: NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              if (notification.metrics.pixels >=
                                  notification.metrics.maxScrollExtent - 200) {
                                controller.loadMoreSections(daySections.length);
                              }
                              return false;
                            },
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: visibleSections.length + 2,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 28),
                              itemBuilder: (context, index) {
                                if (index == 0) {
                                  return const Padding(
                                    padding: EdgeInsets.only(top: 4),
                                    child: HeroPageTitle(
                                      lineOne: "Let's Make your",
                                      lineTwoPrefix: 'food habits',
                                      highlightWord: 'Healthier',
                                    ),
                                  );
                                }

                                if (index == visibleSections.length + 1) {
                                  if (controller.isLoadingMore.value) {
                                    return const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 8),
                                      child: Center(
                                        child: SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: AppLoader(),
                                        ),
                                      ),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                }

                                final section = visibleSections[index - 1];
                                return _FoodDaySection(
                                  label: section.label,
                                  entries: section.entries,
                                );
                              },
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              if (isCalculating)
                const Positioned.fill(
                  child: _NutritionCalculationOverlay(),
                ),
            ],
          );
        }),
      ),
    );
  }

  List<_FoodDaySectionData> _buildDaySections(List<FoodEntryModel> foodList) {
    final groupedByDay = <DateTime, List<FoodEntryModel>>{};

    for (final entry in foodList) {
      final dayKey = DateTime(
        entry.createdAt.year,
        entry.createdAt.month,
        entry.createdAt.day,
      );
      groupedByDay.putIfAbsent(dayKey, () => <FoodEntryModel>[]).add(entry);
    }

    final sortedDays = groupedByDay.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return sortedDays.map((day) {
      final dayEntries = groupedByDay[day]!.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return _FoodDaySectionData(
        label: AppDateUtils.dayDateLabel(dayEntries.first.createdAt),
        entries: dayEntries,
      );
    }).toList();
  }
}

class _FoodDaySection extends StatefulWidget {
  const _FoodDaySection({
    required this.label,
    required this.entries,
  });

  final String label;
  final List<FoodEntryModel> entries;

  @override
  State<_FoodDaySection> createState() => _FoodDaySectionState();
}

class _FoodDaySectionState extends State<_FoodDaySection> {
  late final PageController _pageController;
  double _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.84)
      ..addListener(_handleScroll);
  }

  void _handleScroll() {
    if (!_pageController.hasClients) {
      return;
    }
    setState(() {
      _currentPage = _pageController.page ?? 0;
    });
  }

  @override
  void dispose() {
    _pageController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final activeIndex =
        _currentPage.round().clamp(0, widget.entries.length - 1);
    final activeEntry = widget.entries[activeIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF3D5308),
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x443D5308),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                  BoxShadow(
                    color: Color(0x26FFFFFF),
                    blurRadius: 2,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Obx(() {
                final aiController = Get.find<AIController>();
                final isLoading =
                    aiController.actionInProgress.value == 'daily_insight';
                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: isLoading
                      ? null
                      : () async {
                          final canUseAi = await aiController.canUseAi(
                            'Day insights',
                          );
                          if (!canUseAi) {
                            return;
                          }
                          if (!context.mounted) {
                            return;
                          }
                          await _showDailyInsightsSheet(
                            context: context,
                            date: activeEntry.createdAt,
                            entries: widget.entries,
                          );
                        },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: SizedBox(
                      width: 110,
                      height: 20,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        child: isLoading
                            ? const Center(
                                key: ValueKey('loader'),
                                child: ButtonLoadingIndicator(
                                  size: 16,
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                key: const ValueKey('content'),
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.auto_awesome_outlined,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Day Insights",
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
        Obx(() {
          final controller = Get.find<FoodController>();
          final targets = controller.nutritionTargets.value;
          if (targets == null) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(top: 14),
            child: _DailyNutritionStatsCard(
              entries: widget.entries,
              targets: targets,
              profile: controller.activeProfile.value,
            ),
          );
        }),
        const SizedBox(height: 14),
        SizedBox(
          height: 430,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.entries.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(
                    right: index == widget.entries.length - 1 ? 0 : 12),
                child: _FoodLogCard(entry: widget.entries[index]),
              );
            },
          ),
        ),
        if (widget.entries.length > 1) ...[
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.entries.length, (index) {
              final isActive = index == activeIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: isActive ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive
                      ? colors.primary
                      : colors.primary.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _DailyNutritionStatsCard extends StatelessWidget {
  const _DailyNutritionStatsCard({
    required this.entries,
    required this.targets,
    required this.profile,
  });

  final List<FoodEntryModel> entries;
  final NutritionTargetsModel targets;
  final AccountProfileModel? profile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final actuals = NutritionTotalsEstimator.fromEntries(entries);
    final needsMeals = actuals.mealCount < 3;
    final hasPendingNutrition = entries.any(_canCalculateNutrition);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.monitor_heart_outlined, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Required vs actual',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    _NutritionTargetChip(profile: profile),
                  ],
                ),
              ),
              Text(
                '${actuals.mealCount} meals · ${actuals.drinkCount} drinks',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          if (hasPendingNutrition) ...[
            const SizedBox(height: 12),
            _CalculateDayNutritionButton(entries: entries),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _NutritionMetricTile(
                label: 'Calories',
                actual: actuals.caloriesKcal,
                target: targets.caloriesKcal,
                unit: 'kcal',
                onTap: () => showMacroBreakdownSheet(
                  context: context,
                  macro: MacroType.calories,
                  targetValue: targets.caloriesKcal,
                  entriesLoader: () async => entries,
                ),
              ),
              _NutritionMetricTile(
                label: 'Protein',
                actual: actuals.proteinGrams,
                target: targets.proteinGrams,
                unit: 'g',
                onTap: () => showMacroBreakdownSheet(
                  context: context,
                  macro: MacroType.protein,
                  targetValue: targets.proteinGrams,
                  entriesLoader: () async => entries,
                ),
              ),
              _NutritionMetricTile(
                label: 'Carbs',
                actual: actuals.carbsGrams,
                target: targets.carbsGrams,
                unit: 'g',
                onTap: () => showMacroBreakdownSheet(
                  context: context,
                  macro: MacroType.carbs,
                  targetValue: targets.carbsGrams,
                  entriesLoader: () async => entries,
                ),
              ),
              _NutritionMetricTile(
                label: 'Fat',
                actual: actuals.fatGrams,
                target: targets.fatGrams,
                unit: 'g',
                onTap: () => showMacroBreakdownSheet(
                  context: context,
                  macro: MacroType.fat,
                  targetValue: targets.fatGrams,
                  entriesLoader: () async => entries,
                ),
              ),
              _NutritionMetricTile(
                label: 'Water',
                actual: actuals.waterMl,
                target: targets.waterMl,
                unit: 'ml',
              ),
            ],
          ),
          Obx(() {
            final controller = Get.find<FoodController>();
            final weatherSummary = controller.hydrationWeatherSummary.value;
            final weatherAttribution =
                controller.hydrationWeatherAttribution.value;
            if (weatherSummary.trim().isEmpty) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                [
                  weatherSummary,
                  if (weatherAttribution.trim().isNotEmpty) weatherAttribution,
                ].join(' '),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.3,
                    ),
              ),
            );
          }),
          if (needsMeals) ...[
            const SizedBox(height: 12),
            Text(
              'Log at least 3 meals for a complete daily meal review. Drinks are tracked separately.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.3,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NutritionTargetChip extends StatelessWidget {
  const _NutritionTargetChip({required this.profile});

  final AccountProfileModel? profile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final goal = profile?.nutritionGoal ?? NutritionGoal.healthyDiet;
    final activity = profile?.activityLevel ?? ActivityLevel.moderate;

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: profile == null
          ? null
          : () => _showNutritionTargetSheet(
                context: context,
                profile: profile!,
              ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colors.inverseSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: colors.outline, width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                '${goal.label} · ${activity.label}',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.onInverseSurface,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: colors.onInverseSurface,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showNutritionTargetSheet({
  required BuildContext context,
  required AccountProfileModel profile,
}) {
  final colors = Theme.of(context).colorScheme;
  final textTheme = Theme.of(context).textTheme;
  var step = 0;
  var selectedGoal = profile.nutritionGoal;
  var selectedActivity = profile.activityLevel;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          final choosingGoal = step == 0;
          return SafeArea(
            top: false,
            child: FractionallySizedBox(
              heightFactor: 0.94,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.96),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(32)),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                            color: colors.outlineVariant,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: colors.inverseSurface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Icon(
                              choosingGoal
                                  ? Icons.flag_outlined
                                  : Icons.directions_run_rounded,
                              color: colors.onInverseSurface,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Nutrition target',
                                  style: textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${selectedGoal.label} · ${selectedActivity.label}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Get.back<void>(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        choosingGoal ? 'Choose your goal' : 'Activity level',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            children: choosingGoal
                                ? NutritionGoal.values
                                    .map(
                                      (goal) => _NutritionChoiceTile(
                                        selected: selectedGoal == goal,
                                        title: goal.label,
                                        subtitle: _goalDescription(goal),
                                        icon: _goalIcon(goal),
                                        onTap: () => setState(
                                          () => selectedGoal = goal,
                                        ),
                                      ),
                                    )
                                    .toList()
                                : ActivityLevel.values
                                    .map(
                                      (level) => _NutritionChoiceTile(
                                        selected: selectedActivity == level,
                                        title: level.label,
                                        subtitle: _activityDescription(level),
                                        icon: _activityIcon(level),
                                        onTap: () => setState(
                                          () => selectedActivity = level,
                                        ),
                                      ),
                                    )
                                    .toList(),
                          ),
                        ),
                      ),
                      if (selectedGoal == NutritionGoal.pregnancy)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Pregnancy targets are estimates. Please follow your doctor or nutritionist advice.',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              height: 1.3,
                            ),
                          ),
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () async {
                            if (choosingGoal) {
                              setState(() => step = 1);
                              return;
                            }
                            final didSave = await Get.find<FoodController>()
                                .updateNutritionTargetPreferences(
                              nutritionGoal: selectedGoal,
                              activityLevel: selectedActivity,
                            );
                            if (!didSave) {
                              return;
                            }
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                            Get.snackbar(
                              'Nutrition target',
                              'Targets updated.',
                            );
                          },
                          child: Text(
                            choosingGoal ? 'Select activity level' : 'Save',
                          ),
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
    },
  );
}

class _NutritionChoiceTile extends StatelessWidget {
  const _NutritionChoiceTile({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? colors.inverseSurface
                : colors.surfaceContainerHighest.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? colors.outline : colors.outlineVariant,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? colors.onInverseSurface : colors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: selected
                                ? colors.onInverseSurface
                                : colors.onSurface,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: selected
                                ? colors.onInverseSurface.withValues(alpha: 0.8)
                                : colors.onSurfaceVariant,
                            height: 1.3,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? colors.onInverseSurface : colors.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool _canCalculateNutrition(FoodEntryModel entry) {
  if (entry.hasAiNutrition) {
    return false;
  }
  if (entry.isDrink && entry.drinkTags.contains('hydration')) {
    return false;
  }
  return true;
}

String _goalDescription(NutritionGoal goal) {
  switch (goal) {
    case NutritionGoal.healthyDiet:
      return 'Balanced target for everyday healthy eating.';
    case NutritionGoal.loseWeight:
      return 'Slightly lower calories with stronger protein support.';
    case NutritionGoal.gainWeight:
      return 'Higher calories for steady weight gain.';
    case NutritionGoal.maintain:
      return 'Keep current weight with stable daily targets.';
    case NutritionGoal.pregnancy:
      return 'Higher calorie and water estimate for pregnancy.';
  }
}

IconData _goalIcon(NutritionGoal goal) {
  switch (goal) {
    case NutritionGoal.healthyDiet:
      return Icons.eco_outlined;
    case NutritionGoal.loseWeight:
      return Icons.trending_down_rounded;
    case NutritionGoal.gainWeight:
      return Icons.trending_up_rounded;
    case NutritionGoal.maintain:
      return Icons.balance_rounded;
    case NutritionGoal.pregnancy:
      return Icons.favorite_border_rounded;
  }
}

String _activityDescription(ActivityLevel level) {
  switch (level) {
    case ActivityLevel.low:
      return 'Mostly sitting, light walking, little exercise.';
    case ActivityLevel.moderate:
      return 'Normal daily movement or exercise 2-4 days/week.';
    case ActivityLevel.high:
      return 'Active job, intense exercise, sports, or training.';
  }
}

IconData _activityIcon(ActivityLevel level) {
  switch (level) {
    case ActivityLevel.low:
      return Icons.self_improvement_rounded;
    case ActivityLevel.moderate:
      return Icons.directions_walk_rounded;
    case ActivityLevel.high:
      return Icons.directions_run_rounded;
  }
}

class _NutritionCalculationOverlay extends StatelessWidget {
  const _NutritionCalculationOverlay();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final controller = Get.find<FoodController>();

    return ColoredBox(
      color: colors.scrim.withValues(alpha: 0.18),
      child: Center(
        child: Container(
          width: 240,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: colors.shadow.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Obx(() {
            final total = controller.calculatingNutritionTotal.value;
            final index = controller.calculatingNutritionIndex.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                ),
                const SizedBox(height: 16),
                Text(
                  'Analyzing with AI…',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  total > 0
                      ? 'Calculating nutrition for log $index of $total.'
                      : 'This can take a few seconds.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurface.withValues(alpha: 0.7),
                        height: 1.35,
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

class _CalculateDayNutritionButton extends StatelessWidget {
  const _CalculateDayNutritionButton({required this.entries});

  final List<FoodEntryModel> entries;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final controller = Get.find<FoodController>();

    return Obx(() {
      final isLoading = controller.calculatingNutritionEntryId.value != null;
      final total = controller.calculatingNutritionTotal.value;
      final index = controller.calculatingNutritionIndex.value;
      final label = isLoading && total > 0
          ? 'Analyzing $index of $total logs with AI…'
          : 'Calculate nutrition';
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: isLoading
              ? null
              : () => controller.calculateMissingNutrition(entries),
          icon: isLoading
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.primary,
                  ),
                )
              : const Icon(Icons.auto_awesome_outlined, size: 18),
          label: Text(label),
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.primary,
            side: BorderSide(color: colors.primary, width: 1.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
      );
    });
  }
}

class _NutritionMetricTile extends StatelessWidget {
  const _NutritionMetricTile({
    required this.label,
    required this.actual,
    required this.target,
    required this.unit,
    this.onTap,
  });

  final String label;
  final int actual;
  final int target;
  final String unit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final progress = target <= 0 ? 0.0 : (actual / target).clamp(0.0, 1.0);

    return SizedBox(
      width: 132,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    if (onTap != null)
                      Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: colors.primary.withValues(alpha: 0.7),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '$actual / $target $unit',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: colors.outlineVariant,
                    color: colors.primary,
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

class _FoodLogCard extends StatelessWidget {
  const _FoodLogCard({required this.entry});

  static const _cardRadius = 34.0;

  final FoodEntryModel entry;

  bool get _hasImage => entry.imageUrl != null && entry.imageUrl!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final description = entry.displayText;
    final periodLabel = AppDateUtils.foodLogPeriodLabel(entry.createdAt);
    return Card(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cardRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _EntryTypePill(entry: entry, periodLabel: periodLabel),
                const Spacer(),
                Text(
                  AppDateUtils.shortTime(entry.createdAt),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => _openEditEntrySheet(context, entry),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: colors.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: _hasImage
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.network(
                          entry.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _CardTextPreview(
                            text: description.isEmpty
                                ? 'Image food log'
                                : description,
                          ),
                        ),
                      )
                    : entry.isDrink
                        ? _DrinkCardPreview(entry: entry)
                        : _CardTextPreview(
                            text: description.isEmpty
                                ? 'Food log entry'
                                : description,
                          ),
              ),
            ),
            if (_hasImage && description.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      height: 1.35,
                    ),
              ),
            ],
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x443D5308),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                  BoxShadow(
                    color: Color(0x26FFFFFF),
                    blurRadius: 2,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: InkWell(
                onTap: () async {
                  final hasImage =
                      entry.imageUrl != null && entry.imageUrl!.isNotEmpty;
                  final canUseAi = await Get.find<AIController>().canUseAi(
                    entry.isDrink ? 'Drink AI insights' : 'Meal AI insights',
                    cost: hasImage ? AiCreditCost.heavy : AiCreditCost.standard,
                  );
                  if (!canUseAi) {
                    return;
                  }
                  if (!context.mounted) {
                    return;
                  }
                  await _showFoodInsightsSheet(
                    context: context,
                    entry: entry,
                  );
                },
                borderRadius: BorderRadius.circular(999),
                child: Row(
                  children: [
                    Icon(
                      entry.isDrink
                          ? Icons.local_drink_rounded
                          : Icons.auto_awesome_outlined,
                      color: colors.onPrimary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        entry.isDrink ? 'Drink Insights' : 'AI Insights',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: colors.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                    ),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: colors.primary,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _openEditEntrySheet(
  BuildContext context,
  FoodEntryModel entry,
) async {
  final controller = Get.find<FoodController>();
  if (entry.isDrink) {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddDrinkSheet(editingEntry: entry),
    );
    return;
  }

  controller.startEditFood(entry);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const AddFoodSheet(),
  );
}

Future<void> _showFoodInsightsSheet({
  required BuildContext context,
  required FoodEntryModel entry,
}) {
  final colors = Theme.of(context).colorScheme;
  final description = (entry.text ?? '').trim();
  final future = Get.find<AIController>().saveFoodInsight(entry);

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
          heightFactor: 0.88,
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
                      child: _InsightErrorState(message: '$error'),
                    );
                  } else {
                    final analysis = snapshot.data;
                    final details = analysis != null
                        ? _FoodInsightDetails.fromAnalysis(analysis)
                        : _FoodInsightDetails.fallbackForEntry(entry);
                    final badgeColor =
                        _FoodInsightDetails.badgeColorFor(details.healthLabel);

                    body = SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  details.healthLabel,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: badgeColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _InsightInfoRow(
                            icon: Icons.restaurant_menu_rounded,
                            title: 'You ate',
                            value: description.isEmpty
                                ? 'No description was added for this food log.'
                                : description,
                          ),
                          const SizedBox(height: 12),
                          _InsightInfoRow(
                            icon: Icons.favorite_border_rounded,
                            title: 'Healthy or not',
                            value: details.healthyOrNotReason,
                          ),
                          const SizedBox(height: 12),
                          _InsightInfoRow(
                            icon: Icons.local_fire_department_outlined,
                            title: 'Estimated calories',
                            value: details.estimatedCalories,
                          ),
                          ..._macroInsightRows(details),
                          if (details.suggestion.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _InsightInfoRow(
                              icon: Icons.tips_and_updates_outlined,
                              title: 'Suggestion',
                              value: details.suggestion,
                            ),
                          ],
                          if (analysis != null ||
                              details.atomAiSays.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _InsightInfoRow(
                              icon: Icons.auto_awesome_outlined,
                              title: 'AI says',
                              value: details.atomAiSays.isNotEmpty
                                  ? details.atomAiSays
                                  : analysis!.result,
                            ),
                          ],
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              'These AI insights are estimated from your meal text and may not be fully accurate.',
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
                              'AI Insights',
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

Future<void> _showDailyInsightsSheet({
  required BuildContext context,
  required DateTime date,
  required List<FoodEntryModel> entries,
}) {
  final colors = Theme.of(context).colorScheme;
  final targets = Get.find<FoodController>().nutritionTargets.value;
  final future = Get.find<AIController>().runDailyInsightForDate(date);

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
          heightFactor: 0.88,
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
                      child: _InsightErrorState(message: '$error'),
                    );
                  } else {
                    final analysis = snapshot.data;
                    final details = analysis != null
                        ? _FoodInsightDetails.fromAnalysis(analysis)
                        : _FoodInsightDetails.fallbackForDay(entries);
                    final badgeColor =
                        _FoodInsightDetails.badgeColorFor(details.healthLabel);

                    body = SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  "Today's insight",
                                  style:
                                      Theme.of(context).textTheme.headlineSmall,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  details.healthLabel,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: badgeColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _DailyLogTimeline(entries: entries),
                          if (targets != null) ...[
                            const SizedBox(height: 12),
                            _DailyInsightNutritionBlock(
                              entries: entries,
                              targets: targets,
                            ),
                          ],
                          const SizedBox(height: 12),
                          _InsightInfoRow(
                            icon: Icons.favorite_border_rounded,
                            title: 'Whole day review',
                            value: details.healthyOrNotReason.trim().isEmpty
                                ? 'No day review available yet.'
                                : details.healthyOrNotReason,
                          ),
                          const SizedBox(height: 12),
                          _MealTimingBlock(entries: entries),
                          const SizedBox(height: 12),
                          _DailyInsightTotalsBlock(
                            entries: entries,
                            targets: targets,
                          ),
                          if (details.suggestion.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _InsightInfoRow(
                              icon: Icons.tips_and_updates_outlined,
                              title: 'Suggestion',
                              value: details.suggestion,
                            ),
                          ],
                          if (analysis != null ||
                              details.atomAiSays.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _InsightInfoRow(
                              icon: Icons.auto_awesome_outlined,
                              title: 'Food and drinks review',
                              value: details.atomAiSays.isNotEmpty
                                  ? details.atomAiSays
                                  : analysis!.result,
                            ),
                          ],
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              'These AI insights are estimated from your saved logs for this day and may not be fully accurate.',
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
                              'AI Insights',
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

class _DailyInsightNutritionBlock extends StatelessWidget {
  const _DailyInsightNutritionBlock({
    required this.entries,
    required this.targets,
  });

  final List<FoodEntryModel> entries;
  final NutritionTargetsModel targets;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final actuals = NutritionTotalsEstimator.fromEntries(entries);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.monitor_heart_outlined, color: colors.primary),
              const SizedBox(width: 12),
              Text(
                'Required vs actual',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _TappableMetricLine(
            label: 'Calories',
            actual: actuals.caloriesKcal,
            target: targets.caloriesKcal,
            unit: 'kcal',
            onTap: () => showMacroBreakdownSheet(
              context: context,
              macro: MacroType.calories,
              targetValue: targets.caloriesKcal,
              entriesLoader: () async => entries,
            ),
          ),
          _TappableMetricLine(
            label: 'Protein',
            actual: actuals.proteinGrams,
            target: targets.proteinGrams,
            unit: 'g',
            onTap: () => showMacroBreakdownSheet(
              context: context,
              macro: MacroType.protein,
              targetValue: targets.proteinGrams,
              entriesLoader: () async => entries,
            ),
          ),
          _TappableMetricLine(
            label: 'Carbs',
            actual: actuals.carbsGrams,
            target: targets.carbsGrams,
            unit: 'g',
            onTap: () => showMacroBreakdownSheet(
              context: context,
              macro: MacroType.carbs,
              targetValue: targets.carbsGrams,
              entriesLoader: () async => entries,
            ),
          ),
          _TappableMetricLine(
            label: 'Fat',
            actual: actuals.fatGrams,
            target: targets.fatGrams,
            unit: 'g',
            onTap: () => showMacroBreakdownSheet(
              context: context,
              macro: MacroType.fat,
              targetValue: targets.fatGrams,
              entriesLoader: () async => entries,
            ),
          ),
          Text(
            'Water: ${actuals.waterMl} / ${targets.waterMl} ml',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 2),
          Text(
            'Meals logged: ${actuals.mealCount}. Drinks logged: ${actuals.drinkCount}.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (actuals.mealCount < 3) ...[
            const SizedBox(height: 2),
            Text(
              'Meal guidance: log at least 3 meals for a complete day review.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}

class _MealTimingBlock extends StatelessWidget {
  const _MealTimingBlock({required this.entries});

  final List<FoodEntryModel> entries;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final report = MealTimingAnalyzer.analyze(entries);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.schedule_outlined, color: colors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Meal timing',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            report.overallSummary,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.4,
                ),
          ),
          for (final issue in report.issues) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surface.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    issue.headline,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    issue.detail,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.35,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    issue.advice,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          height: 1.4,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TappableMetricLine extends StatelessWidget {
  const _TappableMetricLine({
    required this.label,
    required this.actual,
    required this.target,
    required this.unit,
    required this.onTap,
  });

  final String label;
  final int actual;
  final int target;
  final String unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$label: $actual / $target $unit',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: colors.primary.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyLogTimeline extends StatelessWidget {
  const _DailyLogTimeline({required this.entries});

  final List<FoodEntryModel> entries;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final sorted = entries.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final totals = NutritionTotalsEstimator.fromEntries(entries);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.today_outlined, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Logs today',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${totals.mealCount} meals · ${totals.drinkCount} drinks',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                if (sorted.isEmpty)
                  Text(
                    'No meals or drinks logged yet.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  )
                else
                  ...sorted.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 54,
                            child: Text(
                              AppDateUtils.shortTime(entry.createdAt),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              entry.displayText.trim().isEmpty
                                  ? entry.isDrink
                                      ? 'Drink log'
                                      : 'Meal log'
                                  : entry.displayText.trim(),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(height: 1.25),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardTextPreview extends StatelessWidget {
  const _CardTextPreview({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 170;
        final innerPadding = compact ? 16.0 : 24.0;
        final lineSpacing = compact ? 34.0 : 42.0;
        final lineCount = (constraints.maxHeight / lineSpacing).ceil() + 2;

        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFFFAFBF4),
                      colors.surfaceContainerHighest,
                    ],
                  ),
                ),
                child: SizedBox.expand(
                  child: Stack(
                    children: [
                      Positioned(
                        left: compact ? 24 : 32,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 2,
                          color: const Color(0xFFE3CACA),
                        ),
                      ),
                      ...List.generate(lineCount, (index) {
                        final top = innerPadding + 38 + (index * lineSpacing);
                        return Positioned(
                          left: 0,
                          right: 0,
                          top: top,
                          child: Container(
                            height: 1,
                            color: const Color(0xFFD6E1DA),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  innerPadding + 16,
                  innerPadding + 6,
                  innerPadding,
                  innerPadding,
                ),
                child: ClipRect(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Text(
                      text,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w500,
                                height: compact ? 1.5 : 1.6,
                                fontSize: compact ? 20 : 22,
                              ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EntryTypePill extends StatelessWidget {
  const _EntryTypePill({
    required this.entry,
    required this.periodLabel,
  });

  final FoodEntryModel entry;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            entry.isDrink
                ? Icons.local_drink_rounded
                : Icons.restaurant_menu_rounded,
            size: 15,
            color: colors.primary,
          ),
          const SizedBox(width: 6),
          Text(
            entry.isDrink ? 'Drink · $periodLabel' : periodLabel,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _DrinkCardPreview extends StatelessWidget {
  const _DrinkCardPreview({required this.entry});

  final FoodEntryModel entry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = (entry.drinkName ?? 'Drink').trim();
    final amount = entry.amountLabel;
    final tags = entry.drinkTags.where((tag) => tag != 'custom').toList();

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFFAFBF4),
            colors.surfaceContainerHighest,
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Icon(
                  Icons.local_drink_rounded,
                  color: colors.onPrimary,
                  size: 26,
                ),
              ),
            ),
            const Spacer(),
            Text(
              name.isEmpty ? 'Drink' : name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 24,
                    height: 1.12,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              amount.isEmpty ? entry.displayText : amount,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tag in tags.take(3))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        tag,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FoodInsightDetails {
  const _FoodInsightDetails({
    required this.healthLabel,
    required this.healthyOrNotReason,
    required this.suggestion,
    required this.estimatedCalories,
    required this.estimatedProtein,
    required this.estimatedCarbs,
    required this.estimatedFat,
    required this.atomAiSays,
  });

  final String healthLabel;
  final String healthyOrNotReason;
  final String suggestion;
  final String estimatedCalories;
  final String estimatedProtein;
  final String estimatedCarbs;
  final String estimatedFat;
  final String atomAiSays;

  static _FoodInsightDetails fromAnalysis(AnalysisModel analysis) {
    final details = analysis.details;
    if (details != null) {
      return _FoodInsightDetails(
        healthLabel: details.healthLabel,
        healthyOrNotReason: details.healthyOrNotReason,
        suggestion: details.suggestion,
        estimatedCalories: details.estimatedCalories,
        estimatedProtein: details.estimatedProtein,
        estimatedCarbs: details.estimatedCarbs,
        estimatedFat: details.estimatedFat,
        atomAiSays: details.atomAiSays.isNotEmpty
            ? details.atomAiSays
            : analysis.result,
      );
    }
    return _FoodInsightDetails(
      healthLabel: 'Balanced',
      healthyOrNotReason:
          'This insight was saved before structured AI fields were available.',
      suggestion: '',
      estimatedCalories: 'Estimated',
      estimatedProtein: '',
      estimatedCarbs: '',
      estimatedFat: '',
      atomAiSays: analysis.result,
    );
  }

  static _FoodInsightDetails fallbackForEntry(FoodEntryModel entry) {
    final estimate = _buildEstimate(
      texts: [(entry.text ?? '').trim()],
      hasImage: entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
      contextLabel: 'this meal',
    );
    return _FoodInsightDetails(
      healthLabel: estimate.healthLabel,
      healthyOrNotReason: estimate.healthSummary,
      suggestion: estimate.suggestion,
      estimatedCalories: '${estimate.calorieEstimate} kcal',
      estimatedProtein: estimate.estimatedProtein,
      estimatedCarbs: estimate.estimatedCarbs,
      estimatedFat: estimate.estimatedFat,
      atomAiSays:
          'This is a local estimate based on the saved meal text, so calorie and quality judgments may vary.',
    );
  }

  static _FoodInsightDetails fallbackForDay(List<FoodEntryModel> entries) {
    final estimate = _buildEstimate(
      texts: entries.map((entry) => (entry.text ?? '').trim()).toList(),
      hasImage: entries.any(
        (entry) => entry.imageUrl != null && entry.imageUrl!.isNotEmpty,
      ),
      contextLabel: 'this day',
    );
    return _FoodInsightDetails(
      healthLabel: estimate.healthLabel,
      healthyOrNotReason: estimate.healthSummary,
      suggestion: estimate.suggestion,
      estimatedCalories: '${estimate.calorieEstimate} kcal',
      estimatedProtein: estimate.estimatedProtein,
      estimatedCarbs: estimate.estimatedCarbs,
      estimatedFat: estimate.estimatedFat,
      atomAiSays:
          'This is a local estimate based on the saved logs for the day, so calorie and quality judgments may vary.',
    );
  }

  static Color badgeColorFor(String healthLabel) {
    final label = healthLabel.toLowerCase();
    if (label.contains('unhealthy') ||
        label.contains('heavy') ||
        label.contains('heavier')) {
      return const Color(0xFFB2442E);
    }
    if (label.contains('balanced') || label.contains('mixed')) {
      return const Color(0xFF8F9D72);
    }
    return const Color(0xFF3D5308);
  }

  static _FoodEstimateSeed _buildEstimate({
    required List<String> texts,
    required bool hasImage,
    required String contextLabel,
  }) {
    final text = texts.join(' ').toLowerCase();

    const healthyKeywords = [
      'salad',
      'fruit',
      'vegetable',
      'veggie',
      'grilled',
      'boiled',
      'oats',
      'yogurt',
      'dal',
      'lentil',
      'egg',
      'chicken',
      'fish',
      'rice',
      'roti',
      'water',
      'smoothie',
    ];
    const indulgentKeywords = [
      'burger',
      'pizza',
      'fries',
      'fried',
      'cake',
      'ice cream',
      'cola',
      'soda',
      'shawarma',
      'paratha',
      'biryani',
      'dessert',
      'chips',
      'donut',
    ];

    var healthyHits = 0;
    var indulgentHits = 0;

    for (final word in healthyKeywords) {
      if (text.contains(word)) {
        healthyHits++;
      }
    }
    for (final word in indulgentKeywords) {
      if (text.contains(word)) {
        indulgentHits++;
      }
    }

    final wordCount = text
        .split(RegExp(r'\s+'))
        .where((word) => word.trim().isNotEmpty)
        .length;

    var calories =
        180 + (wordCount * 18) + (indulgentHits * 110) + (healthyHits * 35);
    if (hasImage) {
      calories += 40;
    }
    calories = calories.clamp(120, 2600);

    if (healthyHits > indulgentHits) {
      return _FoodEstimateSeed(
        calorieEstimate: calories,
        healthLabel: 'Looks healthy',
        healthSummary:
            'The foods mentioned in $contextLabel appear fairly balanced, although this is still an estimate.',
        suggestion:
            'Keep portions steady and add vegetables or water if you want the pattern to stay balanced.',
      );
    }
    if (indulgentHits > healthyHits) {
      return _FoodEstimateSeed(
        calorieEstimate: calories,
        healthLabel: 'Unhealthy',
        healthSummary:
            'The foods mentioned in $contextLabel may be heavier in oil, sugar, or refined carbs.',
        suggestion:
            'A lighter next meal with vegetables, protein, and fewer fried items could help balance things out.',
      );
    }
    return _FoodEstimateSeed(
      calorieEstimate: calories,
      healthLabel: 'Balanced',
      healthSummary:
          'The pattern in $contextLabel looks mixed or reasonably balanced from the saved text, but it is still an estimate.',
      suggestion:
          'Adding clearer portion sizes or sides next time would help make the estimate more accurate.',
    );
  }
}

List<Widget> _macroInsightRows(_FoodInsightDetails details) {
  final rows = <Widget>[];
  if (details.estimatedProtein.isNotEmpty) {
    rows.addAll([
      const SizedBox(height: 12),
      _InsightInfoRow(
        icon: Icons.fitness_center_rounded,
        title: 'Estimated protein',
        value: details.estimatedProtein,
      ),
    ]);
  }
  if (details.estimatedCarbs.isNotEmpty) {
    rows.addAll([
      const SizedBox(height: 12),
      _InsightInfoRow(
        icon: Icons.grain_rounded,
        title: 'Estimated carbs',
        value: details.estimatedCarbs,
      ),
    ]);
  }
  if (details.estimatedFat.isNotEmpty) {
    rows.addAll([
      const SizedBox(height: 12),
      _InsightInfoRow(
        icon: Icons.opacity_rounded,
        title: 'Estimated fat',
        value: details.estimatedFat,
      ),
    ]);
  }
  return rows;
}

String _dailyTotalLine({
  required String label,
  required int actual,
  required int? target,
  required String unit,
}) {
  if (target == null) {
    return '$label actual: $actual $unit';
  }
  return '$label actual/required: $actual / $target $unit';
}

String _dailyWaterLine(int actual, int? target) {
  if (target == null) {
    return 'Water actual: ${_amountLabel(actual)}';
  }
  return 'Water actual/required: ${_amountLabel(actual)} / ${_amountLabel(target)}';
}

String _amountLabel(int amountMl) {
  if (amountMl >= 1000) {
    return '${(amountMl / 1000).toStringAsFixed(amountMl % 1000 == 0 ? 0 : 1)} L';
  }
  return '$amountMl ml';
}

class _FoodEstimateSeed {
  const _FoodEstimateSeed({
    required this.calorieEstimate,
    required this.healthLabel,
    required this.healthSummary,
    required this.suggestion,
  });

  final int calorieEstimate;
  final String healthLabel;
  final String healthSummary;
  final String suggestion;

  String get estimatedProtein => '${(calorieEstimate * 0.18 / 4).round()} g';

  String get estimatedCarbs => '${(calorieEstimate * 0.48 / 4).round()} g';

  String get estimatedFat => '${(calorieEstimate * 0.28 / 9).round()} g';
}

class _InsightInfoRow extends StatelessWidget {
  const _InsightInfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        height: 1.35,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyInsightTotalsBlock extends StatelessWidget {
  const _DailyInsightTotalsBlock({
    required this.entries,
    required this.targets,
  });

  final List<FoodEntryModel> entries;
  final NutritionTargetsModel? targets;

  @override
  Widget build(BuildContext context) {
    final actuals = NutritionTotalsEstimator.fromEntries(entries);
    return _InsightInfoRow(
      icon: Icons.local_fire_department_outlined,
      title: 'Nutrition totals',
      value: [
        _dailyTotalLine(
          label: 'Calories',
          actual: actuals.caloriesKcal,
          target: targets?.caloriesKcal,
          unit: 'kcal',
        ),
        _dailyTotalLine(
          label: 'Protein',
          actual: actuals.proteinGrams,
          target: targets?.proteinGrams,
          unit: 'g',
        ),
        _dailyTotalLine(
          label: 'Carbs',
          actual: actuals.carbsGrams,
          target: targets?.carbsGrams,
          unit: 'g',
        ),
        _dailyTotalLine(
          label: 'Fat',
          actual: actuals.fatGrams,
          target: targets?.fatGrams,
          unit: 'g',
        ),
        _dailyWaterLine(actuals.waterMl, targets?.waterMl),
      ].join('\n'),
    );
  }
}

class _InsightErrorState extends StatelessWidget {
  const _InsightErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}

class _FoodDaySectionData {
  const _FoodDaySectionData({
    required this.label,
    required this.entries,
  });

  final String label;
  final List<FoodEntryModel> entries;
}
