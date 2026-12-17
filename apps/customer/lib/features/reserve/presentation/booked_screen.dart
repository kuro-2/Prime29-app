import 'dart:async';

import 'package:customer/app/router.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/reserve/application/reserve_draft.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// "You're booked." with the details, calendar, modify and directions.
class BookedScreen extends ConsumerWidget {
  const new({required this.bookingId, super.key});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final b = ref
        .watch(experienceProvider)
        .bookings
        .where((x) => x.id == bookingId)
        .firstOrNull;
    if (b == null) {
      return PcdPage(
        title: 'Reservation',
        children: [
          EmptyState(
            icon: Prime29Icons.calendar,
            title: 'We couldn’t find that table',
            message: 'It may have been cancelled.',
            actionLabel: 'Book a Table',
            onAction: () => const ReserveRoute().go(context),
          ),
        ],
      );
    }
    final v = venueById(b.venueId);
    Widget outline(String label, VoidCallback onTap) => Expanded(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: context.radius.rS),
          textStyle: t.label.copyWith(fontSize: 12),
        ),
        onPressed: onTap,
        child: Text(label, maxLines: 1),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            s.screenPhone,
            s.s6,
            s.screenPhone,
            s.s8,
          ),
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: c.tomato,
                  shape: BoxShape.circle,
                ),
                child: Icon(Prime29Icons.check, color: c.onTomato, size: 30),
              ),
            ),
            SizedBox(height: s.s3),
            Center(
              child: Text.rich(
                TextSpan(
                  text: b.cancelled ? 'Cancelled' : 'You’re booked',
                  children: [
                    TextSpan(
                      text: '.',
                      style: TextStyle(color: c.red),
                    ),
                  ],
                ),
                style: t.displayS.copyWith(fontSize: 26),
              ),
            ),
            SizedBox(height: s.s1),
            Text(
              b.cancelled
                  ? 'This table was released.'
                  : 'We’ll remind you one week and two days before.',
              textAlign: TextAlign.center,
              style: t.bodyM.copyWith(color: c.soft),
            ),
            SizedBox(height: s.s5),
            PcdCard(
              padding: EdgeInsets.zero,
              radius: BorderRadius.circular(18),
              child: Column(
                children: [
                  CoverImage(v.image, height: 130),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                    child: Column(
                      children: [
                        DetailRow('Restaurant', v.name),
                        DetailRow(
                          'Date',
                          DateFormat('EEE, MMM d', 'en_US').format(b.at),
                        ),
                        DetailRow(
                          'Time',
                          DateFormat('h:mm a', 'en_US').format(b.at),
                        ),
                        DetailRow('Guests', b.party),
                        DetailRow('Seating', b.seating),
                        if (b.occasion != null)
                          DetailRow('Occasion', b.occasion!),
                        DetailRow(
                          'Confirmation',
                          '#${b.confirmation}',
                          last: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: s.s4),
            if (!b.cancelled)
              Row(
                children: [
                  outline(
                    'Add to calendar',
                    () => unawaited(addBookingToCalendar(b)),
                  ),
                  SizedBox(width: s.s2),
                  outline('Modify', () {
                    unawaited(
                      ref.read(experienceProvider.notifier).cancelBooking(b.id),
                    );
                    BookRoute(
                      venue: b.venueId,
                      party: b.party,
                    ).pushReplacement(context);
                  }),
                  SizedBox(width: s.s2),
                  outline(
                    'Directions',
                    () => unawaited(openDirections(v.address)),
                  ),
                ],
              ),
            SizedBox(height: s.s5),
            PrimaryButton(
              label: 'View My Reservations',
              onPressed: () =>
                  const ReservationsRoute().pushReplacement(context),
            ),
            SizedBox(height: s.s3),
            SecondaryButton(
              label: 'Back to Home',
              onPressed: () => const HomeRoute().go(context),
            ),
          ],
        ),
      ),
    );
  }
}
