import '../../data/models/food_entry_model.dart';

enum MealTimingIssueType { lateNight, lateFirstMeal, longGap }

/// One specific timing pattern worth flagging for the day, written like a
/// nutritionist would explain it — what happened, and why it matters.
class MealTimingIssue {
  const MealTimingIssue({
    required this.type,
    required this.headline,
    required this.detail,
    required this.advice,
  });

  final MealTimingIssueType type;
  final String headline;
  final String detail;
  final String advice;
}

class MealTimingReport {
  const MealTimingReport({
    required this.issues,
    required this.overallSummary,
  });

  final List<MealTimingIssue> issues;
  final String overallSummary;

  bool get hasIssues => issues.isNotEmpty;
}

/// Rule-based (not AI) meal-timing review of a day's food logs — deliberately
/// static logic so it's instant and always available, the same reasoning
/// used for the macro breakdown. Only looks at food entries; drinks aren't
/// meals and don't factor into gap/lateness checks.
class MealTimingAnalyzer {
  const MealTimingAnalyzer._();

  /// A meal logged in this window is treated as "close to typical sleep
  /// time" — deliberately wide (11pm–5am) since exact bedtime varies by
  /// person and the app doesn't currently know a user's actual sleep
  /// schedule.
  static const _lateNightStartHour = 23;
  static const _lateNightEndHour = 5;

  /// First meal at/after this hour is flagged as a late start to the day.
  static const _lateFirstMealHour = 11;

  /// A gap this long or longer between two meals is flagged.
  static const _longGapHours = 5;

  static MealTimingReport analyze(List<FoodEntryModel> entries) {
    final meals = entries.where((entry) => !entry.isDrink).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    if (meals.isEmpty) {
      return const MealTimingReport(
        issues: [],
        overallSummary: 'No meals logged yet today to review timing.',
      );
    }

    final issues = <MealTimingIssue>[];

    final lateNightMeal = meals.firstWhere(
      (meal) => _isLateNight(meal.createdAt.hour),
      orElse: () => meals.first,
    );
    if (_isLateNight(lateNightMeal.createdAt.hour)) {
      issues.add(
        MealTimingIssue(
          type: MealTimingIssueType.lateNight,
          headline: 'Late-night meal at ${_timeLabel(lateNightMeal.createdAt)}',
          detail:
              '"${_labelFor(lateNightMeal)}" was logged at '
              '${_timeLabel(lateNightMeal.createdAt)}, close to typical sleep hours.',
          advice:
              'Eating this close to bedtime gives your body less time to '
              'digest before you sleep, which can affect sleep quality and '
              'means that food is processed overnight instead of being '
              'used for active energy. Where you can, try to finish eating '
              'at least 2–3 hours before bed.',
        ),
      );
    }

    final firstMeal = meals.first;
    if (firstMeal.createdAt.hour >= _lateFirstMealHour &&
        !_isLateNight(firstMeal.createdAt.hour)) {
      issues.add(
        MealTimingIssue(
          type: MealTimingIssueType.lateFirstMeal,
          headline: 'First meal was late today',
          detail:
              'Your first meal, "${_labelFor(firstMeal)}", was logged at '
              '${_timeLabel(firstMeal.createdAt)}.',
          advice:
              'Going many hours after waking without eating can leave you '
              'low on energy and more likely to overeat later in the day. '
              'Eating something within an hour or two of waking helps keep '
              'your metabolism and energy steady through the morning.',
        ),
      );
    }

    for (var i = 1; i < meals.length; i++) {
      final gap = meals[i].createdAt.difference(meals[i - 1].createdAt);
      if (gap.inHours >= _longGapHours) {
        issues.add(
          MealTimingIssue(
            type: MealTimingIssueType.longGap,
            headline: '${gap.inHours}-hour gap between meals',
            detail:
                'There was a ${gap.inHours}-hour gap between '
                '"${_labelFor(meals[i - 1])}" (${_timeLabel(meals[i - 1].createdAt)}) '
                'and "${_labelFor(meals[i])}" (${_timeLabel(meals[i].createdAt)}).',
            advice:
                'Long gaps between meals can let blood sugar dip, leading '
                'to low energy, irritability, and a higher chance of '
                'overeating at the next meal. A small balanced snack '
                'partway through a long gap can help keep things steady.',
          ),
        );
      }
    }

    final overallSummary = issues.isEmpty
        ? 'Your meals today are well spaced with no unusual timing '
            'patterns — a consistent eating rhythm like this supports '
            'steady energy, digestion, and sleep quality.'
        : issues.length == 1
            ? 'One timing pattern today is worth a look.'
            : '${issues.length} timing patterns today are worth a look.';

    return MealTimingReport(issues: issues, overallSummary: overallSummary);
  }

  static bool _isLateNight(int hour) =>
      hour >= _lateNightStartHour || hour < _lateNightEndHour;

  static String _labelFor(FoodEntryModel entry) =>
      entry.displayText.isEmpty ? 'Food log' : entry.displayText;

  static String _timeLabel(DateTime time) {
    final hour24 = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$hour12:$minute $period';
  }
}
