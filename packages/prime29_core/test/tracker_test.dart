import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';

final now = DateTime(2030, 7, 2, 19, 20);

Order order(
  OrderStatus status, {
  FulfillmentMode mode = FulfillmentMode.delivery,
  DateTime? promisedAt,
  DateTime? completedAt,
  DateTime? arrivedAt,
  int refundedCents = 0,
  String? cancelReason,
}) => Order(
  id: 'o',
  shortCode: 'AB12',
  restaurantId: 'r',
  locationId: 'l',
  mode: mode,
  status: status,
  createdAt: now,
  promisedAt: promisedAt ?? DateTime(2030, 7, 2, 19, 42),
  completedAt: completedAt,
  arrivedAt: arrivedAt,
  refundedCents: refundedCents,
  cancelReason: cancelReason,
);

void main() {
  test('delivery: headline, arrival time and minutes left', () {
    final v = TrackerView.of(order(OrderStatus.preparing), now);
    expect(v.headline, 'Your food is being made');
    expect(v.etaLabel, 'Arriving 7:42 PM');
    expect(v.etaDetail, 'in 22 min');
    expect(v.currentIndex, 2);
    expect(v.canCancel, isFalse);
    expect(v.canCheckIn, isFalse);
  });

  test('pickup ready: "Ready now", check-in until arrived', () {
    final v = TrackerView.of(
      order(OrderStatus.ready, mode: FulfillmentMode.curbside),
      now,
    );
    expect(v.headline, 'Ready for pickup!');
    expect(v.etaLabel, 'Ready now');
    expect(v.etaDetail, '');
    expect(v.currentIndex, 3);
    expect(v.canCheckIn, isTrue);
    final arrived = TrackerView.of(
      order(OrderStatus.ready, mode: FulfillmentMode.curbside, arrivedAt: now),
      now,
    );
    expect(arrived.canCheckIn, isFalse);
  });

  test('placed can be cancelled; delivered shows completion time', () {
    expect(TrackerView.of(order(OrderStatus.placed), now).canCancel, isTrue);
    final done = TrackerView.of(
      order(OrderStatus.delivered, completedAt: DateTime(2030, 7, 2, 19, 40)),
      now,
    );
    expect(done.headline, 'Enjoy your meal');
    expect(done.etaLabel, 'Delivered 7:40 PM');
    expect(done.currentIndex, 4);
    expect(done.isActive, isFalse);
  });

  test('cancelled by store shows refund, off the happy path', () {
    final v = TrackerView.of(
      order(OrderStatus.refunded, refundedCents: 2659),
      now,
    );
    expect(v.headline, 'Your order was refunded');
    expect(v.etaLabel, r'Refunded $26.59');
    expect(v.currentIndex, -1);
    final r = TrackerView.of(
      order(OrderStatus.cancelledByStore, cancelReason: 'Out of dough'),
      now,
    );
    expect(r.etaDetail, 'Out of dough');
  });
}
