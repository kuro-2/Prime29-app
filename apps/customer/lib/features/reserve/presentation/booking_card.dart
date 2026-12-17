import 'dart:async';

import 'package:customer/app/router.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/reserve/application/reserve_draft.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Runs a save and tells the guest if it didn't go through.
void _report(BuildContext context, Future<Result<void>> save) {
  unawaited(
    save.then((res) {
      if (res case Err(:final failure) when context.mounted) {
        showPrime29Snackbar(context, failure.message);
      }
    }),
  );
}

/// Something the guest has coming up: a table or an event RSVP.
class UpcomingItem {
  const new({
    required this.kind,
    required this.name,
    required this.line,
    required this.image,
    required this.tag,
    required this.onOpen,
    required this.onCalendar,
    required this.onCancel,
    required this.cancelText,
    this.member = false,
  });

  final String kind;
  final String name;
  final String line;
  final String image;
  final String tag;
  final bool member;
  final VoidCallback onOpen;
  final VoidCallback onCalendar;
  final VoidCallback onCancel;
  final String cancelText;
}

/// Upcoming tables and RSVPs, soonest first.
List<UpcomingItem> upcomingItems(
  BuildContext context,
  WidgetRef ref,
  Experience e,
) {
  final now = DateTime.now();
  final items = <(DateTime, UpcomingItem)>[];
  for (final b in e.activeBookings) {
    if (b.at.isBefore(now.subtract(const Duration(hours: 3)))) continue;
    final v = venueById(b.venueId);
    items.add((
      b.at,
      UpcomingItem(
        kind: 'Table',
        name: v.name,
        line: '${bookingLine(b.at)} · ${guestsLabel(b.party)}',
        image: v.image,
        tag: 'Confirmed',
        onOpen: () => unawaited(BookedRoute(id: b.id).push<void>(context)),
        onCalendar: () => unawaited(addBookingToCalendar(b)),
        onCancel: () => _report(
          context,
          ref.read(experienceProvider.notifier).cancelBooking(b.id),
        ),
        cancelText: 'Cancel your table at ${v.short}?',
      ),
    ));
  }
  if (e.rsvpGuest != null && Socials.start.isAfter(now)) {
    items.add((
      Socials.start,
      UpcomingItem(
        kind: 'Members Only',
        member: true,
        name: '${Socials.title} · Vol. 01',
        line:
            'Fri, Jan 15 · 8:00 PM · ${e.rsvpGuest! ? 'You + 1' : 'Just you'}',
        image: Socials.image,
        tag: 'RSVP’d',
        onOpen: () => unawaited(const SocialsRoute().push<void>(context)),
        onCalendar: () => unawaited(
          addToCalendar(
            title: '${Socials.title} · Vol. 01',
            start: Socials.start,
            location: Socials.whereLine2,
            length: const Duration(hours: 4),
          ),
        ),
        onCancel: () => _report(
          context,
          ref.read(experienceProvider.notifier).cancelRsvp(),
        ),
        cancelText: 'Release your spot so another member can come?',
      ),
    ));
  }
  items.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final i in items) i.$2];
}

/// A booking row with Add to Calendar and an inline Cancel confirmation.
class BookingCard extends StatefulWidget {
  const new({required this.item, super.key});

  final UpcomingItem item;

  @override
  State<BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<BookingCard> {
  bool _confirming = false;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final i = widget.item;
    return PcdCard(
      padding: EdgeInsets.all(s.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: i.onOpen,
            borderRadius: context.radius.rS,
            child: Row(
              children: [
                CoverImage(
                  i.image,
                  height: 60,
                  radius: context.radius.rS,
                ).sized(60),
                SizedBox(width: s.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Kicker(
                        i.kind,
                        spacing: 2,
                        color: i.member ? c.red : c.inkMuted,
                      ),
                      Text(i.name, style: t.titleS),
                      Text(i.line, style: t.bodyS.copyWith(color: c.inkMuted)),
                    ],
                  ),
                ),
                SizedBox(width: s.s2),
                StatusTag(i.tag),
              ],
            ),
          ),
          SizedBox(height: s.s3 - 2),
          if (!_confirming)
            Row(
              children: [
                Expanded(
                  child: PillButton(
                    label: 'Add to Calendar',
                    icon: Prime29Icons.calendarPlus,
                    outlined: true,
                    height: 38,
                    expand: true,
                    onPressed: i.onCalendar,
                  ),
                ),
                SizedBox(width: s.s2),
                Expanded(
                  child: PillButton(
                    label: 'Cancel',
                    outlined: true,
                    height: 38,
                    expand: true,
                    onPressed: () => setState(() => _confirming = true),
                  ),
                ),
              ],
            )
          else
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.lineStrong)),
              ),
              child: Padding(
                padding: EdgeInsets.only(top: s.s3 - 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(i.cancelText, style: t.bodyM.copyWith(color: c.soft)),
                    SizedBox(height: s.s2),
                    Row(
                      children: [
                        Expanded(
                          child: PillButton(
                            label: 'Keep It',
                            outlined: true,
                            height: 38,
                            expand: true,
                            onPressed: () =>
                                setState(() => _confirming = false),
                          ),
                        ),
                        SizedBox(width: s.s2),
                        Expanded(
                          child: PillButton(
                            label: 'Yes, Cancel',
                            height: 38,
                            expand: true,
                            onPressed: () {
                              setState(() => _confirming = false);
                              i.onCancel();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

extension on Widget {
  Widget sized(double size) => SizedBox.square(dimension: size, child: this);
}
