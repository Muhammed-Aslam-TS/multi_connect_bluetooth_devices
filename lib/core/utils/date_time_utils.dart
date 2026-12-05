/// Date/time formatting helpers without extra external dependencies.
abstract final class DateTimeUtils {
  static String formatRelative(DateTime? dateTime) {
    if (dateTime == null) return 'Never connected';
    final diff = DateTime.now().difference(dateTime);
    if (diff.inSeconds < 45) return 'Just now';
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return '$m ${m == 1 ? 'min' : 'mins'} ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return '$h ${h == 1 ? 'hr' : 'hrs'} ago';
    }
    if (diff.inDays < 7) {
      final d = diff.inDays;
      return '$d ${d == 1 ? 'day' : 'days'} ago';
    }
    final month = _months[dateTime.month - 1];
    return '$month ${dateTime.day}, ${dateTime.year}';
  }

  static const List<String> _months = [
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
}
