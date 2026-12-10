import 'package:prime29_core/prime29_core.dart';

/// Where an order sits on the board (PRD §5.3).
enum BoardLane { later, fresh, preparing, ready, completed }

/// Pure rules for the orders board, kept out of widgets so they're tested.
abstract final class Board {
  /// Scheduled orders wait in "Later" until `scheduled_for − lead`.
  static BoardLane laneOf(Order o, DateTime now, {int leadMinutes = 20}) =>
      switch (o.status) {
        OrderStatus.placed
            when o.scheduledFor != null &&
                o.scheduledFor!
                    .subtract(Duration(minutes: leadMinutes))
                    .isAfter(now) =>
          BoardLane.later,
        OrderStatus.placed => BoardLane.fresh,
        OrderStatus.accepted || OrderStatus.preparing => BoardLane.preparing,
        OrderStatus.ready || OrderStatus.outForDelivery => BoardLane.ready,
        _ => BoardLane.completed,
      };

  /// Orders grouped by lane. Active lanes oldest first (FIFO for the
  /// kitchen); completed newest first.
  static Map<BoardLane, List<Order>> group(
    Iterable<Order> orders,
    DateTime now, {
    int leadMinutes = 20,
  }) {
    final out = {for (final l in BoardLane.values) l: <Order>[]};
    for (final o in orders) {
      if (o.status == OrderStatus.pendingPayment ||
          o.status == OrderStatus.paymentFailed) {
        continue;
      }
      out[laneOf(o, now, leadMinutes: leadMinutes)]!.add(o);
    }
    int byDue(Order a, Order b) => dueAt(a).compareTo(dueAt(b));
    for (final l in BoardLane.values) {
      if (l == BoardLane.completed) {
        out[l]!.sort(
          (a, b) => (b.completedAt ?? b.createdAt).compareTo(
            a.completedAt ?? a.createdAt,
          ),
        );
      } else {
        out[l]!.sort(byDue);
      }
    }
    return out;
  }

  /// When the guest expects it.
  static DateTime dueAt(Order o) =>
      (o.promisedAt ?? o.scheduledFor ?? o.createdAt).toLocal();

  static bool isLate(Order o, DateTime now) =>
      o.status.isActive &&
      o.status != OrderStatus.outForDelivery &&
      dueAt(o).isBefore(now);

  /// "Due 7:42 PM · 12 min" / "Due 7:42 PM · 3 min late".
  static String dueLabel(Order o, DateTime now) {
    final due = dueAt(o);
    final base = 'Due ${UsFormat.time(due)}';
    if (!o.status.isActive) return base;
    final mins = due.difference(now).inMinutes;
    if (mins < 0) return '$base · ${-mins} min late';
    if (mins == 0) return '$base · now';
    return '$base · $mins min';
  }

  static final _allergy = RegExp(
    'allerg|peanut|tree ?nut|gluten|celiac|coeliac|shellfish|dairy[- ]free|'
    'lactose|sesame|anaphyla',
    caseSensitive: false,
  );

  static bool mentionsAllergy(String? text) => _allergy.hasMatch(text ?? '');

  /// Flags allergy mentions in the order or item notes for a chili tint.
  static bool hasAllergy(Order o) =>
      mentionsAllergy(o.instructions) ||
      o.orderItems.any((i) => mentionsAllergy(i.notes));

  static bool hasNotes(Order o) =>
      (o.instructions?.trim().isNotEmpty ?? false) ||
      o.orderItems.any((i) => i.notes?.trim().isNotEmpty ?? false);

  static String customerFirstName(Order o) {
    final name = (o.customerSnapshot?['name'] as String?)?.trim() ?? '';
    if (name.isEmpty) return 'Guest';
    return name.split(RegExp(r'\s+')).first;
  }

  static int itemCount(Order o) =>
      o.orderItems.fold(0, (sum, i) => sum + i.quantity);

  static String modeLabel(FulfillmentMode m) => switch (m) {
    FulfillmentMode.delivery => 'Delivery',
    FulfillmentMode.pickup => 'Pickup',
    FulfillmentMode.curbside => 'Curbside',
  };

  /// The single next step offered as the big button, by status and mode.
  static NextStep? nextStep(Order o) => switch (o.status) {
    OrderStatus.placed => NextStep.accept,
    OrderStatus.accepted => NextStep.start,
    OrderStatus.preparing => NextStep.ready,
    OrderStatus.ready when o.mode == FulfillmentMode.delivery =>
      NextStep.handToDriver,
    OrderStatus.ready => NextStep.pickedUp,
    OrderStatus.outForDelivery => NextStep.delivered,
    _ => null,
  };

  /// "Left half: Mushrooms" (DESIGN §9.1).
  static String modifierLine(OrderItemModifier m) {
    final where = switch (m.placement) {
      'left' => 'Left half: ',
      'right' => 'Right half: ',
      _ => '',
    };
    return '$where${m.name}';
  }
}

enum NextStep {
  accept('Accept'),
  start('Start preparing'),
  ready('Mark ready'),
  pickedUp('Picked up'),
  handToDriver('Hand to driver'),
  delivered('Mark delivered');

  new(this.label);
  final String label;
}

/// Reasons offered when rejecting (PRD §5.3).
const rejectReasons = ['Too busy', 'Item unavailable', 'Closing soon', 'Other'];

/// Courier progress for delivery orders (DoorDash Drive / Uber Direct),
/// or null when the store delivers itself or nothing was requested yet.
String? courierLabel(Order o) {
  final provider = switch (o.deliveryProvider) {
    'doordash' => 'DoorDash',
    'uber' => 'Uber',
    _ => 'Courier',
  };
  final driver = o.driverSnapshot?['name'] as String?;
  final who = driver == null ? provider : '$driver ($provider)';
  return switch (o.deliveryStatus) {
    null => null,
    'created' => 'Finding a $provider courier…',
    'assigned' => '$who is on the way to you',
    'arriving_pickup' => '$who is arriving',
    'picked_up' || 'arriving_dropoff' => '$who picked it up',
    'delivered' => 'Delivered by $who',
    'cancelled' => '$provider delivery cancelled',
    'failed' => 'Courier request failed',
    final other => '$provider: $other',
  };
}

/// Toast sync badge for a ticket: null when the store isn't on Toast.
({bool ok, String label})? posBadge(Order o) => switch (o.posSyncStatus) {
  'synced' || 'manual' => (ok: true, label: 'Toast'),
  'pending' => (ok: true, label: 'Sending to Toast'),
  'failed' => (ok: false, label: 'Not in Toast'),
  'voided' => (ok: true, label: 'Voided in Toast'),
  _ => null,
};
