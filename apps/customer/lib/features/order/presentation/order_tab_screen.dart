import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/concierge/domain/concierge_brain.dart';
import 'package:customer/features/discovery/application/discovery_providers.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/location/presentation/address_sheet.dart';
import 'package:customer/features/location/presentation/time_sheet.dart';
import 'package:customer/features/order/presentation/gift_card_panel.dart';
import 'package:customer/features/orders/application/order_providers.dart';
import 'package:customer/features/restaurant/application/restaurant_providers.dart';
import 'package:customer/features/restaurant/presentation/add_to_cart.dart';
import 'package:customer/features/restaurant/presentation/item_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

enum _Mode { carryOut, delivery, gift }

/// Order: Carry Out / Delivery / Gift Card, the restaurant, when, a word
/// with the concierge, Order Again, Popular Items and the menu, with the
/// checkout pill at the bottom. Menus, prices and stock are live from the
/// server; the client never decides the final price.
class OrderTabScreen extends ConsumerStatefulWidget {
  const new({this.slug, this.openItemId, this.giftCard = false, super.key});

  final String? slug;
  final String? openItemId;
  final bool giftCard;

  @override
  ConsumerState<OrderTabScreen> createState() => _OrderTabScreenState();
}

class _OrderTabScreenState extends ConsumerState<OrderTabScreen> {
  String? _slug;
  bool _gift = false;
  String? _openedItem;

  @override
  void initState() {
    super.initState();
    _slug = widget.slug;
    _gift = widget.giftCard;
  }

  @override
  void didUpdateWidget(OrderTabScreen old) {
    super.didUpdateWidget(old);
    if (widget.slug != null && widget.slug != old.slug) _slug = widget.slug;
    if (widget.giftCard != old.giftCard) _gift = widget.giftCard;
  }

  void _setMode(_Mode m) {
    if (m == _Mode.gift) {
      setState(() => _gift = true);
      return;
    }
    final mode = m == _Mode.delivery
        ? FulfillmentMode.delivery
        : FulfillmentMode.pickup;
    ref.read(fulfillmentProvider.notifier).setMode(mode);
    if (ref.read(cartControllerProvider) != null) {
      ref.read(cartControllerProvider.notifier).setMode(mode);
    }
    setState(() => _gift = false);
    if (mode == FulfillmentMode.delivery &&
        !ref.read(fulfillmentProvider).hasAddress) {
      unawaited(showAddressSheet(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final f = ref.watch(fulfillmentProvider);
    final mode = _gift
        ? _Mode.gift
        : f.isDelivery
        ? _Mode.delivery
        : _Mode.carryOut;
    final restaurants = ref.watch(liveRestaurantsProvider);
    final cart = ref.watch(cartControllerProvider);
    final list = restaurants.value ?? const <Restaurant>[];
    final slug =
        _slug ??
        list.where((r) => r.id == cart?.restaurantId).firstOrNull?.slug ??
        list.firstOrNull?.slug;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                s.screenPhone,
                s.s3,
                s.screenPhone,
                0,
              ),
              sliver: SliverList.list(
                children: [
                  PcdTitle(
                    'Order',
                    subtitle: 'Pick up, get it delivered, or send a gift card.',
                    trailing: ConciergeButton(
                      onPressed: () =>
                          unawaited(const ConciergeRoute().push<void>(context)),
                    ),
                  ),
                  SizedBox(height: s.s3),
                  const _ActiveOrderCard(),
                  SegmentedSwitch<_Mode>(
                    options: const [
                      SegmentOption(value: _Mode.carryOut, label: 'Carry Out'),
                      SegmentOption(value: _Mode.delivery, label: 'Delivery'),
                      SegmentOption(value: _Mode.gift, label: 'Gift Card'),
                    ],
                    value: mode,
                    onChanged: _setMode,
                  ),
                  SizedBox(height: s.s3),
                ],
              ),
            ),
            if (mode == _Mode.gift)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  s.screenPhone,
                  0,
                  s.screenPhone,
                  s.s8,
                ),
                sliver: const SliverToBoxAdapter(child: GiftCardPanel()),
              )
            else if (restaurants.hasError && list.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Prime29Icons.store,
                  title: 'Menus didn’t load',
                  message: 'Check your connection and try again.',
                  actionLabel: 'Try again',
                  onAction: () => ref.invalidate(liveRestaurantsProvider),
                ),
              )
            else if (slug == null)
              const SliverToBoxAdapter(child: _MenuSkeleton())
            else ...[
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
                sliver: SliverToBoxAdapter(
                  child: _SpotPicker(
                    restaurants: list,
                    slug: slug,
                    delivery: f.isDelivery,
                    onPick: (v) => setState(() => _slug = v),
                  ),
                ),
              ),
              _Menu(
                slug: slug,
                openItemId: widget.openItemId == _openedItem
                    ? null
                    : widget.openItemId,
                onOpened: () => _openedItem = widget.openItemId,
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: mode == _Mode.gift || cart == null || cart.isEmpty
          ? null
          : PcdBottomBar(
              child: PrimaryButton(
                label:
                    'Checkout · ${cart.itemCount} '
                    '${cart.itemCount == 1 ? 'item' : 'items'}',
                trailing: Money(cart.subtotalEstimateCents).format(),
                onPressed: () =>
                    unawaited(const CartRoute().push<void>(context)),
              ),
            ),
    );
  }
}

/// Live order, with Track.
class _ActiveOrderCard extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref
        .watch(myOrdersProvider)
        .value
        ?.where((o) => o.order.status.isActive)
        .firstOrNull;
    if (active == null) return const SizedBox.shrink();
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final o = active.order;
    final verb = o.mode == FulfillmentMode.delivery ? 'Arrives' : 'Ready';
    return Padding(
      padding: EdgeInsets.only(bottom: s.s3),
      child: PcdCard(
        padding: EdgeInsets.all(s.s3 + 2),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Kicker('Your Order', spacing: 2, color: c.red),
                  Text(active.place.restaurantName, style: t.titleS),
                  Text(
                    [
                      orderStatusLabel(o.status, o.mode),
                      if (o.promisedAt != null)
                        '$verb ${UsFormat.time(o.promisedAt!)}',
                    ].join(' · '),
                    style: t.bodyS.copyWith(color: c.inkMuted),
                  ),
                ],
              ),
            ),
            PillButton(
              label: 'Track',
              height: 40,
              onPressed: () =>
                  unawaited(OrderRoute(id: o.id).push<void>(context)),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Pick up from" pills, then where and when with Schedule.
class _SpotPicker extends ConsumerWidget {
  const new({
    required this.restaurants,
    required this.slug,
    required this.delivery,
    required this.onPick,
  });

  final List<Restaurant> restaurants;
  final String slug;
  final bool delivery;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final f = ref.watch(fulfillmentProvider);
    final page = ref.watch(restaurantPageProvider(slug)).value;
    final now = ref.watch(clockProvider)();
    final eta = page?.spot == null
        ? null
        : UsFormat.eta(page!.spot!.etaMin, page.spot!.etaMax);
    final when = f.scheduledFor == null
        ? (eta == null ? 'ASAP' : 'ASAP · $eta')
        : UsFormat.dayTime(f.scheduledFor!, now: now);
    final where = delivery
        ? (f.address == null
              ? 'Add a delivery address'
              : 'Deliver to ${f.address!.line1}')
        : page == null
        ? 'Pickup'
        : 'Pickup at ${page.location.line1}, ${page.location.city}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Kicker(delivery ? 'Deliver from' : 'Pick up from'),
        SizedBox(height: s.s2),
        PillChoices<String>(
          scroll: true,
          options: [for (final r in restaurants) r.slug],
          selected: {slug},
          labelOf: (v) => restaurants.firstWhere((r) => r.slug == v).name,
          onSelected: onPick,
        ),
        SizedBox(height: s.s3),
        PcdCard(
          radius: BorderRadius.circular(14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: delivery ? () => unawaited(showAddressSheet(context)) : null,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(where, style: t.bodyS.copyWith(color: c.inkMuted)),
                    Text(when, style: t.titleS),
                    if (delivery)
                      Text(
                        page != null && f.address != null && !page.servesAddress
                            ? 'Outside ${page.restaurant.name}’s delivery area'
                            : 'Delivered by trusted local drivers',
                        style: t.bodyS.copyWith(color: c.soft),
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => unawaited(showTimeSheet(context)),
                child: const Text('Schedule'),
              ),
            ],
          ),
        ),
        SizedBox(height: s.s3),
        const _ConciergeMini(),
      ],
    );
  }
}

/// "I can build your order for you." Chips answer here; typing opens the
/// full concierge.
class _ConciergeMini extends StatefulWidget {
  const new();

  @override
  State<_ConciergeMini> createState() => _ConciergeMiniState();
}

class _ConciergeMiniState extends State<_ConciergeMini> {
  static const _chips = [
    'Chef’s picks',
    'Low-carb picks',
    'Dinner for 4',
    'Note an allergy',
  ];
  final _input = TextEditingController();
  String? _asked;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _ask() {
    final q = _input.text.trim();
    if (q.isEmpty) return;
    _input.clear();
    unawaited(ConciergeRoute(ask: q).push<void>(context));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final reply = _asked == null ? null : ConciergeBrain.reply(_asked!);
    return PcdCard(
      padding: EdgeInsets.all(s.s3 + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: c.deep,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.lineStrong),
                ),
                alignment: Alignment.center,
                child: const BrandMark(PcdAssets.logo, width: 22),
              ),
              SizedBox(width: s.s2 + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: 'Concierge',
                        children: [
                          TextSpan(
                            text: '.',
                            style: TextStyle(color: c.red),
                          ),
                        ],
                      ),
                      style: t.titleS.copyWith(fontSize: 14),
                    ),
                    Text(
                      'I can build your order for you.',
                      style: t.bodyS.copyWith(color: c.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: s.s2 + 2),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final q in _chips)
                ChoicePill(
                  label: q,
                  height: 34,
                  selected: _asked == q,
                  onTap: () => setState(() => _asked = q),
                ),
            ],
          ),
          if (reply != null) ...[
            SizedBox(height: s.s2 + 2),
            Align(
              alignment: Alignment.centerRight,
              child: _Bubble(text: _asked!, mine: true),
            ),
            SizedBox(height: s.s2),
            Align(
              alignment: Alignment.centerLeft,
              child: _Bubble(text: reply.text, mine: false),
            ),
          ],
          SizedBox(height: s.s2 + 2),
          Container(
            height: 42,
            padding: const EdgeInsets.only(left: 14, right: 5),
            decoration: BoxDecoration(
              color: c.paper,
              borderRadius: context.radius.rFull,
              border: Border.all(color: c.lineStrong),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    style: t.bodyS.copyWith(fontSize: 13),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _ask(),
                    decoration: InputDecoration(
                      hintText: 'Tell me what you’re craving…',
                      hintStyle: t.bodyS.copyWith(
                        fontSize: 13,
                        color: c.inkMuted,
                      ),
                      isCollapsed: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Send',
                  child: Material(
                    color: c.tomato,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _ask,
                      child: SizedBox.square(
                        dimension: 32,
                        child: Icon(
                          Prime29Icons.arrowUp,
                          size: 16,
                          color: c.onTomato,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const new({required this.text, required this.mine});

  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * (mine ? 0.7 : 0.78),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: mine ? c.tomato : c.paper,
        border: mine ? null : Border.all(color: c.lineStrong),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(mine ? 16 : 6),
          bottomRight: Radius.circular(mine ? 6 : 16),
        ),
      ),
      child: Text(
        text,
        style: context.text.bodyS.copyWith(
          fontSize: 13,
          height: 1.45,
          color: mine ? c.onTomato : c.ink,
        ),
      ),
    );
  }
}

class _MenuSkeleton extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
      child: Column(
        children: [
          for (var i = 0; i < 4; i++) ...[
            Skeleton(height: 76, radius: context.radius.rS),
            SizedBox(height: s.s3),
          ],
        ],
      ),
    );
  }
}

/// Order Again, Popular Items and the menu of [slug].
class _Menu extends ConsumerWidget {
  const new({
    required this.slug,
    required this.openItemId,
    required this.onOpened,
  });

  final String slug;
  final String? openItemId;
  final VoidCallback onOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final c = context.tokens;
    final page = ref.watch(restaurantPageProvider(slug));
    final data = page.value;
    if (data == null) {
      if (page.hasError) {
        return SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(s.s5),
            child: EmptyState(
              icon: Prime29Icons.store,
              title: 'This menu didn’t load',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: () => ref.invalidate(restaurantPageProvider(slug)),
            ),
          ),
        );
      }
      return SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: s.s5),
          child: const _MenuSkeleton(),
        ),
      );
    }
    if (openItemId case final id?) {
      final item = data.item(id);
      if (item != null) {
        onOpened();
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => unawaited(showItemSheet(context, data: data, item: item)),
        );
      }
    }
    final popular = data.sections.where((x) => x.id == 'popular').firstOrNull;
    final rest = data.sections.where((x) => x.id != 'popular').toList();
    final pastOrders = [
      for (final o
          in ref.watch(myOrdersProvider).value ?? const <OrderDetail>[])
        if (o.order.status.isFinished) o,
    ].take(5).toList();
    final pad = EdgeInsets.symmetric(horizontal: s.screenPhone);

    return SliverList.list(
      children: [
        if (!data.status.isOpen)
          Padding(
            padding: EdgeInsets.fromLTRB(s.screenPhone, s.s3, s.screenPhone, 0),
            child: InfoBanner(
              tone: Tone.warning,
              message:
                  '${data.restaurant.name} is closed. Schedule an order '
                  'for later.',
            ),
          ),
        if (pastOrders.isNotEmpty) ...[
          SizedBox(height: s.s5),
          Padding(padding: pad, child: const Kicker('Order Again')),
          SizedBox(height: s.s2 + 2),
          SizedBox(
            height: 168,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: pad,
              itemCount: pastOrders.length,
              separatorBuilder: (_, _) => SizedBox(width: s.s2 + 2),
              itemBuilder: (context, i) =>
                  _OrderAgainCard(detail: pastOrders[i]),
            ),
          ),
        ],
        if (popular != null && popular.items.isNotEmpty) ...[
          SizedBox(height: s.s5),
          Padding(padding: pad, child: const Kicker('Popular Items')),
          SizedBox(height: s.s2 + 2),
          SizedBox(
            height: 196,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: pad,
              itemCount: popular.items.length.clamp(0, 10),
              separatorBuilder: (_, _) => SizedBox(width: s.s2 + 2),
              itemBuilder: (context, i) =>
                  _PopularCard(data: data, item: popular.items[i], rank: i + 1),
            ),
          ),
        ],
        for (final section in rest) ...[
          SizedBox(height: s.s5),
          Padding(
            padding: pad,
            child: Row(
              children: [
                Expanded(child: Kicker(section.title)),
                if (section.unavailableLabel != null)
                  Text(
                    section.unavailableLabel!,
                    style: context.text.bodyS.copyWith(color: c.inkSubtle),
                  ),
              ],
            ),
          ),
          for (final item in section.items)
            Padding(
              padding: pad,
              child: _MenuRow(data: data, item: item),
            ),
        ],
        SizedBox(height: s.s8),
      ],
    );
  }
}

/// Adds one of [item], or opens its sheet when it needs choices.
Future<void> _quickAdd(
  BuildContext context,
  WidgetRef ref,
  RestaurantPageData data,
  MenuItem item,
) async {
  final config = ItemConfig.withDefaults(item);
  if (!config.isValid || data.unavailableFor(item.id) != null) {
    await showItemSheet(context, data: data, item: item);
    return;
  }
  await addLineToCart(
    context,
    ref,
    data,
    lineFromConfig(
      config,
      lineId: ref.read(cartControllerProvider.notifier).newLineId(),
      quantity: 1,
    ),
  );
}

void _removeOne(WidgetRef ref, MenuItem item) {
  final lines = ref.read(cartControllerProvider)?.lines ?? const [];
  final line = lines.where((l) => l.itemId == item.id).lastOrNull;
  if (line == null) return;
  Prime29Haptics.selection();
  ref
      .read(cartControllerProvider.notifier)
      .setQuantity(line.lineId, line.quantity - 1);
}

int _countIn(Cart? cart, MenuItem item) =>
    cart?.lines
        .where((l) => l.itemId == item.id)
        .fold<int>(0, (n, l) => n + l.quantity) ??
    0;

/// The round + button; shows the count once added.
class _AddButton extends StatelessWidget {
  const new({
    required this.name,
    required this.count,
    required this.onAdd,
    this.size = 44,
  });

  final String name;
  final int count;
  final VoidCallback onAdd;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final has = count > 0;
    return Semantics(
      button: true,
      label: has ? 'Add another $name, $count in your order' : 'Add $name',
      excludeSemantics: true,
      child: Material(
        color: has ? c.tomato : c.paper.withValues(alpha: 0.85),
        shape: CircleBorder(
          side: BorderSide(color: has ? c.tomato : c.lineStrong),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onAdd,
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: has
                  ? Text(
                      '$count',
                      style: context.text.titleS.copyWith(color: c.onTomato),
                    )
                  : Icon(Prime29Icons.plus, size: 20, color: c.ink),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends ConsumerWidget {
  const new({required this.data, required this.item});

  final RestaurantPageData data;
  final MenuItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final count = ref.watch(
      cartControllerProvider.select((cart) => _countIn(cart, item)),
    );
    final now = ref.watch(clockProvider)();
    final soldOut = item.isSoldOut(now);
    final tags = [
      for (final b in item.badges) (b, true),
      for (final d in item.dietary) (d.replaceAll('_', ' '), false),
      if (UsFormat.calories(item.calories, item.caloriesMax) case final cal?)
        (cal, false),
      if (soldOut) ('Sold out', false),
    ];
    return InkWell(
      onTap: () => unawaited(showItemSheet(context, data: data, item: item)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 76,
                child: FoodImage(
                  url: mediaUrl(item.imagePath, width: 240),
                  fallbackLabel: item.name,
                  aspectRatio: 1,
                  borderRadius: context.radius.rS,
                ),
              ),
              SizedBox(width: s.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(item.name, style: t.titleS)),
                        SizedBox(width: s.s2),
                        Text(
                          '${item.hasVariablePrice ? 'from ' : ''}'
                          '${Money(item.priceCents).format()}',
                          style: t.price,
                        ),
                      ],
                    ),
                    if (tags.isNotEmpty) ...[
                      SizedBox(height: s.s1 + 1),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (final (label, strong) in tags)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: context.radius.rFull,
                                border: Border.all(
                                  color: strong ? c.red : c.lineStrong,
                                ),
                              ),
                              child: Text(
                                label,
                                style: t.labelS.copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: strong ? c.ink : c.soft,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: s.s3),
              Column(
                children: [
                  _AddButton(
                    name: item.name,
                    count: count,
                    onAdd: soldOut
                        ? () => unawaited(
                            showItemSheet(context, data: data, item: item),
                          )
                        : () => unawaited(_quickAdd(context, ref, data, item)),
                  ),
                  if (count > 0)
                    GestureDetector(
                      onTap: () => _removeOne(ref, item),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Remove',
                          style: t.labelS.copyWith(
                            color: c.inkMuted,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopularCard extends ConsumerWidget {
  const new({required this.data, required this.item, required this.rank});

  final RestaurantPageData data;
  final MenuItem item;
  final int rank;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final count = ref.watch(
      cartControllerProvider.select((cart) => _countIn(cart, item)),
    );
    return SizedBox(
      width: 150,
      child: PcdCard(
        padding: EdgeInsets.zero,
        onTap: () => unawaited(showItemSheet(context, data: data, item: item)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 120,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FoodImage(
                    url: mediaUrl(item.imagePath, width: 320),
                    fallbackLabel: item.name,
                    aspectRatio: 150 / 120,
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      height: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.tomato,
                        borderRadius: context.radius.rFull,
                      ),
                      child: Text(
                        '#$rank',
                        style: t.labelS.copyWith(
                          color: c.onTomato,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: _AddButton(
                      name: item.name,
                      count: count,
                      size: 36,
                      onAdd: () =>
                          unawaited(_quickAdd(context, ref, data, item)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.label.copyWith(height: 1.3),
                  ),
                  Text(
                    Money(item.priceCents).format(),
                    style: t.bodyS.copyWith(color: c.inkMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderAgainCard extends ConsumerWidget {
  const new({required this.detail});

  final OrderDetail detail;

  Future<void> _reorder(BuildContext context, WidgetRef ref) async {
    final actions = ref.read(orderActionsProvider);
    var ok = actions.reorder(detail);
    if (!ok) {
      final current = ref.read(cartControllerProvider)?.restaurantName ?? '';
      final replace = await showConfirmDialog(
        context,
        title: 'Start a new order?',
        message:
            'Your order has items from $current. Reordering will clear '
            'them.',
        confirmLabel: 'Start new order',
      );
      if (!replace) return;
      ok = actions.reorder(detail, replace: true);
    }
    Prime29Haptics.success();
    if (context.mounted) unawaited(const CartRoute().push<void>(context));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final o = detail.order;
    final now = ref.watch(clockProvider)();
    final summary = o.orderItems
        .map((i) => '${i.quantity}× ${i.nameSnapshot}')
        .join(', ');
    return SizedBox(
      width: 250,
      child: PcdCard(
        padding: EdgeInsets.all(s.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                LogoAvatar(
                  url: detail.place.logoPath == null
                      ? null
                      : mediaUrl(detail.place.logoPath, width: 120),
                  name: detail.place.restaurantName,
                  size: 48,
                ),
                SizedBox(width: s.s2 + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        detail.place.restaurantName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleS.copyWith(fontSize: 14),
                      ),
                      Text(
                        '${UsFormat.day(o.createdAt, now: now)} · '
                        '${Money(o.totalCents).format()}',
                        style: t.bodyS.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: s.s2 + 2),
            Expanded(
              child: Text(
                summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.bodyS.copyWith(color: c.soft, height: 1.45),
              ),
            ),
            PillButton(
              label: 'Reorder',
              height: 40,
              expand: true,
              onPressed: () => unawaited(_reorder(context, ref)),
            ),
          ],
        ),
      ),
    );
  }
}
