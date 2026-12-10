import 'package:prime29_core/src/models/enums.dart';
import 'package:prime29_core/src/models/order.dart';
import 'package:prime29_core/src/money/money.dart';
import 'package:prime29_core/src/schedule/schedule.dart';

/// One of the five tracker steps (DESIGN.md §8.7).
class TrackerStepInfo {
  const new(this.label, this.statuses);

  final String label;

  /// Statuses that mean this step is the current one.
  final Set<OrderStatus> statuses;
}

/// Everything the tracker screen shows, derived from the order and the clock.
class TrackerView {
  const new({
    required this.steps,
    required this.currentIndex,
    required this.headline,
    required this.etaLabel,
    required this.etaDetail,
    required this.isActive,
    required this.canCancel,
    required this.canCheckIn,
  });

  /// Builds the view for [order] at [now].
  factory of(Order order, DateTime now) {
    final delivery = order.mode == FulfillmentMode.delivery;
    final steps = delivery ? deliverySteps : pickupSteps;
    final s = order.status;
    final index = steps.indexWhere((step) => step.statuses.contains(s));
    final promised = order.promisedAt?.toLocal();
    final minutes = promised?.difference(now).inMinutes;

    final headline = switch (s) {
      OrderStatus.pendingPayment => 'Finishing your payment',
      OrderStatus.paymentFailed => "Your payment didn't go through",
      OrderStatus.placed when order.scheduledFor != null =>
        "You're set for ${UsFormat.dayTime(order.scheduledFor!, now: now)}",
      OrderStatus.placed => "We've got your order",
      OrderStatus.accepted ||
      OrderStatus.preparing => 'Your food is being made',
      OrderStatus.ready when delivery => 'Waiting for your driver',
      OrderStatus.ready => 'Ready for pickup!',
      OrderStatus.outForDelivery => 'On its way',
      OrderStatus.pickedUp || OrderStatus.delivered => 'Enjoy your meal',
      OrderStatus.rejected ||
      OrderStatus.cancelledByStore => 'The restaurant cancelled your order',
      OrderStatus.cancelled => 'Your order is cancelled',
      OrderStatus.refunded => 'Your order was refunded',
    };

    var etaLabel = '';
    var etaDetail = '';
    if (s.isActive && promised != null) {
      final verb = delivery ? 'Arriving' : 'Ready';
      etaLabel = s == OrderStatus.ready && !delivery
          ? 'Ready now'
          : '$verb ${UsFormat.time(promised)}';
      if (minutes != null && !(s == OrderStatus.ready && !delivery)) {
        etaDetail = minutes <= 1
            ? 'any minute now'
            : minutes < 90
            ? 'in $minutes min'
            : UsFormat.day(promised, now: now);
      }
    } else if (s.isFinished && order.completedAt != null) {
      final verb = delivery ? 'Delivered' : 'Picked up';
      etaLabel = '$verb ${UsFormat.time(order.completedAt!)}';
    } else if (s.isCancelled && order.refundedCents > 0) {
      etaLabel = 'Refunded ${Money(order.refundedCents).format()}';
      etaDetail = 'Refunds take 5–10 business days to show up.';
    } else if (s.isCancelled) {
      etaDetail = order.cancelReason ?? '';
    }

    return TrackerView(
      steps: steps,
      currentIndex: s.isFinished ? steps.length - 1 : index,
      headline: headline,
      etaLabel: etaLabel,
      etaDetail: etaDetail,
      isActive: s.isActive,
      canCancel: s == OrderStatus.placed,
      canCheckIn:
          !delivery &&
          order.arrivedAt == null &&
          const {
            OrderStatus.placed,
            OrderStatus.accepted,
            OrderStatus.preparing,
            OrderStatus.ready,
          }.contains(s),
    );
  }

  final List<TrackerStepInfo> steps;

  /// -1 when the order is cancelled or not on the happy path.
  final int currentIndex;
  final String headline;
  final String etaLabel;
  final String etaDetail;
  final bool isActive;
  final bool canCancel;
  final bool canCheckIn;

  static const pickupSteps = [
    TrackerStepInfo('Received', {OrderStatus.placed}),
    TrackerStepInfo('Confirmed', {OrderStatus.accepted}),
    TrackerStepInfo('Preparing', {OrderStatus.preparing}),
    TrackerStepInfo('Ready', {OrderStatus.ready}),
    TrackerStepInfo('Picked up', {OrderStatus.pickedUp}),
  ];

  static const deliverySteps = [
    TrackerStepInfo('Received', {OrderStatus.placed}),
    TrackerStepInfo('Confirmed', {OrderStatus.accepted}),
    TrackerStepInfo('Preparing', {OrderStatus.preparing, OrderStatus.ready}),
    TrackerStepInfo('On its way', {OrderStatus.outForDelivery}),
    TrackerStepInfo('Delivered', {OrderStatus.delivered}),
  ];
}
