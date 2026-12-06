enum BulkScheduleMode { weeklyPattern, restDays }

List<DateTime> generateBulkScheduleDates({
  required DateTime startDate,
  required String startTime,
  required int count,
  required BulkScheduleMode mode,
  Set<int> trainingDays = const {1, 3, 5},
  Set<int> daysOff = const {DateTime.saturday, DateTime.sunday},
  DateTime? now,
}) {
  if (count < 1) {
    throw ArgumentError.value(count, 'count', 'Choose at least one session.');
  }
  final timeParts = startTime.split(':');
  final hour = timeParts.length == 2 ? int.tryParse(timeParts[0]) : null;
  final minute = timeParts.length == 2 ? int.tryParse(timeParts[1]) : null;
  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    throw ArgumentError.value(startTime, 'startTime', 'Choose a valid time.');
  }
  final selectedWeekdays =
      mode == BulkScheduleMode.weeklyPattern ? trainingDays : null;
  if (selectedWeekdays != null &&
      (selectedWeekdays.isEmpty ||
          selectedWeekdays
              .any((day) => day < DateTime.monday || day > DateTime.sunday))) {
    throw ArgumentError.value(
      trainingDays,
      'trainingDays',
      'Choose at least one valid training day.',
    );
  }
  if (mode == BulkScheduleMode.restDays &&
      daysOff.any((day) => day < DateTime.monday || day > DateTime.sunday)) {
    throw ArgumentError.value(daysOff, 'daysOff', 'Choose valid rest days.');
  }

  final results = <DateTime>[];
  final currentDate = now ?? DateTime.now();
  var day = DateTime(startDate.year, startDate.month, startDate.day);
  for (var daysChecked = 0;
      results.length < count && daysChecked < 3660;
      daysChecked++, day = day.add(const Duration(days: 1))) {
    final trainsOnDay = mode == BulkScheduleMode.weeklyPattern
        ? trainingDays.contains(day.weekday)
        : !daysOff.contains(day.weekday);
    if (!trainsOnDay) continue;

    final sessionDate = DateTime(day.year, day.month, day.day, hour, minute);
    if (sessionDate.isBefore(currentDate)) {
      throw ArgumentError.value(
        sessionDate,
        'startDate',
        'Sessions cannot be scheduled in the past.',
      );
    }
    results.add(sessionDate);
  }
  if (results.length != count) {
    throw StateError('Could not generate all requested session dates.');
  }
  return results;
}

DateTime sessionStartAt(DateTime date, String startTime) {
  final parts = startTime.split(':');
  final hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
  final minute = parts.length == 2 ? int.tryParse(parts[1]) : null;
  if (hour == null || minute == null) {
    throw ArgumentError.value(startTime, 'startTime', 'Choose a valid time.');
  }
  return DateTime(date.year, date.month, date.day, hour, minute);
}

bool scheduleTimesOverlap({
  required DateTime startAt,
  required int durationMinutes,
  required DateTime otherStartAt,
  required DateTime otherEndAt,
}) {
  final endAt = startAt.add(Duration(minutes: durationMinutes));
  return startAt.isBefore(otherEndAt) && endAt.isAfter(otherStartAt);
}
