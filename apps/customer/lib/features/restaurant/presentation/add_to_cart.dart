import 'package:customer/app/main_shell.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/pip/application/pip_controller.dart';
import 'package:customer/features/restaurant/application/restaurant_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Adds [line] for the page's restaurant. Asks before replacing a cart from
/// another restaurant (PRD §4.5). Plays the success haptic and, when
/// [from] is given, flies a thumbnail into the cart bar. True when added.
Future<bool> addLineToCart(
  BuildContext context,
  WidgetRef ref,
  RestaurantPageData data,
  CartLine line, {
  Offset? from,
  Widget? thumbnail,
}) async {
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
      title: 'Start a new bag?',
      message: 'Your bag has items from $current. Adding this will clear them.',
      confirmLabel: 'Start new bag',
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
  ref.read(pipControllerProvider.notifier).celebrate(line.name);
  ref.read(analyticsProvider).track(AnalyticsEvent.addToCart, {
    'item_id': line.itemId,
    'restaurant_id': data.restaurant.id,
    'quantity': line.quantity,
    'value_cents': line.unitEstimateCents * line.quantity,
  });
  if (from != null && thumbnail != null && context.mounted) {
    final overlayContext = context;
    // The bar may appear on this frame for the first item: wait a frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = menuBagKey.currentContext ?? cartBarKey.currentContext;
      final box = target?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !overlayContext.mounted) return;
      final to = box.localToGlobal(box.size.center(Offset.zero));
      FlyToCart.launch(
        overlayContext,
        from: from,
        to: to,
        thumbnail: thumbnail,
      );
    });
  }
  return outcome == AddOutcome.added;
}

/// Global centre of the widget owning [context].
Offset? centerOf(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box == null || !box.attached) return null;
  return box.localToGlobal(box.size.center(Offset.zero));
}
