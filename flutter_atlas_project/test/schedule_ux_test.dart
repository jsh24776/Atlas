import 'package:atlas/utils/schedule_ux.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats a schedule date range for success messages', () {
    expect(
      formatScheduleDateRange(DateTime(2026, 12, 7), DateTime(2026, 12, 18)),
      'Dec 7 - Dec 18',
    );
  });

  test('only active scheduled statuses reserve a coach time slot', () {
    expect(scheduleStatusBlocksTime(status: 'scheduled'), isTrue);
    expect(
      scheduleStatusBlocksTime(status: 'scheduled', appStatus: 'inProgress'),
      isTrue,
    );
    for (final status in ['completed', 'cancelled', 'no_show', 'archived']) {
      expect(
        scheduleStatusBlocksTime(status: status),
        isFalse,
        reason: '$status sessions should not block scheduling',
      );
    }
    expect(
      scheduleStatusBlocksTime(status: 'scheduled', appStatus: 'cancelled'),
      isFalse,
    );
  });
}
