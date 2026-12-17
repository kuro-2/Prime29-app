import 'package:intl/intl.dart';
import 'package:prime29_core/src/models/restaurant.dart';

/// Opening ranges that start on [day] (local), as local DateTimes.
/// `closes <= opens` runs past midnight.
List<(DateTime, DateTime)> openRanges(List<OpeningHours> hours, DateTime day) {
  final date = DateTime(day.year, day.month, day.day);
  final weekday = date.weekday % 7; // DateTime: Mon=1..Sun=7 → Sun=0
  final out = <(DateTime, DateTime)>[];
  for (final h in hours.where((h) => h.weekday == weekday)) {
    final opens = _at(date, h.opens);
    var closes = _at(date, h.closes);
    if (!closes.isAfter(opens)) closes = closes.add(const Duration(days: 1));
    out.add((opens, closes));
  }
  out.sort((a, b) => a.$1.compareTo(b.$1));
  return out;
}

DateTime _at(DateTime date, String hhmm) {
  final p = hhmm.split(':');
  return DateTime(
    date.year,
    date.month,
    date.day,
    int.parse(p[0]),
    p.length > 1 ? int.parse(p[1]) : 0,
  );
}

/// Bookable slots (every [stepMinutes]) from `now + leadMinutes` to the end of
/// day `now + daysAhead`, inside opening ranges. A slot must leave
/// [stepMinutes] before closing. Display only: `place_order` re-validates.
List<DateTime> scheduleSlots({
  required List<OpeningHours> hours,
  required DateTime now,
  int daysAhead = 3,
  int leadMinutes = 30,
  int stepMinutes = 15,
}) {
  final earliest = now.add(Duration(minutes: leadMinutes));
  final slots = <DateTime>{};
  for (var d = -1; d <= daysAhead; d++) {
    final day = DateTime(now.year, now.month, now.day + d);
    for (final (opens, closes) in openRanges(hours, day)) {
      var t = _roundUp(opens.isAfter(earliest) ? opens : earliest, stepMinutes);
      final last = closes.subtract(Duration(minutes: stepMinutes));
      while (!t.isAfter(last)) {
        slots.add(t);
        t = t.add(Duration(minutes: stepMinutes));
      }
    }
  }
  return slots.toList()..sort();
}

DateTime _roundUp(DateTime t, int step) {
  final base = DateTime(t.year, t.month, t.day, t.hour);
  final minutes = t.difference(base).inSeconds / 60;
  final rounded = (minutes / step).ceil() * step;
  return base.add(Duration(minutes: rounded));
}

/// US display formats (en_US, 12-hour clock, miles).
abstract final class UsFormat {
  static final _time = DateFormat('h:mm a', 'en_US');
  static final _weekdayTime = DateFormat('EEE h:mm a', 'en_US');
  static final _monthDay = DateFormat('EEE, MMM d', 'en_US');

  /// "7:45 PM"
  static String time(DateTime t) => _time.format(t.toLocal());

  /// "Today", "Tomorrow" or "Wed, Dec 12".
  static String day(DateTime t, {required DateTime now}) {
    final a = DateTime(now.year, now.month, now.day);
    final local = t.toLocal();
    final b = DateTime(local.year, local.month, local.day);
    return switch (b.difference(a).inDays) {
      0 => 'Today',
      1 => 'Tomorrow',
      _ => _monthDay.format(local),
    };
  }

  /// "Today 7:30 PM" / "Tomorrow 11:00 AM".
  static String dayTime(DateTime t, {required DateTime now}) =>
      '${day(t, now: now)} ${time(t)}';

  /// "Opens 11:00 AM" today, otherwise "Opens Tue 11:00 AM".
  static String opens(DateTime t, {required DateTime now}) {
    final local = t.toLocal();
    final sameDay =
        local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    return 'Opens ${sameDay ? time(local) : _weekdayTime.format(local)}';
  }

  /// "25–35 min"
  /// "+12485551234" → "(248) 555-1234"; anything else is returned as is.
  static String phone(String e164) {
    final d = e164.replaceAll(RegExp(r'\D'), '');
    final ten = d.length == 11 && d.startsWith('1') ? d.substring(1) : d;
    if (ten.length != 10) return e164;
    return '(${ten.substring(0, 3)}) ${ten.substring(3, 6)}-'
        '${ten.substring(6)}';
  }

  static String eta(int min, int max) =>
      min == max ? '$min min' : '$min–$max min';

  /// "0.4 mi", "12 mi".
  static String miles(double m) =>
      m < 10 ? '${m.toStringAsFixed(1)} mi' : '${m.round()} mi';

  /// "$$" for price level 2.
  static String priceLevel(int? level) =>
      level == null || level < 1 ? '' : r'$' * level.clamp(1, 4);

  /// "880 cal" or "720–1,050 cal".
  static String? calories(int? min, int? max) {
    if (min == null) return null;
    final f = NumberFormat.decimalPattern('en_US');
    if (max == null || max == min) return '${f.format(min)} cal';
    return '${f.format(min)}–${f.format(max)} cal';
  }

  /// Greeting for the hour: morning / afternoon / evening.
  static String greeting(DateTime now) => switch (now.hour) {
    < 12 && >= 4 => 'Good morning',
    < 17 && >= 12 => 'Good afternoon',
    _ => 'Good evening',
  };
}
