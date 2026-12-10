import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// One open range on a weekday (0 = Sunday, as stored), "HH:mm" 24-hour.
typedef OpenRange = ({int weekday, String opens, String closes});

/// Default: every day 11:00 AM – 10:00 PM.
List<OpenRange> defaultHours() => [
  for (var d = 0; d < 7; d++) (weekday: d, opens: '11:00', closes: '22:00'),
];

int _minutes(String hhmm) {
  final p = hhmm.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

String _hhmm(int minutes) {
  final m = minutes % (24 * 60);
  return '${(m ~/ 60).toString().padLeft(2, '0')}:'
      '${(m % 60).toString().padLeft(2, '0')}';
}

/// Stored ranges → the design-system editor's grid (index 0 = Monday).
List<List<HoursRange>> toWeekGrid(List<OpenRange> ranges) => [
  for (var i = 0; i < 7; i++)
    [
      for (final r in ranges)
        if (r.weekday == (i + 1) % 7)
          HoursRange(
            opensMinutes: _minutes(r.opens),
            closesMinutes: _minutes(r.closes),
          ),
    ],
];

/// The editor's grid → stored ranges (Sunday = 0).
List<OpenRange> fromWeekGrid(List<List<HoursRange>> grid) => [
  for (var i = 0; i < grid.length; i++)
    for (final r in grid[i])
      (
        weekday: (i + 1) % 7,
        opens: _hhmm(r.opensMinutes),
        closes: _hhmm(r.closesMinutes),
      ),
]..sort((a, b) => a.weekday.compareTo(b.weekday));

/// Weekly hours, several ranges per day (prime29_ui [HoursEditor]).
class WeeklyHours extends StatelessWidget {
  const new({required this.value, required this.onChanged, super.key});

  final List<OpenRange> value;
  final ValueChanged<List<OpenRange>> onChanged;

  @override
  Widget build(BuildContext context) => HoursEditor(
    hours: toWeekGrid(value),
    onChanged: (g) => onChanged(fromWeekGrid(g)),
    formatMinutes: (m) =>
        UsFormat.time(DateTime(2000, 1, 1, (m ~/ 60) % 24, m % 60)),
  );
}
