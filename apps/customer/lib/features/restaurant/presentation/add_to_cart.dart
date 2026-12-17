import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/restaurant/application/restaurant_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Adds [line] for the page's restaurant. Asks before replacing a cart from
/// another restaurant (PRD §4.5) and plays the success haptic. True when
/// added.
Future<bool> addLineToCart(
  BuildContext context,
  WidgetRef ref,
  RestaurantPageData data,
  CartLine line,
) async {
  final cart = ref.read(cartControllerProvider.notifier);
  var outcome = cart.add(
    restaurantId: data.restaurant.id,
    restaurantName: data.restaurant.name,
    locationId: data.location.id,
    mode: data.mode,
    line: line,
  );
  if (outcome == AddOutcome.otherRestaurant) {
    final current = ref.read(cartControllerProvider)?.restaurantName ?? '';
    final ok = await showConfirmDialog(
      context,
      title: 'Start a new order?',
      message:
          'Your order has items from $current. Adding this will clear them.',
      confirmLabel: 'Start new order',
    );
    if (!ok) return false;
    outcome = cart.add(
      restaurantId: data.restaurant.id,
      restaurantName: data.restaurant.name,
      locationId: data.location.id,
      mode: data.mode,
      line: line,
      replace: true,
    );
  }
  Prime29Haptics.success();
  ref.read(analyticsProvider).track(AnalyticsEvent.addToCart, {
    'item_id': line.itemId,
    'restaurant_id': data.restaurant.id,
    'quantity': line.quantity,
    'value_cents': line.unitEstimateCents * line.quantity,
  });
  return outcome == AddOutcome.added;
}
