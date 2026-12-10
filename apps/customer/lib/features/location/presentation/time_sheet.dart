import 'package:customer/app/providers.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// ASAP or a 15-minute slot. With a [location] the slots follow its hours
/// and lead time; without one (Home) a generic 7-day grid is offered and
/// each restaurant re-checks it.
Future<void> showTimeSheet(BuildContext context, {Location? location}) =>
    showPrime29Sheet<void>(
      context,
      builder: (_) => _TimeSheet(location: location),
    );

class _TimeSheet extends ConsumerWidget {
  const new({this.location});

  final Location? location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final f = ref.watch(fulfillmentProvider);
    final loc = location;
    final times = loc == null
        ? scheduleSlots(
            hours: [
              for (var d = 0; d < 7; d++)
                OpeningHours(weekday: d, opens: '10:00', closes: '23:00'),
            ],
            now: now,
            daysAhead: 6,
          )
        : scheduleSlots(
            hours: loc.openingHours,
            now: now,
            daysAhead: loc.schedulingDaysAhead,
            leadMinutes: loc.leadTimeMinutes,
          );
    final s = context.space;
    return Padding(
      padding: EdgeInsets.all(s.s5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('When do you want it?', style: context.text.titleL),
          SizedBox(height: s.s4),
          Flexible(
            child: TimeSlotPicker(
              slots: [
                for (final t in times)
                  TimeSlot(
                    dayLabel: UsFormat.day(t, now: now),
                    timeLabel: UsFormat.time(t),
                    value: t,
                  ),
              ],
              selected: f.scheduledFor,
              onSelected: (when) {
                ref.read(fulfillmentProvider.notifier).setTime(when);
                Navigator.of(context).pop();
              },
            ),
          ),
        ],
      ),
    );
  }
}
