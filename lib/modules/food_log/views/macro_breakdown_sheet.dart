import 'package:flutter/material.dart';

import '../../../core/constants/macro_education.dart';
import '../../../data/models/food_entry_model.dart';

/// Opens the macro breakdown bottom sheet for [macro]. [entriesLoader] lets
/// callers with entries already in memory (today's food log, an open Day
/// Insight sheet) resolve instantly, while History cards can pass a loader
/// that fetches a past day's entries on demand.
Future<void> showMacroBreakdownSheet({
  required BuildContext context,
  required MacroType macro,
  required int targetValue,
  required Future<List<FoodEntryModel>> Function() entriesLoader,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MacroBreakdownSheet(
      macro: macro,
      targetValue: targetValue,
      entriesLoader: entriesLoader,
    ),
  );
}

int _macroValue(MacroType macro, FoodEntryModel entry) {
  switch (macro) {
    case MacroType.calories:
      return entry.estimatedCaloriesKcal ?? 0;
    case MacroType.protein:
      return entry.estimatedProteinGrams ?? 0;
    case MacroType.carbs:
      return entry.estimatedCarbsGrams ?? 0;
    case MacroType.fat:
      return entry.estimatedFatGrams ?? 0;
  }
}

IconData _macroIcon(MacroType macro) {
  switch (macro) {
    case MacroType.calories:
      return Icons.local_fire_department_outlined;
    case MacroType.protein:
      return Icons.fitness_center_rounded;
    case MacroType.carbs:
      return Icons.grain_rounded;
    case MacroType.fat:
      return Icons.opacity_rounded;
  }
}

class _MacroBreakdownSheet extends StatelessWidget {
  const _MacroBreakdownSheet({
    required this.macro,
    required this.targetValue,
    required this.entriesLoader,
  });

  final MacroType macro;
  final int targetValue;
  final Future<List<FoodEntryModel>> Function() entriesLoader;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: 0.85,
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
                const SizedBox(height: 18),
                Row(
                  children: [
                    Icon(_macroIcon(macro), color: colors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        macro.label,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<List<FoodEntryModel>>(
                    future: entriesLoader(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Text('${snapshot.error}'),
                        );
                      }

                      final entries = snapshot.data ?? const <FoodEntryModel>[];
                      final contributions = entries
                          .map(
                            (entry) => (entry: entry, value: _macroValue(macro, entry)),
                          )
                          .where((item) => item.value > 0)
                          .toList()
                        ..sort((a, b) => b.value.compareTo(a.value));
                      final actualValue = contributions.fold<int>(
                        0,
                        (sum, item) => sum + item.value,
                      );
                      final pendingCount = entries.where((entry) {
                        if (entry.hasAiNutrition) return false;
                        // Hydration-tagged drinks (plain water) never get
                        // nutrition calculated — they're not "pending".
                        if (entry.isDrink &&
                            entry.drinkTags.contains('hydration')) {
                          return false;
                        }
                        return true;
                      }).length;
                      final assessment = MacroAssessment.forMacro(
                        macro,
                        actual: actualValue,
                        target: targetValue,
                      );
                      final education = MacroEducation.content[macro]!;

                      return ListView(
                        physics: const BouncingScrollPhysics(),
                        children: [
                          _AssessmentCard(
                            macro: macro,
                            actual: actualValue,
                            target: targetValue,
                            assessment: assessment,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'From today\'s logs',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 10),
                          if (contributions.isEmpty)
                            _InfoCard(
                              text: pendingCount > 0
                                  ? 'No ${macro.label.toLowerCase()} calculated yet — '
                                      'tap "Calculate nutrition" on the food log to see '
                                      'a per-meal breakdown.'
                                  : 'No logs contributed ${macro.label.toLowerCase()} '
                                      'today.',
                            )
                          else
                            ...contributions.map(
                              (item) => _MealContributionTile(
                                label: item.entry.displayText.isEmpty
                                    ? (item.entry.isDrink ? 'Drink log' : 'Food log')
                                    : item.entry.displayText,
                                value: item.value,
                                unit: macro.unit,
                              ),
                            ),
                          if (pendingCount > 0 && contributions.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '$pendingCount more log(s) haven\'t been analyzed '
                                'yet — their ${macro.label} contribution isn\'t '
                                'counted above.',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                              ),
                            ),
                          const SizedBox(height: 18),
                          Text(
                            'About ${macro.label.toLowerCase()}',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 10),
                          _EducationCard(
                            icon: Icons.info_outline_rounded,
                            title: 'What it does in your body',
                            text: education.bodyRole,
                          ),
                          _EducationCard(
                            icon: Icons.check_circle_outline_rounded,
                            title: 'Benefit of getting enough',
                            text: education.benefitOfAdequate,
                          ),
                          _EducationCard(
                            icon: Icons.warning_amber_rounded,
                            title: 'If you regularly have too much',
                            text: education.excessRisk,
                          ),
                          _EducationCard(
                            icon: Icons.error_outline_rounded,
                            title: 'If you regularly have too little',
                            text: education.deficiencyRisk,
                          ),
                        ],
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
  }
}

class _AssessmentCard extends StatelessWidget {
  const _AssessmentCard({
    required this.macro,
    required this.actual,
    required this.target,
    required this.assessment,
  });

  final MacroType macro;
  final int actual;
  final int target;
  final MacroAssessment assessment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final levelColor = switch (assessment.level) {
      MacroLevel.high => colors.error,
      MacroLevel.low => const Color(0xFFB98900),
      MacroLevel.onTrack => colors.primary,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: levelColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: levelColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$actual${macro.unit} of $target${macro.unit}',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: levelColor,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            assessment.summary,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.tips_and_updates_outlined, color: levelColor, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  assessment.suggestion,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.35,
                      ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MealContributionTile extends StatelessWidget {
  const _MealContributionTile({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final int value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Text(
            '$value$unit',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _EducationCard extends StatelessWidget {
  const _EducationCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.primary, size: 20),
          const SizedBox(width: 12),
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
                  text,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.4,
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.text});

  final String text;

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
      child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
