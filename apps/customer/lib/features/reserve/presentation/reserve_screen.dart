import 'dart:async';

import 'package:customer/app/router.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/reserve/application/reserve_draft.dart';
import 'package:customer/features/reserve/presentation/booking_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Reserve: Tables (when, party, search, cuisine chips, venues) and Events.
class ReserveScreen extends ConsumerStatefulWidget {
  const new({this.events = false, super.key});

  final bool events;

  @override
  ConsumerState<ReserveScreen> createState() => _ReserveScreenState();
}

class _ReserveScreenState extends ConsumerState<ReserveScreen> {
  late bool _events = widget.events;
  String _category = 'All';
  String _query = '';
  String _eventFilter = 'All';

  @override
  void didUpdateWidget(ReserveScreen old) {
    super.didUpdateWidget(old);
    if (old.events != widget.events) _events = widget.events;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            s.screenPhone,
            s.s3,
            s.screenPhone,
            s.s8,
          ),
          children: [
            PcdTitle(
              'Reserve',
              subtitle: _events
                  ? 'Nights worth dressing up for.'
                  : 'A table at any PCD restaurant.',
              trailing: ConciergeButton(
                onPressed: () =>
                    unawaited(const ConciergeRoute().push<void>(context)),
              ),
            ),
            SizedBox(height: s.s3),
            SegmentedSwitch<bool>(
              options: const [
                SegmentOption(value: false, label: 'Tables'),
                SegmentOption(value: true, label: 'Events'),
              ],
              value: _events,
              onChanged: (v) => setState(() => _events = v),
            ),
            SizedBox(height: s.s4 - 2),
            if (_events) ..._eventsTab(context) else ..._tablesTab(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _tablesTab(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final e = ref.watch(experienceProvider);
    final upcoming = upcomingItems(context, ref, e);
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final v in venues)
        if ((_category == 'All' || v.category == _category) &&
            (q.isEmpty ||
                v.name.toLowerCase().contains(q) ||
                v.type.toLowerCase().contains(q)))
          v,
    ];
    return [
      if (upcoming.isNotEmpty) ...[
        const Kicker('Upcoming'),
        SizedBox(height: s.s2 + 2),
        for (final i in upcoming) ...[
          BookingCard(item: i),
          SizedBox(height: s.s2 + 2),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: c.soft,
            ),
            onPressed: () =>
                unawaited(const ReservationsRoute().push<void>(context)),
            child: const Text('All reservations & orders'),
          ),
        ),
        SizedBox(height: s.s2),
        const Kicker('Book a Table'),
        SizedBox(height: s.s3),
      ],
      const _WhenBoxes(),
      SizedBox(height: s.s3 + 2),
      SearchField(
        hint: 'Search restaurants',
        onChanged: (v) => setState(() => _query = v),
      ),
      SizedBox(height: s.s3 + 2),
      PillChoices<String>(
        options: venueCategories,
        selected: {_category},
        labelOf: (v) => v,
        onSelected: (v) => setState(() => _category = v),
      ),
      SizedBox(height: s.s2),
      for (final v in shown) _VenueRow(venue: v, notified: e.notifyBoatHouse),
      if (shown.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: s.s8),
          child: Text(
            'No PCD restaurant matches “$_query”.',
            textAlign: TextAlign.center,
            style: context.text.bodyM.copyWith(color: c.inkMuted),
          ),
        ),
    ];
  }

  List<Widget> _eventsTab(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final t = context.text;
    final e = ref.watch(experienceProvider);
    final member = ref.watch(isMemberProvider);
    bool keep(PcdEvent ev) => switch (_eventFilter) {
      'Members Only' => ev.membersOnly,
      'This Week' => ev.thisWeek,
      _ => true,
    };
    final shown = events.where(keep).toList();
    return [
      PillChoices<String>(
        options: const ['All', 'Members Only', 'This Week'],
        selected: {_eventFilter},
        labelOf: (v) => v,
        onSelected: (v) => setState(() => _eventFilter = v),
      ),
      SizedBox(height: s.s4),
      for (final ev in shown) ...[
        if (ev.featured)
          PcdCard(
            padding: EdgeInsets.zero,
            radius: BorderRadius.circular(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CoverImage(ev.image, height: 150),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Kicker(ev.kicker, spacing: 2),
                            Text(ev.title, style: t.titleM),
                            Text(
                              ev.place,
                              style: t.bodyS.copyWith(color: c.inkMuted),
                            ),
                          ],
                        ),
                      ),
                      PillButton(
                        label: 'Reserve',
                        height: 40,
                        onPressed: () => unawaited(
                          BookRoute(venue: ev.venueId!).push<void>(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          PcdCard(
            padding: EdgeInsets.all(s.s3),
            onTap: ev.membersOnly
                ? () => unawaited(const SocialsRoute().push<void>(context))
                : () => unawaited(
                    BookRoute(venue: ev.venueId!).push<void>(context),
                  ),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 72,
                  child: CoverImage(ev.image, radius: context.radius.rS),
                ),
                SizedBox(width: s.s3 + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Kicker(
                        ev.kicker,
                        spacing: 2,
                        color: ev.membersOnly ? c.red : null,
                      ),
                      Text(ev.title, style: t.titleS),
                      Text(
                        ev.place,
                        style: t.bodyS.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
                if (ev.membersOnly) ...[
                  SizedBox(width: s.s2),
                  StatusTag(
                    e.rsvpGuest != null
                        ? 'RSVP’d'
                        : member
                        ? 'RSVP'
                        : '${Socials.spotsLeft} left',
                  ),
                ],
              ],
            ),
          ),
        SizedBox(height: s.s3),
      ],
      if (shown.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: s.s6),
          child: Text(
            'Nothing here this week. Check back soon.',
            textAlign: TextAlign.center,
            style: t.bodyM.copyWith(color: c.inkMuted),
          ),
        ),
      DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: InkWell(
          onTap: () =>
              unawaited(const PrivateEventsRoute().push<void>(context)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Plan a private event',
                    style: t.bodyL.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
                Text('›', style: t.titleL.copyWith(color: c.inkMuted)),
              ],
            ),
          ),
        ),
      ),
    ];
  }
}

/// Tonight · 2 guests · 7:30 PM, each opening a quick picker.
class _WhenBoxes extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(reserveDraftProvider);
    final now = DateTime.now();
    final ctl = ref.read(reserveDraftProvider.notifier);
    Future<void> pick(
      String title,
      List<String> options,
      String current,
      ValueChanged<String> onPick,
    ) async {
      final v = await showPrime29Sheet<String>(
        context,
        builder: (context) =>
            _PickSheet(title: title, options: options, current: current),
      );
      if (v != null) onPick(v);
    }

    final days = bookableDays(now);
    final dayNames = [for (final x in days) dayLabel(x, now)];
    final times = openTimes(d.day, now);
    return Row(
      children: [
        for (final (i, box) in [
          (
            dayLabel(d.day, now),
            () => pick('Date', dayNames, dayLabel(d.day, now), (v) {
              ctl.setDay(days[dayNames.indexOf(v)]);
            }),
          ),
          (
            guestsLabel(d.party),
            () => pick('Guests', partySizes, d.party, ctl.setParty),
          ),
          (
            times.contains(d.time) || times.isEmpty ? d.time : times.first,
            () => pick(
              'Time',
              times.isEmpty ? seatingTimes : times,
              d.time,
              ctl.setTime,
            ),
          ),
        ].indexed) ...[
          if (i > 0) SizedBox(width: context.space.s2),
          Expanded(
            child: Material(
              color: context.tokens.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: context.tokens.lineStrong),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => unawaited(box.$2()),
                child: SizedBox(
                  height: 46,
                  child: Center(
                    child: Text(
                      box.$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.label,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PickSheet extends StatelessWidget {
  const new({
    required this.title,
    required this.options,
    required this.current,
  });

  final String title;
  final List<String> options;
  final String current;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Padding(
      padding: EdgeInsets.fromLTRB(s.s5, s.s2, s.s5, s.s6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PcdTitle(title, large: false),
          SizedBox(height: s.s4),
          Flexible(
            child: SingleChildScrollView(
              child: PillChoices<String>(
                options: options,
                selected: {current},
                labelOf: (v) => v,
                onSelected: (v) => Navigator.of(context).pop(v),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VenueRow extends ConsumerWidget {
  const new({required this.venue, required this.notified});

  final Venue venue;
  final bool notified;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: s.s3),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 64,
              child: CoverImage(venue.image, radius: context.radius.rS),
            ),
            SizedBox(width: s.s3 + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(venue.name, style: t.titleS),
                  Text(venue.type, style: t.bodyS.copyWith(color: c.inkMuted)),
                  Text(
                    venue.perk,
                    style: t.labelS.copyWith(
                      color: c.soft,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: s.s2),
            if (venue.comingSoon)
              PillButton(
                label: notified ? 'On the list' : 'Notify Me',
                height: 36,
                outlined: notified,
                onPressed: notified
                    ? null
                    : () {
                        ref.read(experienceProvider.notifier).notifyBoatHouse();
                        showPrime29Snackbar(
                          context,
                          'We’ll tell you the moment The Boat House opens.',
                        );
                      },
              )
            else
              PillButton(
                label: 'Reserve',
                height: 36,
                onPressed: () =>
                    unawaited(BookRoute(venue: venue.id).push<void>(context)),
              ),
          ],
        ),
      ),
    );
  }
}
