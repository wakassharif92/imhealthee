import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/macro_education.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/meal_timing_section.dart';
import '../../../data/models/analysis_model.dart';
import '../../food_log/controllers/food_controller.dart';
import '../../food_log/views/macro_breakdown_sheet.dart';

class AISummaryView extends StatelessWidget {
  const AISummaryView({Key? key, required this.analysis}) : super(key: key);

  final AnalysisModel analysis;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final details = analysis.details;
    final isDailySummary = analysis.sourceType == 'daily_summary';
    final isDietReview = analysis.sourceType == AppConstants.analysisDietReview;
    // Both of these carry the entire insight in one narrative field, so
    // they get the same prominent, already-expanded treatment.
    final isNarrativeInsight = isDailySummary || isDietReview;
    final healthLabel = details?.healthLabel.trim() ?? '';
    final badgeColor = _healthBadgeColor(healthLabel);

    return Container(
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3D5308),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        analysis.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppDateUtils.dayDateLabel(analysis.createdAt),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
                if (healthLabel.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  _HealthBadge(
                    label: healthLabel,
                    color: badgeColor,
                  ),
                ],
              ],
            ),
            if (analysis.contextSummary.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: isDailySummary
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Logs for this day',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            analysis.contextSummary,
                            style:
                                Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      height: 1.35,
                                    ),
                          ),
                        ],
                      )
                    : Text(
                        analysis.contextSummary,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              height: 1.35,
                            ),
                      ),
              ),
            ],
            // For a daily summary the whole insight now lives in
            // healthyOrNotReason, and analysis.result is only a one-line
            // echo of it — showing both would just read as a duplicate.
            if (!isNarrativeInsight) ...[
              const SizedBox(height: 14),
              Text(
                analysis.result,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      height: 1.45,
                    ),
              ),
            ],
            if (details != null && isNarrativeInsight) ...[
              // Kept expanded and in the same order as the Day Insights
              // sheet: a saved insight has to stand on its own here, since
              // this is the screen someone shows their doctor.
              const SizedBox(height: 14),
              _DetailBlock(
                icon: Icons.favorite_border_rounded,
                title: isDietReview ? 'Diet review' : 'Whole Day Insight',
                value: details.healthyOrNotReason.trim().isEmpty
                    ? 'No day review available yet.'
                    : details.healthyOrNotReason,
              ),
              if (isDailySummary)
                _DailyTimingForDate(relatedDate: analysis.relatedDate),
              if (details.nutritionTargets != null &&
                  details.nutritionActuals != null)
                _NutritionBreakdown(
                  targets: details.nutritionTargets!,
                  actuals: details.nutritionActuals!,
                  // A diet review's actuals span the whole window, so a
                  // per-day drill-down would not match these numbers.
                  relatedDate: isDietReview ? null : analysis.relatedDate,
                  title: isDietReview
                      ? 'Totals for this period vs period target'
                      : 'Required vs actual',
                  targetMultiplier:
                      isDietReview ? _dayCountFor(details.nutritionActuals) : 1,
                ),
            ],
            if (details != null && !isNarrativeInsight) ...[
              const SizedBox(height: 12),
              Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: Colors.transparent,
                ),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  title: Text(
                    'Full insight details',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  children: [
                    _DetailBlock(
                      icon: Icons.favorite_border_rounded,
                      title: 'Healthy or not',
                      value: details.healthyOrNotReason,
                    ),
                    if (details.estimatedCalories.isNotEmpty)
                      _DetailBlock(
                        icon: Icons.local_fire_department_outlined,
                        title: 'Estimated calories',
                        value: details.estimatedCalories,
                      ),
                    if (details.estimatedProtein.isNotEmpty)
                      _DetailBlock(
                        icon: Icons.fitness_center_rounded,
                        title: 'Estimated protein',
                        value: details.estimatedProtein,
                      ),
                    if (details.estimatedCarbs.isNotEmpty)
                      _DetailBlock(
                        icon: Icons.grain_rounded,
                        title: 'Estimated carbs',
                        value: details.estimatedCarbs,
                      ),
                    if (details.estimatedFat.isNotEmpty)
                      _DetailBlock(
                        icon: Icons.opacity_rounded,
                        title: 'Estimated fat',
                        value: details.estimatedFat,
                      ),
                    if (details.suggestion.isNotEmpty)
                      _DetailBlock(
                        icon: Icons.tips_and_updates_outlined,
                        title: 'Suggestion',
                        value: details.suggestion,
                      ),
                    if (details.nutritionTargets != null &&
                        details.nutritionActuals != null)
                      _NutritionBreakdown(
                        targets: details.nutritionTargets!,
                        actuals: details.nutritionActuals!,
                        relatedDate: analysis.relatedDate,
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              '${AppDateUtils.shortDate(analysis.createdAt)} · ${AppDateUtils.shortTime(analysis.createdAt)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Rebuilds the meal-timing read-out for a saved daily insight from the
/// logs of that day, so history shows the same timing picture the Day
/// Insights sheet did. Renders nothing when those logs are not loaded (an
/// older day, or a profile whose logs are not in memory).
class _DailyTimingForDate extends StatelessWidget {
  const _DailyTimingForDate({required this.relatedDate});

  final DateTime? relatedDate;

  @override
  Widget build(BuildContext context) {
    final date = relatedDate;
    if (date == null || !Get.isRegistered<FoodController>()) {
      return const SizedBox.shrink();
    }

    final entries = Get.find<FoodController>()
        .foodList
        .where(
          (entry) =>
              entry.createdAt.year == date.year &&
              entry.createdAt.month == date.month &&
              entry.createdAt.day == date.day,
        )
        .toList();

    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MealTimingSection(entries: entries),
    );
  }
}

class _DetailBlock extends StatelessWidget {
  const _DetailBlock({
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
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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

class _HealthBadge extends StatelessWidget {
  const _HealthBadge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 132),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
      ),
    );
  }
}

/// How many days a diet review covered, carried alongside its actuals.
/// Falls back to 1 so an older insight saved before this existed still
/// renders sensibly rather than showing a wrong target.
int _dayCountFor(Map<String, dynamic>? actuals) {
  final raw = actuals?['day_count'];
  if (raw is num && raw >= 1) {
    return raw.round();
  }
  return 1;
}

Color _healthBadgeColor(String healthLabel) {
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

class _NutritionBreakdown extends StatelessWidget {
  const _NutritionBreakdown({
    required this.targets,
    required this.actuals,
    this.relatedDate,
    this.title = 'Required vs actual',
    this.targetMultiplier = 1,
  });

  final Map<String, dynamic> targets;
  final Map<String, dynamic> actuals;
  final DateTime? relatedDate;
  final String title;

  /// Scales the target side so a multi-day total is compared against the
  /// target for that many days, not against a single day's target.
  final int targetMultiplier;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final mealCount = _number(actuals['meal_count']);
    final drinkCount = _number(actuals['drink_count']);
    final date = relatedDate;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.monitor_heart_outlined, color: colors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                if (date == null) ...[
                  Text(
                    _line('Calories', 'kcal', 'calories_kcal'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    _line('Protein', 'g', 'protein_g'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    _line('Carbs', 'g', 'carbs_g'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    _line('Fat', 'g', 'fat_g'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ] else ...[
                  _HistoryMacroLine(
                    label: _line('Calories', 'kcal', 'calories_kcal'),
                    macro: MacroType.calories,
                    target: _number(targets['calories_kcal']),
                    date: date,
                  ),
                  _HistoryMacroLine(
                    label: _line('Protein', 'g', 'protein_g'),
                    macro: MacroType.protein,
                    target: _number(targets['protein_g']),
                    date: date,
                  ),
                  _HistoryMacroLine(
                    label: _line('Carbs', 'g', 'carbs_g'),
                    macro: MacroType.carbs,
                    target: _number(targets['carbs_g']),
                    date: date,
                  ),
                  _HistoryMacroLine(
                    label: _line('Fat', 'g', 'fat_g'),
                    macro: MacroType.fat,
                    target: _number(targets['fat_g']),
                    date: date,
                  ),
                ],
                Text(
                  _line('Water', 'ml', 'water_ml'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  'Meals logged: $mealCount. Drinks logged: $drinkCount.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _line(String label, String unit, String key) {
    final target = _number(targets[key]) * targetMultiplier;
    return '$label: ${_number(actuals[key])} / $target $unit';
  }

  static int _number(dynamic value) {
    if (value is num) {
      return value.round();
    }
    return int.tryParse('$value') ?? 0;
  }
}

class _HistoryMacroLine extends StatelessWidget {
  const _HistoryMacroLine({
    required this.label,
    required this.macro,
    required this.target,
    required this.date,
  });

  final String label;
  final MacroType macro;
  final int target;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => showMacroBreakdownSheet(
        context: context,
        macro: macro,
        targetValue: target,
        entriesLoader: () async {
          final foodList = Get.find<FoodController>().foodList;
          return foodList
              .where(
                (entry) =>
                    entry.createdAt.year == date.year &&
                    entry.createdAt.month == date.month &&
                    entry.createdAt.day == date.day,
              )
              .toList();
        },
      ),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: colors.primary.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}
