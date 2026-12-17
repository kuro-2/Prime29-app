import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/orders/application/order_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Orders tab (DESIGN.md §8.9): active orders with a mini tracker, then
/// past orders with "Reorder".
class OrdersScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(currentUserProvider) == null) {
      return AppScaffold(
        title: 'Orders',
        body: EmptyState(
          icon: Prime29Icons.orders,
          title: 'Sign in to see your orders',
          message: 'Track live orders and reorder favorites.',
          actionLabel: 'Sign in',
          onAction: () => unawaited(
            const SignInRoute(reason: 'Sign in to see your orders')
                .push<bool>(context),
          ),
        ),
      );
    }
    final async = ref.watch(myOrdersProvider);
    final now = ref.watch(ticker).value ?? DateTime.now();
    return AppScaffold(
      title: 'Orders',
      body: RefreshIndicator.adaptive(
        onRefresh: () => ref.refresh(myOrdersProvider.future),
        child: switch (async) {
          AsyncData(:final value) when value.isEmpty => ListView(
            children: [
              EmptyState(
                icon: Prime29Icons.orders,
                title: 'No orders yet',
                message: 'When you place an order, you can track it here.',
                actionLabel: 'Browse restaurants',
                onAction: () => const HomeRoute().go(context),
              ),
            ],
          ),
          AsyncData(:final value) => _List(orders: value, now: now),
          AsyncError() => ListView(
            children: [
              EmptyState(
                icon: Prime29Icons.warning,
                title: "We couldn't load your orders",
                message: 'Check your connection and try again.',
                actionLabel: 'Try again',
                onAction: () => ref.invalidate(myOrdersProvider),
              ),
            ],
          ),
          _ => ListView(
            padding: EdgeInsets.all(context.space.s4),
            children: [
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: context.space.s3),
                  child: Skeleton(height: context.space.s16),
                ),
            ],
          ),
        },
      ),
    );
  }
}

class _List extends ConsumerWidget {
  const new({required this.orders, required this.now});

  final List<OrderDetail> orders;
  final DateTime now;

  static String statusLabel(OrderStatus s, FulfillmentMode mode) => switch (s) {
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

  Future<void> _reorder(
    BuildContext context,
    WidgetRef ref,
    OrderDetail d,
  ) async {
    final actions = ref.read(orderActionsProvider);
    var ok = actions.reorder(d);
    if (!ok) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog.adaptive(
          title: const Text('Start a new order?'),
          content: Text(
            'Your order has items from another restaurant. Replace them with '
            'this order from ${d.place.restaurantName}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep my order'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );
      if (replace != true) return;
      ok = actions.reorder(d, replace: true);
    }
    if (ok && context.mounted) await const CartRoute().push<void>(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = orders.where((d) => d.order.status.isActive).toList();
    final past = orders.where((d) => !d.order.status.isActive).toList();
    final s = context.space;

    Widget card(OrderDetail d, {required bool live}) {
      final o = d.order;
      final count = o.orderItems.fold<int>(0, (a, i) => a + i.quantity);
      final view = TrackerView.of(o, now);
      return Padding(
        padding: EdgeInsets.only(bottom: s.s3),
        child: OrderCard(
          restaurantName: d.place.restaurantName,
          logoUrl: mediaUrl(d.place.logoPath, width: 96),
          summary:
              '$count ${count == 1 ? 'item' : 'items'} · '
              '${UsFormat.day(o.createdAt.toLocal(), now: now)}',
          status: live && view.etaLabel.isNotEmpty
              ? view.etaLabel
              : statusLabel(o.status, o.mode),
          statusTone: o.status.isCancelled
              ? Tone.error
              : live
              ? Tone.accent
              : Tone.neutral,
          total: Money(o.totalCents).format(),
          onTap: () => unawaited(OrderRoute(id: o.id).push<void>(context)),
          onReorder: live || o.orderItems.every((i) => i.itemId == null)
              ? null
              : () => unawaited(_reorder(context, ref, d)),
          trailing: live
              ? OrderStatusTracker(
                  steps: [
                    for (final step in view.steps)
                      TrackerStep(label: step.label, icon: Prime29Icons.check),
                  ],
                  currentIndex: view.currentIndex < 0 ? 0 : view.currentIndex,
                )
              : null,
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(s.s4, s.s2, s.s4, s.s8),
      children: [
        if (active.isNotEmpty) ...[
          const SectionHeader(title: 'Active'),
          for (final d in active) card(d, live: true),
        ],
        if (past.isNotEmpty) ...[
          const SectionHeader(title: 'Past orders'),
          for (final d in past) card(d, live: false),
        ],
      ],
    );
  }
}
