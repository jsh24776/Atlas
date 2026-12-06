/// Formats a schedule date for compact success and conflict messages.
String formatScheduleDate(DateTime date) =>
    '${_monthName(date.month)} ${date.day}';

String formatScheduleDateRange(DateTime first, DateTime last) {
  final start = DateTime(first.year, first.month, first.day);
  final end = DateTime(last.year, last.month, last.day);
  if (start == end) return formatScheduleDate(first);
  final startLabel = first.year == last.year
      ? formatScheduleDate(first)
      : '${formatScheduleDate(first)}, ${first.year}';
  final endLabel = first.year == last.year
      ? formatScheduleDate(last)
      : '${formatScheduleDate(last)}, ${last.year}';
  return '$startLabel - $endLabel';
}

/// Only upcoming, scheduled sessions reserve a coach's time slot.
bool scheduleStatusBlocksTime({required String status, String? appStatus}) {
  final normalized = (appStatus ?? status).toLowerCase();
  return normalized == 'scheduled' ||
      normalized == 'pending' ||
      normalized == 'inprogress';
}

String formatScheduleTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

String _monthName(int month) => const [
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
    ][month - 1];
