import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';

void main() {
  // 2030-07-02 is a Tuesday (weekday 2).
  const lunchDinner = [
    OpeningHours(weekday: 2, opens: '11:00:00', closes: '14:00:00'),
    OpeningHours(weekday: 2, opens: '17:00:00', closes: '01:00:00'),
  ];

  test('overnight range ends the next day', () {
    final r = openRanges(lunchDinner, DateTime(2030, 7, 2));
    expect(r.length, 2);
    expect(r.last.$2, DateTime(2030, 7, 3, 1));
  });

  test('slots honour lead time, 15-minute steps and closing', () {
    final slots = scheduleSlots(
      hours: lunchDinner,
      now: DateTime(2030, 7, 2, 13, 7),
      daysAhead: 0,
    );
    // 13:07 + 30 min = 13:37 → 13:45 is the first; lunch ends 14:00 so the
    // last lunch slot is 13:45.
    expect(slots.first, DateTime(2030, 7, 2, 13, 45));
    expect(slots.contains(DateTime(2030, 7, 2, 14)), isFalse);
    expect(slots[1], DateTime(2030, 7, 2, 17));
    expect(slots.last, DateTime(2030, 7, 3, 0, 45));
  });

  test('no slots on closed days', () {
    final slots = scheduleSlots(
      hours: lunchDinner,
      now: DateTime(2030, 7, 3, 9),
      daysAhead: 0,
    );
    expect(slots.where((s) => s.day == 3 && s.hour > 2), isEmpty);
  });

  test('US formats', () {
    final now = DateTime(2030, 7, 2, 9);
    expect(UsFormat.time(DateTime(2030, 7, 2, 19, 45)), '7:45 PM');
    expect(UsFormat.day(DateTime(2030, 7, 3, 9), now: now), 'Tomorrow');
    expect(
      UsFormat.opens(DateTime(2030, 7, 2, 11), now: now),
      'Opens 11:00 AM',
    );
    expect(
      UsFormat.opens(DateTime(2030, 7, 3, 11), now: now),
      'Opens Wed 11:00 AM',
    );
    expect(UsFormat.eta(25, 35), '25–35 min');
    expect(UsFormat.phone('+12485551234'), '(248) 555-1234');
    expect(UsFormat.phone('2485551234'), '(248) 555-1234');
    expect(UsFormat.phone('+44 20 7946 0958'), '+44 20 7946 0958');
    expect(UsFormat.miles(1.24), '1.2 mi');
    expect(UsFormat.priceLevel(2), r'$$');
    expect(UsFormat.calories(720, 1050), '720–1,050 cal');
    expect(UsFormat.greeting(DateTime(2030, 1, 1, 19)), 'Good evening');
  });
}
