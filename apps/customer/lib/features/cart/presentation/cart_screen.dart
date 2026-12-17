import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/discovery/application/discovery_providers.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/location/presentation/time_sheet.dart';
import 'package:customer/features/restaurant/application/restaurant_providers.dart';
import 'package:customer/features/restaurant/presentation/add_to_cart.dart';
import 'package:customer/features/restaurant/presentation/item_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cart_screen.g.dart';

/// Restaurant page data for the cart's restaurant (for edit, upsells, fees).
@riverpod
Future<RestaurantPageData?> cartPage(Ref ref) async {
  final restaurantId = ref.watch(
    cartControllerProvider.select((c) => c?.restaurantId),
  );
  if (restaurantId == null) return null;
  final restaurants = await ref.watch(liveRestaurantsProvider.future);
  final slug = restaurants.where((r) => r.id == restaurantId).firstOrNull?.slug;
  if (slug == null) return null;
  return await ref.watch(restaurantPageProvider(slug).future);
}

/// DESIGN.md §8.5 / PRD §4.5: lines (swipe to delete + undo, tap to edit),
/// "Goes well with", minimum-order progress, promo, estimated breakdown.
class CartScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartControllerProvider);
    final page = ref.watch(cartPageProvider).value;
    final s = context.space;
    final c = context.tokens;
    final now = ref.watch(clockProvider)();
    final f = ref.watch(fulfillmentProvider);

    // Flag lines whose item vanished or sold out since they were added.
    ref.listen(cartPageProvider, (_, next) {
      final data = next.value;
      final current = ref.read(cartControllerProvider);
      if (data == null || current == null) return;
      final gone = {
        for (final l in current.lines)
          if (data.item(l.itemId) == null ||
              data.item(l.itemId)!.isSoldOut(now) ||
              data.unavailableFor(l.itemId) != null)
            l.itemId,
      };
      ref.read(cartControllerProvider.notifier).markUnavailable(gone);
    });

    if (cart == null) {
      return Scaffold(
        appBar: AppBar(
          leading: Prime29IconButton(
            icon: Prime29Icons.close,
            semanticLabel: 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: EmptyState(
          icon: Prime29Icons.bag,
          title: 'Your order is empty',
          message: 'Add a dish from the menu and it shows up here.',
          actionLabel: 'See the menu',
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    final spot = page?.spot;
    final isDelivery = f.isDelivery;
    final minOrder = isDelivery ? (spot?.deliveryMinCents ?? 0) : 0;
    final shortfall = cart.shortfallCents(minOrder);
    final deliveryFee = isDelivery ? spot?.deliveryFeeCents : null;
    final subtotal = cart.subtotalEstimateCents;
    final estimate = subtotal + (deliveryFee ?? 0);
    final hasUnavailable = cart.lines.any((l) => l.unavailable);
    final canCheckout =
        shortfall == 0 && !hasUnavailable && (page?.servesAddress ?? true);
    final upsells = [
      for (final u in page?.upsells ?? const <MenuItem>[])
        if (!cart.lines.any((l) => l.itemId == u.id)) u,
    ];

    return Scaffold(
      appBar: AppBar(
        leading: Prime29IconButton(
          icon: Prime29Icons.close,
          semanticLabel: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PcdTitle('Your Order', large: false),
            Text(
              cart.restaurantName,
              style: context.text.bodyS.copyWith(color: c.inkMuted),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(vertical: s.s3),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Kicker('How do you want it?'),
                SizedBox(height: s.s2),
                SegmentedSwitch<FulfillmentMode>(
                  options: const [
                    SegmentOption(
                      value: FulfillmentMode.pickup,
                      label: 'Carry Out',
                    ),
                    SegmentOption(
                      value: FulfillmentMode.delivery,
                      label: 'Delivery',
                    ),
                  ],
                  value: isDelivery
                      ? FulfillmentMode.delivery
                      : FulfillmentMode.pickup,
                  onChanged: (m) {
                    ref.read(fulfillmentProvider.notifier).setMode(m);
                    ref.read(cartControllerProvider.notifier).setMode(m);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Prime29Icons.clock),
                  title: Text(
                    f.scheduledFor == null
                        ? [
                            'ASAP',
                            if (spot != null)
                              UsFormat.eta(spot.etaMin, spot.etaMax),
                          ].join(' · ')
                        : UsFormat.dayTime(f.scheduledFor!, now: now),
                  ),
                  subtitle: Text(
                    isDelivery
                        ? 'To ${f.address?.shortLine ?? 'your address'}'
                        : 'From ${page?.location.line1 ?? cart.restaurantName}',
                  ),
                  trailing: const Text('Change'),
                  onTap: () => showTimeSheet(context, location: page?.location),
                ),
                if (page != null && !page.servesAddress && isDelivery)
                  InfoBanner(
                    tone: Tone.warning,
                    message:
                        "${cart.restaurantName} doesn't deliver to this "
                        'address.',
                    actionLabel: 'Switch to carry out',
                    onAction: () {
                      ref
                          .read(fulfillmentProvider.notifier)
                          .setMode(FulfillmentMode.pickup);
                      ref
                          .read(cartControllerProvider.notifier)
                          .setMode(FulfillmentMode.pickup);
                    },
                  ),
              ],
            ),
          ),
          SizedBox(height: s.s2),
          for (final line in cart.lines)
            CartLineTile(
              id: line.lineId,
              name: line.name,
              quantity: line.quantity,
              price: Money(line.lineEstimateCents).format(),
              modifiers: line.modifierSummary,
              notes: line.notes,
              unavailable: line.unavailable,
              imageUrl: mediaUrl(line.imagePath, width: 160),
              onQuantityChanged: (q) => q <= 0
                  ? _remove(context, ref, line)
                  : ref
                        .read(cartControllerProvider.notifier)
                        .setQuantity(line.lineId, q),
              onTap: () {
                final item = page?.item(line.itemId);
                if (page == null || item == null) return;
                unawaited(
                  showItemSheet(context, data: page, item: item, editing: line),
                );
              },
              onRemove: () => _remove(context, ref, line),
            ),
          if (hasUnavailable)
            Padding(
              padding: EdgeInsets.all(s.screenPhone),
              child: const InfoBanner(
                tone: Tone.warning,
                message:
                    "Some items aren't available right now. Remove them to "
                    'continue.',
              ),
            ),
          if (upsells.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(
                s.screenPhone,
                s.s6,
                s.screenPhone,
                0,
              ),
              child: const SectionHeader(title: 'Goes well with'),
            ),
            SizedBox(
              height: s.s16 * 2.4,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
                itemCount: upsells.length,
                separatorBuilder: (_, _) => SizedBox(width: s.cardGap),
                itemBuilder: (context, i) => _UpsellCard(
                  item: upsells[i],
                  onAdd: () => _addUpsell(context, ref, page!, upsells[i]),
                ),
              ),
            ),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(s.screenPhone, s.s6, s.screenPhone, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (minOrder > 0) ...[
                  Text(
                    shortfall > 0
                        ? 'Add ${Money(shortfall).format()} more for delivery'
                        : 'Delivery minimum reached',
                    style: context.text.label.copyWith(
                      color: shortfall > 0 ? c.ink : c.basil,
                    ),
                  ),
                  SizedBox(height: s.s2),
                  ClipRRect(
                    borderRadius: context.radius.rFull,
                    child: LinearProgressIndicator(
                      value: cart.minOrderProgress(minOrder),
                      minHeight: s.s2,
                      color: shortfall > 0 ? c.accent : c.basil,
                      backgroundColor: c.blush,
                    ),
                  ),
                  SizedBox(height: s.s4),
                ],
                Material(
                  color: c.blush,
                  borderRadius: context.radius.rM,
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: context.radius.rM,
                    ),
                    leading: Icon(Prime29Icons.ticket, color: c.accent),
                    title: Text(
                      cart.promoCode == null
                          ? 'Rewards & promo codes'
                          : 'Promo ${cart.promoCode}',
                    ),
                    subtitle: cart.promoCode == null
                        ? null
                        : const Text('Checked at checkout'),
                    trailing: const Icon(Prime29Icons.chevronRight),
                    onTap: () => _promoSheet(context, ref, cart.promoCode),
                  ),
                ),
                SizedBox(height: s.s5),
                PriceBreakdown(
                  lines: [
                    PriceLine(
                      label: 'Subtotal',
                      amount: Money(subtotal).format(),
                      semanticAmount: Money(subtotal).semanticLabel,
                    ),
                    if (deliveryFee != null)
                      PriceLine(
                        label: 'Delivery fee',
                        amount: deliveryFee == 0
                            ? 'Free'
                            : Money(deliveryFee).format(),
                      ),
                    const PriceLine(
                      label: 'Fees & estimated tax',
                      amount: 'At checkout',
                      info:
                          'Service fee, any small-order fee and sales tax '
                          'are calculated by the restaurant at checkout.',
                    ),
                    PriceLine(
                      label: 'Estimated total',
                      amount: Money(estimate).format(),
                      semanticAmount: Money(estimate).semanticLabel,
                      emphasis: true,
                    ),
                  ],
                ),
                SizedBox(height: s.s8),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: StickyBottomBar(
        child: PrimaryButton(
          label: 'Checkout',
          trailing: Money(estimate).format(),
          onPressed: canCheckout ? () => _checkout(context, ref) : null,
        ),
      ),
    );
  }

  void _remove(BuildContext context, WidgetRef ref, CartLine line) {
    final controller = ref.read(cartControllerProvider.notifier);
    final index = controller.remove(line.lineId);
    Prime29Haptics.light();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${line.name}'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => controller.restore(line, index),
          ),
        ),
      );
  }

  Future<void> _addUpsell(
    BuildContext context,
    WidgetRef ref,
    RestaurantPageData page,
    MenuItem item,
  ) async {
    final config = ItemConfig.withDefaults(item);
    if (!config.isValid) {
      await showItemSheet(context, data: page, item: item);
      return;
    }
    await addLineToCart(
      context,
      ref,
      page,
      lineFromConfig(
        config,
        lineId: ref.read(cartControllerProvider.notifier).newLineId(),
        quantity: 1,
      ),
    );
  }

  Future<void> _checkout(BuildContext context, WidgetRef ref) async {
    if (ref.read(currentUserProvider) == null) {
      final signedIn = await const SignInRoute(reason: 'Sign in to check out')
          .push<bool>(context);
      if (signedIn != true || !context.mounted) return;
    }
    await const CheckoutRoute().push<void>(context);
  }

  Future<void> _promoSheet(
    BuildContext context,
    WidgetRef ref,
    String? current,
  ) => showPrime29Sheet<void>(
    context,
    builder: (sheetContext) {
      final controller = TextEditingController(text: current);
      final s = sheetContext.space;
      return Padding(
        padding: EdgeInsets.fromLTRB(
          s.s5,
          s.s5,
          s.s5,
          s.s5 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Promo code', style: sheetContext.text.titleL),
            SizedBox(height: s.s2),
            Text(
              'One promo per order. Rewards you can redeem show up here once '
              'you join the restaurant’s program.',
              style: sheetContext.text.bodyS.copyWith(
                color: sheetContext.tokens.inkMuted,
              ),
            ),
            SizedBox(height: s.s4),
            Prime29TextField(
              label: 'Code',
              controller: controller,
              textCapitalization: TextCapitalization.characters,
            ),
            SizedBox(height: s.s4),
            PrimaryButton(
              label: 'Apply',
              onPressed: () {
                ref
                    .read(cartControllerProvider.notifier)
                    .setPromo(controller.text);
                Navigator.of(sheetContext).pop();
              },
            ),
            if (current != null)
              Center(
                child: QuietButton(
                  label: 'Remove code',
                  onPressed: () {
                    ref.read(cartControllerProvider.notifier).setPromo(null);
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _UpsellCard extends StatelessWidget {
  const new({required this.item, required this.onAdd});

  final MenuItem item;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return SizedBox(
      width: s.s16 * 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              FoodImage(
                url: mediaUrl(item.imagePath, width: 300),
                fallbackLabel: item.name,
                aspectRatio: 1,
              ),
              Positioned(
                right: s.s1,
                bottom: s.s1,
                child: Prime29IconButton(
                  icon: Prime29Icons.plus,
                  semanticLabel: 'Add ${item.name}',
                  background: context.tokens.surface,
                  onPressed: onAdd,
                ),
              ),
            ],
          ),
          SizedBox(height: s.s1),
          Text(
            item.name,
            style: context.text.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(Money(item.priceCents).format(), style: context.text.bodyS),
        ],
      ),
    );
  }
}
