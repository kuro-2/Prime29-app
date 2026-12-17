import 'dart:async';

import 'package:customer/app/router.dart';
import 'package:customer/features/orders/application/order_providers.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/reserve/application/reserve_draft.dart';
import 'package:customer/features/reserve/presentation/booking_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// My Reservations: upcoming tables and RSVPs; past visits and orders.
class ReservationsScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ReservationsScreen> createState() => _ReservationsState();
}

class _ReservationsState extends ConsumerState<ReservationsScreen> {
  bool _past = false;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final e = ref.watch(experienceProvider);
    final now = DateTime.now();
    final upcoming = upcomingItems(context, ref, e);
    final pastTables = [
      for (final b in e.activeBookings.reversed)
        if (b.at.isBefore(now.subtract(const Duration(hours: 3)))) b,
    ];
    final orders = [
      for (final o
          in ref.watch(myOrdersProvider).value ?? const <OrderDetail>[])
        if (!o.order.status.isActive) o,
    ];

    Widget empty(String title, String body) => DashedBox(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      child: Column(
        children: [
          Text(title, style: t.titleS, textAlign: TextAlign.center),
          SizedBox(height: s.s1),
          Text(
            body,
            style: t.bodyS.copyWith(fontSize: 13, color: c.inkMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );

    return PcdPage(
      title: 'My Reservations',
      subtitle: 'Your tables and events in one place.',
      bottom: PrimaryButton(
        label: 'Book a Table',
        onPressed: () => const ReserveRoute().go(context),
      ),
      children: [
        SegmentedSwitch<bool>(
          options: const [
            SegmentOption(value: false, label: 'Upcoming'),
            SegmentOption(value: true, label: 'Past'),
          ],
          value: _past,
          onChanged: (v) => setState(() => _past = v),
        ),
        SizedBox(height: s.s4),
        if (!_past) ...[
          if (upcoming.isEmpty)
            empty(
              'Nothing booked yet.',
              'Your tables and event RSVPs will live here.',
            ),
          for (final i in upcoming) ...[
            BookingCard(item: i),
            SizedBox(height: s.s2 + 2),
          ],
        ] else ...[
          if (pastTables.isEmpty && orders.isEmpty)
            empty(
              'No past visits yet.',
              'After you dine with us, your visits and receipts show here.',
            ),
          for (final b in pastTables)
            _PastRow(
              image: venueById(b.venueId).image,
              kind: 'Dined',
              title: venueById(b.venueId).name,
              line: '${bookingLine(b.at)} · ${guestsLabel(b.party)}',
            ),
          for (final o in orders)
            _PastRow(
              image: null,
              kind: o.order.mode == FulfillmentMode.delivery
                  ? 'Delivery'
                  : 'Carry Out',
              title: o.place.restaurantName,
              line:
                  '${bookingLine(o.order.createdAt.toLocal())} · '
                  '${Money(o.order.totalCents).format()}',
              onTap: () =>
                  unawaited(OrderRoute(id: o.order.id).push<void>(context)),
            ),
        ],
      ],
    );
  }
}

class _PastRow extends StatelessWidget {
  const new({
    required this.image,
    required this.kind,
    required this.title,
    required this.line,
    this.onTap,
  });

  final String? image;
  final String kind;
  final String title;
  final String line;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    return InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: s.s3),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 52,
                child: image == null
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: context.radius.rS,
                          border: Border.all(color: c.lineStrong),
                        ),
                        child: Icon(Prime29Icons.bag, color: c.inkMuted),
                      )
                    : CoverImage(image!, radius: context.radius.rS),
              ),
              SizedBox(width: s.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Kicker(kind, spacing: 2),
                    Text(title, style: t.titleS),
                    Text(line, style: t.bodyS.copyWith(color: c.inkMuted)),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(Prime29Icons.chevronRight, color: c.inkSubtle),
            ],
          ),
        ),
      ),
    );
  }
}
