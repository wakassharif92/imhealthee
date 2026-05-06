class AppDateUtils {
  const AppDateUtils._();

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _months = [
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

  static String shortDate(DateTime value) {
    return '${value.year}-${_two(value.month)}-${_two(value.day)}';
  }

  static String dayDateLabel(DateTime value) {
    final weekday = _weekdays[value.weekday - 1];
    final month = _months[value.month - 1];
    return '$weekday, ${value.day} $month';
  }

  static String shortTime(DateTime value) {
    return '${_two(value.hour)}:${_two(value.minute)}';
  }

  static String foodLogPeriodLabel(DateTime value) {
    final hour = value.hour;
    if (hour >= 5 && hour < 12) {
      return 'Morning';
    }
    if (hour >= 12 && hour < 20) {
      return 'Evening';
    }
    return 'Night';
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}
