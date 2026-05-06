import '../../../data/models/step_entry_model.dart';

enum StepsRange { daily, weekly, monthly, yearly }

class StepChartPoint {
  const StepChartPoint({
    required this.label,
    required this.value,
    required this.anchorDate,
  });

  final String label;
  final int value;
  final DateTime anchorDate;
}

class StepsAnalytics {
  const StepsAnalytics._();

  static List<StepChartPoint> buildChartPoints({
    required List<StepEntryModel> history,
    required StepsRange range,
  }) {
    switch (range) {
      case StepsRange.daily:
        return _buildDailyPoints(history);
      case StepsRange.weekly:
        return _buildWeeklyPoints(history);
      case StepsRange.monthly:
        return _buildMonthlyPoints(history);
      case StepsRange.yearly:
        return _buildYearlyPoints(history);
    }
  }

  static String chartTitle(StepsRange range) {
    switch (range) {
      case StepsRange.daily:
        return 'Daily comparison';
      case StepsRange.weekly:
        return 'Weekly comparison';
      case StepsRange.monthly:
        return 'Monthly comparison';
      case StepsRange.yearly:
        return 'Yearly comparison';
    }
  }

  static String periodSummaryLabel(StepsRange range) {
    switch (range) {
      case StepsRange.daily:
        return 'Last 7 days';
      case StepsRange.weekly:
        return 'Last 8 weeks';
      case StepsRange.monthly:
        return 'Last 12 months';
      case StepsRange.yearly:
        return 'Year by year';
    }
  }

  static String rangeNoun(StepsRange range) {
    switch (range) {
      case StepsRange.daily:
        return 'day';
      case StepsRange.weekly:
        return 'week';
      case StepsRange.monthly:
        return 'month';
      case StepsRange.yearly:
        return 'year';
    }
  }

  static String rangeLabel(StepsRange range) {
    switch (range) {
      case StepsRange.daily:
        return 'Daily';
      case StepsRange.weekly:
        return 'Weekly';
      case StepsRange.monthly:
        return 'Monthly';
      case StepsRange.yearly:
        return 'Yearly';
    }
  }

  static List<StepChartPoint> _buildDailyPoints(List<StepEntryModel> history) {
    final sorted = history.toList()..sort((a, b) => a.date.compareTo(b.date));
    final recent = sorted.length <= 7 ? sorted : sorted.sublist(sorted.length - 7);
    return recent
        .map(
          (entry) => StepChartPoint(
            label: _weekdayShort(entry.date.weekday),
            value: entry.steps,
            anchorDate: entry.date,
          ),
        )
        .toList();
  }

  static List<StepChartPoint> _buildWeeklyPoints(List<StepEntryModel> history) {
    final buckets = <DateTime, int>{};
    for (final entry in history) {
      final weekStart = _startOfWeek(entry.date);
      buckets.update(weekStart, (value) => value + entry.steps,
          ifAbsent: () => entry.steps);
    }

    final sortedKeys = buckets.keys.toList()..sort();
    final recentKeys =
        sortedKeys.length <= 8 ? sortedKeys : sortedKeys.sublist(sortedKeys.length - 8);
    return recentKeys
        .map(
          (key) => StepChartPoint(
            label: '${key.day}/${key.month}',
            value: buckets[key] ?? 0,
            anchorDate: key,
          ),
        )
        .toList();
  }

  static List<StepChartPoint> _buildMonthlyPoints(List<StepEntryModel> history) {
    final buckets = <DateTime, int>{};
    for (final entry in history) {
      final monthStart = DateTime(entry.date.year, entry.date.month);
      buckets.update(monthStart, (value) => value + entry.steps,
          ifAbsent: () => entry.steps);
    }

    final sortedKeys = buckets.keys.toList()..sort();
    final recentKeys = sortedKeys.length <= 12
        ? sortedKeys
        : sortedKeys.sublist(sortedKeys.length - 12);
    return recentKeys
        .map(
          (key) => StepChartPoint(
            label: _monthShort(key.month),
            value: buckets[key] ?? 0,
            anchorDate: key,
          ),
        )
        .toList();
  }

  static List<StepChartPoint> _buildYearlyPoints(List<StepEntryModel> history) {
    final buckets = <DateTime, int>{};
    for (final entry in history) {
      final yearStart = DateTime(entry.date.year);
      buckets.update(yearStart, (value) => value + entry.steps,
          ifAbsent: () => entry.steps);
    }

    final sortedKeys = buckets.keys.toList()..sort();
    final recentKeys =
        sortedKeys.length <= 5 ? sortedKeys : sortedKeys.sublist(sortedKeys.length - 5);
    return recentKeys
        .map(
          (key) => StepChartPoint(
            label: '${key.year}',
            value: buckets[key] ?? 0,
            anchorDate: key,
          ),
        )
        .toList();
  }

  static DateTime _startOfWeek(DateTime value) {
    final day = DateTime(value.year, value.month, value.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  static String _weekdayShort(int weekday) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return labels[weekday - 1];
  }

  static String _monthShort(int month) {
    const labels = [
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
    return labels[month - 1];
  }
}
