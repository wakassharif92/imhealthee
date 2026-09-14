import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/session_service.dart';
import '../../../core/utils/uuid_utils.dart';
import '../../../data/models/book_reading_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/health_hub_models.dart';
import '../../../data/models/meal_plan_model.dart';
import '../../../data/models/nutrition_targets_model.dart';
import '../../../data/models/nutrition_totals_model.dart';
import '../../../data/models/routine_plan_model.dart';
import '../../../data/repositories/ai_repository.dart';
import '../../../data/repositories/book_reading_repository.dart';
import '../../../data/repositories/health_hub_repository.dart';
import '../../../data/repositories/meal_plan_repository.dart';
import '../../../data/repositories/routine_plan_repository.dart';
import '../../book_reading/controllers/book_reading_controller.dart';
import '../../food_log/controllers/food_controller.dart';
import '../../health_hub/controllers/health_hub_controller.dart';
import '../../meal_plan/controllers/meal_plan_controller.dart';
import '../../routine_plan/controllers/routine_plan_controller.dart';

class WaterLogStatsSheet extends StatelessWidget {
  const WaterLogStatsSheet({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return _StatsSheetShell(
      title: 'Water Log',
      icon: Icons.water_drop_outlined,
      builder: (range) {
        final entries = _entriesForRange(
          Get.find<FoodController>().foodList,
          range.start,
          range.end,
        );
        final drinkEntries = entries.where((entry) => entry.isDrink).toList();
        final waterMl = drinkEntries.fold<int>(
          0,
          (sum, entry) => entry.drinkTags.contains('hydration')
              ? sum + (entry.drinkAmountMl ?? 0)
              : sum,
        );
        final drinkTotals = _drinkTotals(drinkEntries);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HeroTotalCard(
              icon: Icons.water_drop_rounded,
              label: 'Total water intake',
              value: _amountLabel(waterMl),
              subtitle: '${drinkEntries.length} drink logs in this range',
            ),
            const SizedBox(height: 14),
            Text(
              'Drink breakdown',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            if (drinkTotals.isEmpty)
              const _EmptyStatsMessage(
                message: 'No drinks logged in this date range.',
              )
            else
              ...drinkTotals.entries.map(
                (item) => _StatLineTile(
                  icon: _drinkIcon(item.key),
                  label: item.key,
                  value: _amountLabel(item.value),
                ),
              ),
          ],
        );
      },
    );
  }
}

class NutritionStatsSheet extends StatelessWidget {
  const NutritionStatsSheet({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return _StatsSheetShell(
      title: 'Statistics',
      icon: Icons.query_stats_rounded,
      builder: (range) {
        final controller = Get.find<FoodController>();
        final entries = _entriesForRange(
          controller.foodList,
          range.start,
          range.end,
        );
        final totals = NutritionTotalsEstimator.fromEntries(entries);
        final dailyGroups = _groupByDay(entries);
        final dailyItems = dailyGroups.entries.toList()
          ..sort((a, b) => b.key.compareTo(a.key));
        final targets = controller.nutritionTargets.value;
        final rangeDays = _daysInRange(range);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _MacroStatTile(
                  label: 'Calories',
                  value: _targetStatLabel(
                    actual: totals.caloriesKcal,
                    target: targets?.caloriesKcal,
                    multiplier: rangeDays,
                    unit: 'kcal',
                  ),
                  icon: Icons.local_fire_department_outlined,
                ),
                _MacroStatTile(
                  label: 'Protein',
                  value: _targetStatLabel(
                    actual: totals.proteinGrams,
                    target: targets?.proteinGrams,
                    multiplier: rangeDays,
                    unit: 'g',
                  ),
                  icon: Icons.fitness_center_rounded,
                ),
                _MacroStatTile(
                  label: 'Carbs',
                  value: _targetStatLabel(
                    actual: totals.carbsGrams,
                    target: targets?.carbsGrams,
                    multiplier: rangeDays,
                    unit: 'g',
                  ),
                  icon: Icons.grain_rounded,
                ),
                _MacroStatTile(
                  label: 'Fat',
                  value: _targetStatLabel(
                    actual: totals.fatGrams,
                    target: targets?.fatGrams,
                    multiplier: rangeDays,
                    unit: 'g',
                  ),
                  icon: Icons.opacity_rounded,
                ),
                _MacroStatTile(
                  label: 'Water',
                  value: _targetStatLabel(
                    actual: totals.waterMl,
                    target: targets?.waterMl,
                    multiplier: rangeDays,
                    unit: 'ml',
                    amount: true,
                  ),
                  icon: Icons.water_drop_outlined,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Date wise intake',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            if (dailyGroups.isEmpty)
              const _EmptyStatsMessage(
                message: 'No meals or drinks logged in this date range.',
              )
            else
              ...dailyItems.asMap().entries.map((indexedItem) {
                final item = indexedItem.value;
                final dayTotals = NutritionTotalsEstimator.fromEntries(
                  item.value,
                );
                return _DailyNutritionTile(
                  index: indexedItem.key + 1,
                  date: item.key,
                  totals: dayTotals,
                  targets: targets,
                );
              }),
            const SizedBox(height: 18),
            _MealQualityStatsSection(range: range),
            const SizedBox(height: 18),
            _MealPlanStatsSection(range: range),
            const SizedBox(height: 18),
            _MedicineStatsSection(range: range),
            // Routine stats are hidden along with the Routine Plan menu entry
            // while the module is replaced by Habits in Phase 2 (see
            // pending.md) — showing stats for something the user can no
            // longer open would be a dead end. The section itself is kept.
            // const SizedBox(height: 18),
            // _RoutineStatsSection(range: range),
            // Book reading stats are part of Phase 2 and intentionally hidden
            // from production Statistics for now.
            // const SizedBox(height: 18),
            // _BookReadingStatsSection(range: range),
          ],
        );
      },
    );
  }
}

class _StatsSheetShell extends StatefulWidget {
  const _StatsSheetShell({
    required this.title,
    required this.icon,
    required this.builder,
  });

  final String title;
  final IconData icon;
  final Widget Function(_StatsRange range) builder;

  @override
  State<_StatsSheetShell> createState() => _StatsSheetShellState();
}

class _StatsSheetShellState extends State<_StatsSheetShell> {
  _RangePreset _preset = _RangePreset.today;
  DateTimeRange? _customRange;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final range = _activeRange();

    return FractionallySizedBox(
      heightFactor: 0.88,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                Row(
                  children: [
                    Icon(widget.icon, color: colors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.title,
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
                  _rangeLabel(range),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 14),
                _RangeFilterBar(
                  selected: _preset,
                  onSelected: (preset) async {
                    if (preset == _RangePreset.custom) {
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
                      });
                      return;
                    }
                    setState(() => _preset = preset);
                  },
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: Obx(
                    () => SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: widget.builder(range),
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

  _StatsRange _activeRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_preset) {
      case _RangePreset.week:
        return _StatsRange(today.subtract(const Duration(days: 6)), today);
      case _RangePreset.month:
        return _StatsRange(today.subtract(const Duration(days: 29)), today);
      case _RangePreset.year:
        return _StatsRange(today.subtract(const Duration(days: 364)), today);
      case _RangePreset.custom:
        final custom = _customRange;
        if (custom == null) {
          return _StatsRange(today, today);
        }
        return _StatsRange(
          DateTime(custom.start.year, custom.start.month, custom.start.day),
          DateTime(custom.end.year, custom.end.month, custom.end.day),
        );
      case _RangePreset.today:
        return _StatsRange(today, today);
    }
  }
}

class _RangeFilterBar extends StatelessWidget {
  const _RangeFilterBar({
    required this.selected,
    required this.onSelected,
  });

  final _RangePreset selected;
  final ValueChanged<_RangePreset> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChipButton(
            label: 'Today',
            selected: selected == _RangePreset.today,
            onTap: () => onSelected(_RangePreset.today),
          ),
          _FilterChipButton(
            label: '7 days',
            selected: selected == _RangePreset.week,
            onTap: () => onSelected(_RangePreset.week),
          ),
          _FilterChipButton(
            label: '30 days',
            selected: selected == _RangePreset.month,
            onTap: () => onSelected(_RangePreset.month),
          ),
          _FilterChipButton(
            label: '1 year',
            selected: selected == _RangePreset.year,
            onTap: () => onSelected(_RangePreset.year),
          ),
          _FilterChipButton(
            label: 'Custom',
            selected: selected == _RangePreset.custom,
            onTap: () => onSelected(_RangePreset.custom),
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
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

class _HeroTotalCard extends StatelessWidget {
  const _HeroTotalCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.onPrimary, size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.onPrimary.withValues(alpha: 0.86),
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onPrimary.withValues(alpha: 0.82),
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

class _StatLineTile extends StatelessWidget {
  const _StatLineTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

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
      child: Row(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroStatTile extends StatelessWidget {
  const _MacroStatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 148,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.primary),
            const SizedBox(height: 10),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyNutritionTile extends StatelessWidget {
  const _DailyNutritionTile({
    required this.index,
    required this.date,
    required this.totals,
    required this.targets,
  });

  final int index;
  final DateTime date;
  final NutritionTotalsModel totals;
  final NutritionTargetsModel? targets;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$index',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.calendar_today_outlined, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _dateLabel(date),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DailyNutritionMetricRow(
            label: 'Calories',
            actual: '${totals.caloriesKcal}',
            target: targets == null ? null : '${targets!.caloriesKcal}',
            unit: 'kcal',
          ),
          _DailyNutritionMetricRow(
            label: 'Protein',
            actual: '${totals.proteinGrams}',
            target: targets == null ? null : '${targets!.proteinGrams}',
            unit: 'g',
          ),
          _DailyNutritionMetricRow(
            label: 'Carbs',
            actual: '${totals.carbsGrams}',
            target: targets == null ? null : '${targets!.carbsGrams}',
            unit: 'g',
          ),
          _DailyNutritionMetricRow(
            label: 'Fat',
            actual: '${totals.fatGrams}',
            target: targets == null ? null : '${targets!.fatGrams}',
            unit: 'g',
          ),
          _DailyNutritionMetricRow(
            label: 'Water',
            actual: _amountLabel(totals.waterMl),
            target: targets == null ? null : _amountLabel(targets!.waterMl),
          ),
        ],
      ),
    );
  }
}

class _DailyNutritionMetricRow extends StatelessWidget {
  const _DailyNutritionMetricRow({
    required this.label,
    required this.actual,
    this.target,
    this.unit = '',
  });

  final String label;
  final String actual;
  final String? target;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final unitSuffix = unit.isEmpty ? '' : ' $unit';
    final value =
        target == null ? '$actual$unitSuffix' : '$actual / $target$unitSuffix';

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w900,
                ),
          ),
        ],
      ),
    );
  }
}

class _MealPlanStatsSection extends StatefulWidget {
  const _MealPlanStatsSection({required this.range});

  final _StatsRange range;

  @override
  State<_MealPlanStatsSection> createState() => _MealPlanStatsSectionState();
}

class _MealPlanStatsSectionState extends State<_MealPlanStatsSection> {
  late Future<List<MealPlanItemLogModel>> _logsFuture;
  final _controller = Get.find<MealPlanController>();
  final _repository = Get.find<MealPlanRepository>();
  final _session = Get.find<SessionService>();

  @override
  void initState() {
    super.initState();
    _logsFuture = _loadLogs();
  }

  @override
  void didUpdateWidget(covariant _MealPlanStatsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isSameDay(oldWidget.range.start, widget.range.start) ||
        !_isSameDay(oldWidget.range.end, widget.range.end)) {
      _logsFuture = _loadLogs();
    }
  }

  Future<List<MealPlanItemLogModel>> _loadLogs() async {
    await _controller.loadMealPlans();
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      return const <MealPlanItemLogModel>[];
    }
    if (!UuidUtils.isUuid(userId) || !UuidUtils.isUuid(profileId)) {
      return const <MealPlanItemLogModel>[];
    }
    final logs = await _repository.getItemLogs(
      userId: userId,
      profileId: profileId,
      start: widget.range.start,
      end: widget.range.end,
    );
    await _controller.loadItemLogs(
      start: widget.range.start,
      end: widget.range.end,
      showMessage: false,
    );
    return logs;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MealPlanItemLogModel>>(
      future: _logsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(minHeight: 2),
          );
        }

        return Obx(
          () {
            final plans = _controller.plans.toList();
            final logs = snapshot.data ?? const <MealPlanItemLogModel>[];
            final stats = _MealPlanStats.from(
              plans: plans,
              logs: logs,
              range: widget.range,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Meal plan stats',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                if (stats.totalPlanned == 0)
                  const _EmptyStatsMessage(
                    message: 'No meal plan items found in this date range.',
                  )
                else ...[
                  _HeroTotalCard(
                    icon: Icons.fact_check_outlined,
                    label: 'Meal plan followed',
                    value: '${stats.adherencePercent}%',
                    subtitle:
                        '${stats.followed} followed · ${stats.skipped} skipped · ${stats.missed} missed',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _MacroStatTile(
                        label: 'Planned',
                        value: '${stats.totalPlanned}',
                        icon: Icons.restaurant_menu_rounded,
                      ),
                      _MacroStatTile(
                        label: 'Followed',
                        value: '${stats.followed}',
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      _MacroStatTile(
                        label: 'Skipped',
                        value: '${stats.skipped}',
                        icon: Icons.cancel_outlined,
                      ),
                      _MacroStatTile(
                        label: 'Missed',
                        value: '${stats.missed}',
                        icon: Icons.error_outline_rounded,
                      ),
                      _MacroStatTile(
                        label: 'Pending',
                        value: '${stats.pending}',
                        icon: Icons.schedule_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...stats.details.map(
                    (detail) => _MealPlanDetailStatsTile(detail: detail),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class _MealPlanDetailStatsTile extends StatelessWidget {
  const _MealPlanDetailStatsTile({required this.detail});

  final _MealPlanDetailStats detail;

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
              Icon(Icons.room_service_outlined, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${detail.timeLabel} · ${detail.mealType}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              Text(
                '${detail.followed}/${detail.total} followed',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(detail.description),
          const SizedBox(height: 8),
          Text(
            'Plan: ${detail.planTitle} · ${detail.followed} followed · ${detail.skipped} skipped · ${detail.missed} missed · ${detail.pending} pending',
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

class _BookReadingStatsSection extends StatefulWidget {
  const _BookReadingStatsSection({required this.range});

  final _StatsRange range;

  @override
  State<_BookReadingStatsSection> createState() =>
      _BookReadingStatsSectionState();
}

class _BookReadingStatsSectionState extends State<_BookReadingStatsSection> {
  late Future<_BookReadingStats> _statsFuture;
  final _controller = Get.find<BookReadingController>();
  final _repository = Get.find<BookReadingRepository>();
  final _session = Get.find<SessionService>();

  @override
  void initState() {
    super.initState();
    _statsFuture = _loadStats();
  }

  @override
  void didUpdateWidget(covariant _BookReadingStatsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isSameDay(oldWidget.range.start, widget.range.start) ||
        !_isSameDay(oldWidget.range.end, widget.range.end)) {
      _statsFuture = _loadStats();
    }
  }

  Future<_BookReadingStats> _loadStats() async {
    await _controller.loadBooks();
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      return _BookReadingStats.empty();
    }
    if (!UuidUtils.isUuid(userId) || !UuidUtils.isUuid(profileId)) {
      return _BookReadingStats.empty();
    }
    final logs = await _repository.getLogs(
      userId: userId,
      profileId: profileId,
      start: widget.range.start,
      end: widget.range.end,
    );
    await _controller.loadLogs(
      start: widget.range.start,
      end: widget.range.end,
      showMessage: false,
    );
    return _BookReadingStats.from(
      books: _controller.books,
      logs: logs,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BookReadingStats>(
      future: _statsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(minHeight: 2),
          );
        }

        final stats = snapshot.data ?? _BookReadingStats.empty();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Book reading stats',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            if (stats.bookCount == 0)
              const _EmptyStatsMessage(
                message: 'No books added yet.',
              )
            else ...[
              _HeroTotalCard(
                icon: Icons.menu_book_outlined,
                label: 'Pages read',
                value: '${stats.pagesRead}',
                subtitle:
                    '${stats.finishedBooks} finished · ${stats.activeBooks} active books',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MacroStatTile(
                    label: 'Books',
                    value: '${stats.bookCount}',
                    icon: Icons.library_books_outlined,
                  ),
                  _MacroStatTile(
                    label: 'Finished',
                    value: '${stats.finishedBooks}',
                    icon: Icons.verified_outlined,
                  ),
                  _MacroStatTile(
                    label: 'Active',
                    value: '${stats.activeBooks}',
                    icon: Icons.auto_stories_outlined,
                  ),
                  _MacroStatTile(
                    label: 'Logs',
                    value: '${stats.logCount}',
                    icon: Icons.edit_note_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...stats.books.map(
                (book) => _BookReadingDetailStatsTile(book: book),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _BookReadingDetailStatsTile extends StatelessWidget {
  const _BookReadingDetailStatsTile({required this.book});

  final ReadingBookModel book;

  @override
  Widget build(BuildContext context) {
    return _StatLineTile(
      icon:
          book.isFinished ? Icons.verified_outlined : Icons.menu_book_outlined,
      label: book.title,
      value:
          '${book.currentPage}/${book.totalPages} pages · ${book.progressPercent}%',
    );
  }
}

class _EmptyStatsMessage extends StatelessWidget {
  const _EmptyStatsMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}

enum _RangePreset { today, week, month, year, custom }

class _StatsRange {
  const _StatsRange(this.start, this.end);

  final DateTime start;
  final DateTime end;
}

int _daysInRange(_StatsRange range) {
  final start = DateTime(range.start.year, range.start.month, range.start.day);
  final end = DateTime(range.end.year, range.end.month, range.end.day);
  return end.difference(start).inDays + 1;
}

class _MealPlanStats {
  const _MealPlanStats({
    required this.totalPlanned,
    required this.followed,
    required this.skipped,
    required this.pending,
    required this.missed,
    required this.details,
  });

  final int totalPlanned;
  final int followed;
  final int skipped;
  final int pending;
  final int missed;
  final List<_MealPlanDetailStats> details;

  int get adherencePercent {
    if (totalPlanned == 0) return 0;
    return ((followed / totalPlanned) * 100).round();
  }

  factory _MealPlanStats.from({
    required List<MealPlanModel> plans,
    required List<MealPlanItemLogModel> logs,
    required _StatsRange range,
  }) {
    final logsByKey = {
      for (final log in logs)
        _mealPlanLogKey(log.planId, log.itemId, log.logDate): log,
    };
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    var total = 0;
    var followed = 0;
    var skipped = 0;
    var pending = 0;
    var missed = 0;
    final details = <_MealPlanDetailStats>[];

    for (final plan in plans) {
      final activeDays = _activeDaysForPlan(plan, range);
      if (activeDays.isEmpty) {
        continue;
      }
      for (final item in plan.items) {
        final scheduledDays =
            activeDays.where((day) => item.appliesOn(day)).toList();
        if (scheduledDays.isEmpty) {
          continue;
        }
        var itemFollowed = 0;
        var itemSkipped = 0;
        var itemPending = 0;
        var itemMissed = 0;
        for (final day in scheduledDays) {
          total++;
          final status =
              logsByKey[_mealPlanLogKey(plan.id, item.id, day)]?.status ??
                  'pending';
          if (status == 'followed') {
            followed++;
            itemFollowed++;
          } else if (status == 'skipped') {
            skipped++;
            itemSkipped++;
          } else if (day.isBefore(today)) {
            missed++;
            itemMissed++;
          } else {
            pending++;
            itemPending++;
          }
        }
        details.add(
          _MealPlanDetailStats(
            planTitle: plan.title,
            mealType: item.mealType,
            description: item.description,
            timeLabel:
                '${item.hour.toString().padLeft(2, '0')}:${item.minute.toString().padLeft(2, '0')}',
            total: scheduledDays.length,
            followed: itemFollowed,
            skipped: itemSkipped,
            pending: itemPending,
            missed: itemMissed,
          ),
        );
      }
    }

    details.sort((a, b) => b.followed.compareTo(a.followed));
    return _MealPlanStats(
      totalPlanned: total,
      followed: followed,
      skipped: skipped,
      pending: pending,
      missed: missed,
      details: details,
    );
  }
}

class _MealPlanDetailStats {
  const _MealPlanDetailStats({
    required this.planTitle,
    required this.mealType,
    required this.description,
    required this.timeLabel,
    required this.total,
    required this.followed,
    required this.skipped,
    required this.pending,
    required this.missed,
  });

  final String planTitle;
  final String mealType;
  final String description;
  final String timeLabel;
  final int total;
  final int followed;
  final int skipped;
  final int pending;
  final int missed;
}

class _BookReadingStats {
  const _BookReadingStats({
    required this.books,
    required this.pagesRead,
    required this.logCount,
  });

  final List<ReadingBookModel> books;
  final int pagesRead;
  final int logCount;

  int get bookCount => books.length;

  int get finishedBooks => books.where((book) => book.isFinished).length;

  int get activeBooks => books.where((book) => !book.isFinished).length;

  factory _BookReadingStats.empty() {
    return const _BookReadingStats(
      books: <ReadingBookModel>[],
      pagesRead: 0,
      logCount: 0,
    );
  }

  factory _BookReadingStats.from({
    required Iterable<ReadingBookModel> books,
    required List<ReadingLogModel> logs,
  }) {
    final sortedBooks = books.toList()
      ..sort((a, b) => b.progressPercent.compareTo(a.progressPercent));
    return _BookReadingStats(
      books: sortedBooks,
      pagesRead: logs.fold<int>(
        0,
        (sum, log) => sum + log.pagesRead,
      ),
      logCount: logs.length,
    );
  }
}

List<FoodEntryModel> _entriesForRange(
  Iterable<FoodEntryModel> entries,
  DateTime start,
  DateTime end,
) {
  final inclusiveEnd = end.add(const Duration(days: 1));
  return entries.where((entry) {
    return !entry.createdAt.isBefore(start) &&
        entry.createdAt.isBefore(inclusiveEnd);
  }).toList();
}

Map<String, int> _drinkTotals(List<FoodEntryModel> entries) {
  final totals = <String, int>{};
  for (final entry in entries) {
    final name = (entry.drinkName ?? entry.text ?? 'Drink').trim();
    final label = name.isEmpty ? 'Drink' : name;
    totals[label] = (totals[label] ?? 0) + (entry.drinkAmountMl ?? 0);
  }
  final sorted = totals.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return Map<String, int>.fromEntries(sorted);
}

Map<DateTime, List<FoodEntryModel>> _groupByDay(List<FoodEntryModel> entries) {
  final groups = <DateTime, List<FoodEntryModel>>{};
  for (final entry in entries) {
    final key = DateTime(
      entry.createdAt.year,
      entry.createdAt.month,
      entry.createdAt.day,
    );
    groups.putIfAbsent(key, () => <FoodEntryModel>[]).add(entry);
  }
  final sortedKeys = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return {
    for (final key in sortedKeys) key: groups[key]!,
  };
}

List<DateTime> _activeDaysForPlan(MealPlanModel plan, _StatsRange range) {
  final planStart = DateTime(
    plan.createdAt.year,
    plan.createdAt.month,
    plan.createdAt.day,
  );
  final start = planStart.isAfter(range.start) ? planStart : range.start;
  final days = <DateTime>[];
  var cursor = DateTime(start.year, start.month, start.day);
  final end = DateTime(range.end.year, range.end.month, range.end.day);
  while (!cursor.isAfter(end)) {
    days.add(cursor);
    cursor = cursor.add(const Duration(days: 1));
  }
  return days;
}

String _mealPlanLogKey(String planId, String itemId, DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return '$planId|$itemId|${day.toIso8601String()}';
}

String _amountLabel(int amountMl) {
  if (amountMl >= 1000) {
    return '${(amountMl / 1000).toStringAsFixed(amountMl % 1000 == 0 ? 0 : 1)} L';
  }
  return '$amountMl ml';
}

String _targetStatLabel({
  required int actual,
  required int? target,
  required int multiplier,
  required String unit,
  bool amount = false,
}) {
  final required = target == null ? null : target * multiplier;
  if (amount) {
    final actualLabel = _amountLabel(actual);
    return required == null
        ? actualLabel
        : '$actualLabel / ${_amountLabel(required)}';
  }
  final actualLabel = '$actual $unit';
  return required == null ? actualLabel : '$actualLabel / $required $unit';
}

String _rangeLabel(_StatsRange range) {
  if (_isSameDay(range.start, range.end)) {
    return _dateLabel(range.start);
  }
  return '${_dateLabel(range.start)} to ${_dateLabel(range.end)}';
}

String _dateLabel(DateTime date) {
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
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

IconData _drinkIcon(String name) {
  final lower = name.toLowerCase();
  if (lower.contains('coffee')) {
    return Icons.coffee_outlined;
  }
  if (lower.contains('tea')) {
    return Icons.emoji_food_beverage_outlined;
  }
  if (lower.contains('water')) {
    return Icons.water_drop_outlined;
  }
  if (lower.contains('beer') || lower.contains('alcohol')) {
    return Icons.sports_bar_outlined;
  }
  return Icons.local_drink_outlined;
}

class _MedicineStatsSection extends StatefulWidget {
  const _MedicineStatsSection({required this.range});

  final _StatsRange range;

  @override
  State<_MedicineStatsSection> createState() => _MedicineStatsSectionState();
}

class _MedicineStatsSectionState extends State<_MedicineStatsSection> {
  late Future<List<MedicineIntakeLogModel>> _logsFuture;
  final _controller = Get.find<HealthHubController>();
  final _repository = Get.find<HealthHubRepository>();
  final _session = Get.find<SessionService>();

  @override
  void initState() {
    super.initState();
    _logsFuture = _loadLogs();
  }

  @override
  void didUpdateWidget(covariant _MedicineStatsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isSameDay(oldWidget.range.start, widget.range.start) ||
        !_isSameDay(oldWidget.range.end, widget.range.end)) {
      _logsFuture = _loadLogs();
    }
  }

  Future<List<MedicineIntakeLogModel>> _loadLogs() async {
    await _controller.loadHealthHub();
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      return const <MedicineIntakeLogModel>[];
    }
    if (!UuidUtils.isUuid(userId) || !UuidUtils.isUuid(profileId)) {
      return const <MedicineIntakeLogModel>[];
    }
    return _repository.getIntakeLogs(
      userId: userId,
      profileId: profileId,
      start: widget.range.start,
      end: widget.range.end,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MedicineIntakeLogModel>>(
      future: _logsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(minHeight: 2),
          );
        }

        return Obx(
          () {
            final medicines = _controller.medicines.toList();
            final logs = snapshot.data ?? const <MedicineIntakeLogModel>[];
            final stats = _MedicineStats.from(
              medicines: medicines,
              logs: logs,
              range: widget.range,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Medicine intake stats',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                if (stats.totalScheduled == 0)
                  const _EmptyStatsMessage(
                    message: 'No medicines were scheduled in this date range.',
                  )
                else ...[
                  _HeroTotalCard(
                    icon: Icons.medication_outlined,
                    label: 'Doses taken',
                    value: '${stats.adherencePercent}%',
                    subtitle:
                        '${stats.totalTaken} taken · ${stats.totalMissed} missed of ${stats.totalScheduled} scheduled',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _MacroStatTile(
                        label: 'Scheduled',
                        value: '${stats.totalScheduled}',
                        icon: Icons.event_note_outlined,
                      ),
                      _MacroStatTile(
                        label: 'Taken',
                        value: '${stats.totalTaken}',
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      _MacroStatTile(
                        label: 'Missed',
                        value: '${stats.totalMissed}',
                        icon: Icons.cancel_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...stats.details.map(
                    (detail) => _MedicineDetailStatsTile(detail: detail),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class _MedicineDetailStatsTile extends StatelessWidget {
  const _MedicineDetailStatsTile({required this.detail});

  final _MedicineDetailStats detail;

  @override
  Widget build(BuildContext context) {
    return _StatLineTile(
      icon: Icons.medication_outlined,
      label: '${detail.name} (${detail.form})',
      value: '${detail.taken}/${detail.scheduled} · ${detail.percent}%',
    );
  }
}

class _MedicineStats {
  const _MedicineStats({
    required this.totalScheduled,
    required this.totalTaken,
    required this.details,
  });

  final int totalScheduled;
  final int totalTaken;
  final List<_MedicineDetailStats> details;

  int get totalMissed => totalScheduled - totalTaken;

  int get adherencePercent =>
      totalScheduled == 0 ? 0 : ((totalTaken / totalScheduled) * 100).round();

  factory _MedicineStats.from({
    required List<MedicineReminderModel> medicines,
    required List<MedicineIntakeLogModel> logs,
    required _StatsRange range,
  }) {
    final takenKeys = logs
        .where((log) => log.isTaken)
        .map((log) => _medicineLogKey(log.medicineId, log.doseId, log.logDate))
        .toSet();

    var totalScheduled = 0;
    var totalTaken = 0;
    final details = <_MedicineDetailStats>[];

    for (final medicine in medicines) {
      if (medicine.doses.isEmpty) {
        continue;
      }
      final activeDays = _activeDaysForMedicine(medicine, range);
      if (activeDays.isEmpty) {
        continue;
      }

      var medicineScheduled = 0;
      var medicineTaken = 0;
      for (final dose in medicine.doses) {
        for (final day in activeDays) {
          medicineScheduled++;
          if (takenKeys.contains(_medicineLogKey(medicine.id, dose.id, day))) {
            medicineTaken++;
          }
        }
      }

      totalScheduled += medicineScheduled;
      totalTaken += medicineTaken;
      details.add(
        _MedicineDetailStats(
          name: medicine.name,
          form: medicine.form,
          scheduled: medicineScheduled,
          taken: medicineTaken,
        ),
      );
    }

    details.sort((a, b) => b.taken.compareTo(a.taken));
    return _MedicineStats(
      totalScheduled: totalScheduled,
      totalTaken: totalTaken,
      details: details,
    );
  }
}

class _MedicineDetailStats {
  const _MedicineDetailStats({
    required this.name,
    required this.form,
    required this.scheduled,
    required this.taken,
  });

  final String name;
  final String form;
  final int scheduled;
  final int taken;

  int get percent => scheduled == 0 ? 0 : ((taken / scheduled) * 100).round();
}

List<DateTime> _activeDaysForMedicine(
  MedicineReminderModel medicine,
  _StatsRange range,
) {
  final medicineStart = DateTime(
    medicine.createdAt.year,
    medicine.createdAt.month,
    medicine.createdAt.day,
  );
  final start = medicineStart.isAfter(range.start) ? medicineStart : range.start;

  var end = DateTime(range.end.year, range.end.month, range.end.day);
  final discontinuedAt = medicine.discontinuedAt;
  if (discontinuedAt != null) {
    final discontinuedDay =
        DateTime(discontinuedAt.year, discontinuedAt.month, discontinuedAt.day);
    if (discontinuedDay.isBefore(end)) {
      end = discontinuedDay;
    }
  }
  if (start.isAfter(end)) {
    return const <DateTime>[];
  }

  final days = <DateTime>[];
  var cursor = DateTime(start.year, start.month, start.day);
  while (!cursor.isAfter(end)) {
    days.add(cursor);
    cursor = cursor.add(const Duration(days: 1));
  }
  return days;
}

String _medicineLogKey(String medicineId, String doseId, DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return '$medicineId|$doseId|${day.toIso8601String()}';
}

class _RoutineStatsSection extends StatefulWidget {
  const _RoutineStatsSection({required this.range});

  final _StatsRange range;

  @override
  State<_RoutineStatsSection> createState() => _RoutineStatsSectionState();
}

class _RoutineStatsSectionState extends State<_RoutineStatsSection> {
  late Future<List<RoutineItemLogModel>> _logsFuture;
  final _controller = Get.find<RoutinePlanController>();
  final _repository = Get.find<RoutinePlanRepository>();
  final _session = Get.find<SessionService>();

  @override
  void initState() {
    super.initState();
    _logsFuture = _loadLogs();
  }

  @override
  void didUpdateWidget(covariant _RoutineStatsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isSameDay(oldWidget.range.start, widget.range.start) ||
        !_isSameDay(oldWidget.range.end, widget.range.end)) {
      _logsFuture = _loadLogs();
    }
  }

  Future<List<RoutineItemLogModel>> _loadLogs() async {
    await _controller.loadRoutinePlans();
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty || profileId == null || profileId.isEmpty) {
      return const <RoutineItemLogModel>[];
    }
    if (!UuidUtils.isUuid(userId) || !UuidUtils.isUuid(profileId)) {
      return const <RoutineItemLogModel>[];
    }
    final logs = await _repository.getItemLogs(
      userId: userId,
      profileId: profileId,
      start: widget.range.start,
      end: widget.range.end,
    );
    await _controller.loadItemLogs(
      start: widget.range.start,
      end: widget.range.end,
      showMessage: false,
    );
    return logs;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<RoutineItemLogModel>>(
      future: _logsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(minHeight: 2),
          );
        }

        return Obx(
          () {
            final plans = _controller.plans.toList();
            final logs = snapshot.data ?? const <RoutineItemLogModel>[];
            final stats = _RoutineStats.from(
              plans: plans,
              logs: logs,
              range: widget.range,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Routine plan stats',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                if (stats.totalScheduled == 0)
                  const _EmptyStatsMessage(
                    message: 'No routine activities found in this date range.',
                  )
                else ...[
                  _HeroTotalCard(
                    icon: Icons.event_repeat_rounded,
                    label: 'Routine followed',
                    value: '${stats.adherencePercent}%',
                    subtitle:
                        '${stats.done} done · ${stats.delayed} delayed · ${stats.skipped} skipped · ${stats.missed} missed',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _MacroStatTile(
                        label: 'Scheduled',
                        value: '${stats.totalScheduled}',
                        icon: Icons.event_note_outlined,
                      ),
                      _MacroStatTile(
                        label: 'Done',
                        value: '${stats.done}',
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      _MacroStatTile(
                        label: 'Delayed',
                        value: '${stats.delayed}',
                        icon: Icons.timelapse_rounded,
                      ),
                      _MacroStatTile(
                        label: 'Skipped',
                        value: '${stats.skipped}',
                        icon: Icons.cancel_outlined,
                      ),
                      _MacroStatTile(
                        label: 'Missed',
                        value: '${stats.missed}',
                        icon: Icons.error_outline_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...stats.details.map(
                    (detail) => _RoutineDetailStatsTile(detail: detail),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class _RoutineDetailStatsTile extends StatelessWidget {
  const _RoutineDetailStatsTile({required this.detail});

  final _RoutineDetailStats detail;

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
              Icon(Icons.event_available_outlined, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${detail.timeLabel} · ${detail.title}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              Text(
                '${detail.done}/${detail.total} done',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Plan: ${detail.planTitle} · ${detail.activityType}',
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

class _RoutineStats {
  const _RoutineStats({
    required this.totalScheduled,
    required this.done,
    required this.delayed,
    required this.skipped,
    required this.missed,
    required this.pending,
    required this.details,
  });

  final int totalScheduled;
  final int done;
  final int delayed;
  final int skipped;
  final int missed;
  final int pending;
  final List<_RoutineDetailStats> details;

  int get adherencePercent =>
      totalScheduled == 0 ? 0 : ((done / totalScheduled) * 100).round();

  factory _RoutineStats.from({
    required List<RoutinePlanModel> plans,
    required List<RoutineItemLogModel> logs,
    required _StatsRange range,
  }) {
    final logsByKey = {
      for (final log in logs)
        _routinePlanLogKey(log.planId, log.itemId, log.logDate): log,
    };
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    var totalScheduled = 0;
    var done = 0;
    var delayed = 0;
    var skipped = 0;
    var missed = 0;
    var pending = 0;
    final details = <_RoutineDetailStats>[];

    for (final plan in plans) {
      final activeDays = _activeDaysForRoutine(plan, range);
      if (activeDays.isEmpty) {
        continue;
      }
      for (final item in plan.items) {
        var itemDone = 0;
        var itemDelayed = 0;
        var itemSkipped = 0;
        var itemMissed = 0;
        var itemPending = 0;
        for (final day in activeDays) {
          totalScheduled++;
          final status =
              logsByKey[_routinePlanLogKey(plan.id, item.id, day)]?.status ??
                  'pending';
          if (status == 'done') {
            done++;
            itemDone++;
          } else if (status == 'delayed') {
            delayed++;
            itemDelayed++;
          } else if (status == 'skipped') {
            skipped++;
            itemSkipped++;
          } else if (day.isBefore(today)) {
            missed++;
            itemMissed++;
          } else {
            pending++;
            itemPending++;
          }
        }
        details.add(
          _RoutineDetailStats(
            planTitle: plan.title,
            activityType: item.activityType,
            title: item.title,
            timeLabel:
                '${item.hour.toString().padLeft(2, '0')}:${item.minute.toString().padLeft(2, '0')}',
            total: activeDays.length,
            done: itemDone,
            delayed: itemDelayed,
            skipped: itemSkipped,
            missed: itemMissed,
            pending: itemPending,
          ),
        );
      }
    }

    details.sort((a, b) => b.done.compareTo(a.done));
    return _RoutineStats(
      totalScheduled: totalScheduled,
      done: done,
      delayed: delayed,
      skipped: skipped,
      missed: missed,
      pending: pending,
      details: details,
    );
  }
}

class _RoutineDetailStats {
  const _RoutineDetailStats({
    required this.planTitle,
    required this.activityType,
    required this.title,
    required this.timeLabel,
    required this.total,
    required this.done,
    required this.delayed,
    required this.skipped,
    required this.missed,
    required this.pending,
  });

  final String planTitle;
  final String activityType;
  final String title;
  final String timeLabel;
  final int total;
  final int done;
  final int delayed;
  final int skipped;
  final int missed;
  final int pending;
}

List<DateTime> _activeDaysForRoutine(RoutinePlanModel plan, _StatsRange range) {
  final planStart = DateTime(
    plan.createdAt.year,
    plan.createdAt.month,
    plan.createdAt.day,
  );
  final start = planStart.isAfter(range.start) ? planStart : range.start;
  final end = DateTime(range.end.year, range.end.month, range.end.day);
  if (start.isAfter(end)) {
    return const <DateTime>[];
  }
  final days = <DateTime>[];
  var cursor = DateTime(start.year, start.month, start.day);
  while (!cursor.isAfter(end)) {
    days.add(cursor);
    cursor = cursor.add(const Duration(days: 1));
  }
  return days;
}

String _routinePlanLogKey(String planId, String itemId, DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return '$planId|$itemId|${day.toIso8601String()}';
}

/// How often the day's meals came out healthy, balanced, heavier, etc.
/// across the selected range, taken from the health label on each saved
/// Day Insight — one label per day.
class _MealQualityStatsSection extends StatefulWidget {
  const _MealQualityStatsSection({required this.range});

  final _StatsRange range;

  @override
  State<_MealQualityStatsSection> createState() =>
      _MealQualityStatsSectionState();
}

class _MealQualityStatsSectionState extends State<_MealQualityStatsSection> {
  late Future<Map<DateTime, String>> _labelsFuture;
  final _repository = Get.find<AIRepository>();
  final _session = Get.find<SessionService>();

  @override
  void initState() {
    super.initState();
    _labelsFuture = _loadLabels();
  }

  @override
  void didUpdateWidget(covariant _MealQualityStatsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isSameDay(oldWidget.range.start, widget.range.start) ||
        !_isSameDay(oldWidget.range.end, widget.range.end)) {
      _labelsFuture = _loadLabels();
    }
  }

  Future<Map<DateTime, String>> _loadLabels() async {
    final userId = _session.userId.value;
    final profileId = _session.activeProfileId.value;
    if (userId.isEmpty ||
        profileId == null ||
        profileId.isEmpty ||
        !UuidUtils.isUuid(userId) ||
        !UuidUtils.isUuid(profileId)) {
      return const <DateTime, String>{};
    }
    return _repository.fetchDailyHealthLabels(
      userId: userId,
      profileId: profileId,
      start: widget.range.start,
      end: widget.range.end,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<DateTime, String>>(
      future: _labelsFuture,
      builder: (context, snapshot) {
        final labels = snapshot.data ?? const <DateTime, String>{};
        final buckets = _bucketLabels(labels);
        final total = buckets.values.fold<int>(0, (sum, value) => sum + value);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Meal quality by day',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'How each day was rated in your Day Insights.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 10),
            if (snapshot.connectionState == ConnectionState.waiting)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (total == 0)
              const _EmptyStatsMessage(
                message:
                    'No Day Insights saved in this date range yet. Open a day and tap Day Insights to start building this chart.',
              )
            else
              _MealQualityChart(buckets: buckets, total: total),
          ],
        );
      },
    );
  }
}

/// Fixed display order so the chart reads best-to-worst consistently.
const _mealQualityBuckets = <String>[
  'Looks healthy',
  'Balanced',
  'Light',
  'Heavier',
  'Unhealthy',
];

Map<String, int> _bucketLabels(Map<DateTime, String> labels) {
  final counts = <String, int>{for (final key in _mealQualityBuckets) key: 0};
  for (final raw in labels.values) {
    counts[_normalizeQualityLabel(raw)] =
        (counts[_normalizeQualityLabel(raw)] ?? 0) + 1;
  }
  return counts;
}

/// The AI writes free-form labels ("Heavier meal", "Looks healthy"), so
/// they are folded into the fixed buckets the chart shows.
String _normalizeQualityLabel(String raw) {
  final label = raw.toLowerCase();
  if (label.contains('unhealthy')) {
    return 'Unhealthy';
  }
  if (label.contains('heavier') || label.contains('heavy')) {
    return 'Heavier';
  }
  if (label.contains('light')) {
    return 'Light';
  }
  if (label.contains('balanced') || label.contains('mixed')) {
    return 'Balanced';
  }
  return 'Looks healthy';
}

Color _mealQualityColor(String bucket) {
  switch (bucket) {
    case 'Unhealthy':
      return const Color(0xFFB2442E);
    case 'Heavier':
      return const Color(0xFFCC7A29);
    case 'Light':
      return const Color(0xFF7C9BB5);
    case 'Balanced':
      return const Color(0xFF8F9D72);
    default:
      return const Color(0xFF3D5308);
  }
}

class _MealQualityChart extends StatelessWidget {
  const _MealQualityChart({required this.buckets, required this.total});

  final Map<String, int> buckets;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final maxCount = buckets.values.fold<int>(
      0,
      (max, value) => value > max ? value : max,
    );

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
          Text(
            '$total ${total == 1 ? 'day' : 'days'} rated',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          for (final bucket in _mealQualityBuckets)
            _MealQualityBar(
              label: bucket,
              count: buckets[bucket] ?? 0,
              maxCount: maxCount,
              total: total,
              color: _mealQualityColor(bucket),
            ),
        ],
      ),
    );
  }
}

class _MealQualityBar extends StatelessWidget {
  const _MealQualityBar({
    required this.label,
    required this.count,
    required this.maxCount,
    required this.total,
    required this.color,
  });

  final String label;
  final int count;
  final int maxCount;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fraction = maxCount == 0 ? 0.0 : count / maxCount;
    final percent = total == 0 ? 0 : ((count / total) * 100).round();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              Text(
                '$count ${count == 1 ? 'day' : 'days'} · $percent%',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 10,
              backgroundColor: colors.surface.withValues(alpha: 0.85),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
