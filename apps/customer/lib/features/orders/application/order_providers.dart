import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show StreamProviderFamily;
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:uuid/uuid.dart';

/// An order kept live: the first fetch (items, restaurant), then every
/// Realtime change to the order row merged in. Survives restarts because it
/// is keyed only by the order id from the route.
final StreamProviderFamily<OrderDetail, String> liveOrderProvider =
    StreamProvider.autoDispose.family<OrderDetail, String>((ref, id) async* {
      final repo = ref.watch(ordersRepositoryProvider);
      final first = await repo.order(id);
      var detail = first.orThrow;
      yield detail;
      await for (final next in repo.watch(id)) {
        detail = detail.withOrder(
          next.copyWith(orderItems: detail.order.orderItems),
        );
        yield detail;
      }
    });

/// "Now", refreshed every 30 s so "in 12 min" stays honest.
final StreamProvider<DateTime> ticker = StreamProvider.autoDispose<DateTime>((
  ref,
) async* {
  final clock = ref.watch(clockProvider);
  yield clock();
  yield* Stream.periodic(const Duration(seconds: 30), (_) => clock());
});

/// Order history for the Orders tab (newest first).
final FutureProvider<List<OrderDetail>> myOrdersProvider =
    FutureProvider.autoDispose<List<OrderDetail>>((ref) async {
      if (ref.watch(currentUserProvider) == null) return const [];
      final res = await ref.watch(ordersRepositoryProvider).myOrders();
      return res.orThrow;
    });

/// Post-order actions; each returns a friendly error message or null.
class OrderActions {
  new(this._ref);

  final Ref _ref;

  OrdersRepository get _repo => _ref.read(ordersRepositoryProvider);

  String? _message(Result<void> r) => switch (r) {
    Ok() => null,
    Err(:final failure) => failure.message,
  };

  Future<String?> cancel(String orderId) async {
    final r = await _repo.cancel(orderId);
    _ref.invalidate(myOrdersProvider);
    return _message(r);
  }

  Future<String?> arrived(String orderId, {String? spot}) async =>
      _message(await _repo.arrived(orderId, spot: spot));

  Future<String?> rate(
    Order order, {
    required int stars,
    bool? thumb,
    String? comment,
  }) async {
    final r = await _repo.rate(
      order: order,
      stars: stars,
      deliveryThumb: thumb,
      comment: comment,
    );
    _ref
      ..invalidate(myOrdersProvider)
      ..invalidate(liveOrderProvider(order.id));
    return _message(r);
  }

  Future<String?> help(String? orderId, TicketType type, String message) async {
    if (message.trim().isEmpty) return 'Tell us a little about what happened.';
    return _message(
      await _repo.openTicket(type: type, message: message, orderId: orderId),
    );
  }

  /// Puts an old order back in the bag. Returns false if another
  /// restaurant's bag would need replacing first.
  bool reorder(OrderDetail d, {bool replace = false}) {
    const uuid = Uuid();
    final lines = reorderLines(d.order, uuid.v4);
    if (lines.isEmpty) return true;
    final cart = _ref.read(cartControllerProvider.notifier);
    for (final (i, line) in lines.indexed) {
      final outcome = cart.add(
        restaurantId: d.order.restaurantId,
        restaurantName: d.place.restaurantName,
        locationId: d.order.locationId,
        mode: d.order.mode,
        line: line,
        replace: replace && i == 0,
      );
      if (outcome == AddOutcome.otherRestaurant) return false;
    }
    return true;
  }
}

final orderActionsProvider = Provider<OrderActions>(OrderActions.new);

/// Short status for lists and strips ("Preparing", "On its way").
String orderStatusLabel(OrderStatus s, FulfillmentMode mode) => switch (s) {
  OrderStatus.placed => 'Received',
  OrderStatus.accepted => 'Confirmed',
  OrderStatus.preparing => 'Preparing',
  OrderStatus.ready =>
    mode == FulfillmentMode.delivery ? 'Ready' : 'Ready for pickup',
  OrderStatus.outForDelivery => 'On its way',
  OrderStatus.pickedUp => 'Picked up',
  OrderStatus.delivered => 'Delivered',
  OrderStatus.refunded => 'Refunded',
  OrderStatus.paymentFailed => 'Payment failed',
  OrderStatus.pendingPayment => 'Processing',
  _ => 'Cancelled',
};
