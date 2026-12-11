import 'dart:async';

import 'package:customer/app/main_shell.dart';
import 'package:customer/app/providers.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/location/presentation/time_sheet.dart';
import 'package:customer/features/pip/application/pip_controller.dart';
import 'package:customer/features/restaurant/application/restaurant_providers.dart';
import 'package:customer/features/restaurant/presentation/add_to_cart.dart';
import 'package:customer/features/restaurant/presentation/item_sheet.dart';
import 'package:customer/features/restaurant/presentation/restaurant_info_sheet.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Restaurant menu: collapsing cover, info block, Pip's stage, sticky
/// category tabs that follow the scroll, and each section as a grid of food
/// cards whose "Add +" turns into a bag stepper.
class RestaurantScreen extends ConsumerWidget {
  const new({required this.slug, this.openItemId, super.key});

  final String slug;

  /// Opens this item's sheet once loaded (from a dish search result).
  final String? openItemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(restaurantPageProvider(slug));
    return switch (page) {
      AsyncData(:final value) => _RestaurantView(
        data: value,
        openItemId: openItemId,
      ),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Prime29Icons.store,
          title: "We couldn't open this restaurant",
          message: error is AppFailure ? error.message : 'Please try again.',
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(restaurantPageProvider(slug)),
        ),
      ),
      _ => const _RestaurantSkeleton(),
    };
  }
}

class _RestaurantView extends ConsumerStatefulWidget {
  const new({required this.data, this.openItemId});

  final RestaurantPageData data;
  final String? openItemId;

  @override
  ConsumerState<_RestaurantView> createState() => _RestaurantViewState();
}

class _RestaurantViewState extends ConsumerState<_RestaurantView> {
  final _scroll = ScrollController();
  final _sectionKeys = <String, GlobalKey>{};
  final _tabKeys = <String, GlobalKey>{};
  String? _active;
  bool _collapsed = false;
  bool _jumping = false;
  MenuSort _sort = MenuSort.recommended;

  static const _coverHeight = 220.0;

  RestaurantPageData get data => widget.data;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _active = data.sections.firstOrNull?.id;
    final open = widget.openItemId;
    if (open != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final item = data.item(open);
        if (item != null && mounted) unawaited(_openItem(item));
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double get _pinnedExtent =>
      MediaQuery.paddingOf(context).top +
      kToolbarHeight +
      context.space.touchTarget +
      context.space.s2;

  double? _offsetOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box == null || !box.attached) return null;
    return RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
  }

  void _onScroll() {
    final collapsed =
        _scroll.offset > _coverHeight - kToolbarHeight - context.space.s6;
    if (collapsed != _collapsed) setState(() => _collapsed = collapsed);
    if (_jumping) return;
    var current = data.sections.firstOrNull?.id;
    for (final section in data.sections) {
      final top = _offsetOf(_sectionKeys[section.id]!);
      if (top != null && top - _pinnedExtent <= _scroll.offset + 1) {
        current = section.id;
      }
    }
    if (current != _active) {
      setState(() => _active = current);
      _revealTab(current);
    }
  }

  void _revealTab(String? id) {
    final ctx = _tabKeys[id]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.5,
      duration: context.reduceMotion
          ? Duration.zero
          : context.motion.base.duration,
    );
  }

  Future<void> _jumpTo(String id) async {
    final top = _offsetOf(_sectionKeys[id]!);
    if (top == null) return;
    Prime29Haptics.selection();
    setState(() {
      _active = id;
      _jumping = true;
    });
    _revealTab(id);
    final target = (top - _pinnedExtent).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    if (context.reduceMotion) {
      _scroll.jumpTo(target);
    } else {
      await _scroll.animateTo(
        target,
        duration: context.motion.gentle.duration,
        curve: context.motion.gentle.curve,
      );
    }
    if (mounted) setState(() => _jumping = false);
  }

  Future<void> _openItem(MenuItem item, {String? heroTag}) =>
      showItemSheet(context, data: data, item: item, heroTag: heroTag);

  Future<void> _quickAdd(BuildContext tileContext, MenuItem item) async {
    final config = ItemConfig.withDefaults(item);
    if (!config.isValid) {
      await _openItem(item);
      return;
    }
    final from = centerOf(tileContext);
    await addLineToCart(
      context,
      ref,
      data,
      lineFromConfig(
        config,
        lineId: ref.read(cartControllerProvider.notifier).newLineId(),
        quantity: 1,
      ),
      from: from,
      thumbnail: FoodImage(
        url: mediaUrl(item.imagePath, width: 160),
        fallbackLabel: item.name,
        aspectRatio: 1,
      ),
    );
  }

  /// Takes one of [item] out of the bag (newest line first).
  void _removeOne(MenuItem item) {
    final lines = ref.read(cartControllerProvider)?.lines ?? const [];
    final line = lines.where((l) => l.itemId == item.id).lastOrNull;
    if (line == null) return;
    Prime29Haptics.selection();
    ref
        .read(cartControllerProvider.notifier)
        .setQuantity(line.lineId, line.quantity - 1);
  }

  List<MenuItem> _sorted(List<MenuItem> items) => switch (_sort) {
    MenuSort.recommended => items,
    MenuSort.priceLow => [
      ...items,
    ]..sort((a, b) => a.priceCents.compareTo(b.priceCents)),
    MenuSort.priceHigh => [
      ...items,
    ]..sort((a, b) => b.priceCents.compareTo(a.priceCents)),
    MenuSort.calories => [
      ...items,
    ]..sort((a, b) => (a.calories ?? 1 << 30).compareTo(b.calories ?? 1 << 30)),
  };

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final width = MediaQuery.sizeOf(context).width;
    final pad = s.screenPadding(width);
    final columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
    final r = data.restaurant;
    final cart = ref.watch(cartControllerProvider);
    final inBag = <String, int>{};
    if (cart != null && cart.restaurantId == r.id) {
      for (final l in cart.lines) {
        inBag[l.itemId] = (inBag[l.itemId] ?? 0) + l.quantity;
      }
    }
    final pip = ref.watch(pipControllerProvider);
    final popular = data.sections
        .expand((sec) => sec.items)
        .where((i) => i.badges.contains('Popular'))
        .firstOrNull;
    final now = ref.read(clockProvider)();
    for (final section in data.sections) {
      _sectionKeys.putIfAbsent(section.id, GlobalKey.new);
      _tabKeys.putIfAbsent(section.id, GlobalKey.new);
    }
    final iconBg = _collapsed ? null : c.surface;

    return Scaffold(
      bottomNavigationBar: cart == null || cart.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.only(top: s.s2),
                child: AppBagBar(cart: cart, barKey: menuBagKey),
              ),
            ),
      body: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: _coverHeight,
            leading: Padding(
              padding: EdgeInsets.all(s.s1),
              child: Prime29IconButton(
                icon: Prime29Icons.back,
                semanticLabel: 'Back',
                background: iconBg,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            title: AnimatedOpacity(
              opacity: _collapsed ? 1 : 0,
              duration: context.motion.quick.duration,
              child: Text(r.name),
            ),
            actions: [
              Prime29IconButton(
                icon: Prime29Icons.search,
                semanticLabel: 'Search the menu',
                background: iconBg,
                onPressed: () => showMenuSearch(context, data, _openItem),
              ),
              SizedBox(width: s.s1),
              Prime29IconButton(
                icon: Prime29Icons.share,
                semanticLabel: 'Share ${r.name}',
                background: iconBg,
                onPressed: () => unawaited(
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          '${r.name} on Prime29 — https://app.prime29.com/r/${r.slug}',
                    ),
                  ),
                ),
              ),
              SizedBox(width: s.s2),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: FoodImage(
                url: mediaUrl(r.coverUrl, width: 1200),
                fallbackLabel: r.name,
                aspectRatio: 0,
                borderRadius: BorderRadius.zero,
                semanticLabel: 'Food from ${r.name}',
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, s.s5, pad, s.s2),
            sliver: SliverToBoxAdapter(child: _InfoBlock(data: data)),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, s.s2, pad, s.s3),
            sliver: SliverToBoxAdapter(
              child: PipStage(
                message:
                    pip?.text ??
                    (popular == null
                        ? 'Welcome to ${r.name}! What sounds good?'
                        : 'Psst… the ${popular.name} is a crowd favorite.'),
                mood: pip?.mood ?? PipMood.happy,
                celebrate: pip?.beat ?? 0,
                trailing: PillButton(
                  label: 'Sort',
                  icon: Prime29Icons.filter,
                  onPressed: () async {
                    final picked = await showChoiceSheet<MenuSort>(
                      context,
                      title: 'Sort the menu',
                      options: MenuSort.values,
                      selected: _sort,
                      labelOf: (o) => o.label,
                    );
                    if (picked != null) setState(() => _sort = picked);
                  },
                ),
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabsDelegate(
              height: s.touchTarget + s.s2,
              color: c.paper,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pad, vertical: s.s1),
                itemCount: data.sections.length,
                separatorBuilder: (_, _) => SizedBox(width: s.s2),
                itemBuilder: (context, i) {
                  final section = data.sections[i];
                  return Prime29Chip(
                    key: _tabKeys[section.id],
                    label: section.title,
                    selected: section.id == _active,
                    onSelected: (_) => unawaited(_jumpTo(section.id)),
                  );
                },
              ),
            ),
          ),
          for (final section in data.sections)
            SliverToBoxAdapter(
              child: Padding(
                key: _sectionKeys[section.id],
                padding: EdgeInsets.fromLTRB(pad, s.s6, pad, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(section.title, style: context.text.titleM),
                    ),
                    if (section.description != null) ...[
                      SizedBox(height: s.s1),
                      Text(
                        section.description!,
                        style: context.text.bodyS.copyWith(color: c.inkMuted),
                      ),
                    ],
                    if (section.unavailableLabel != null) ...[
                      SizedBox(height: s.s1),
                      Text(
                        section.unavailableLabel!,
                        style: context.text.label.copyWith(color: c.inkSubtle),
                      ),
                    ],
                    SizedBox(height: s.s3),
                    GridView.builder(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: s.s3,
                        mainAxisSpacing: s.s3,
                        mainAxisExtent: _cardHeight(context),
                      ),
                      itemCount: section.items.length,
                      itemBuilder: (context, i) {
                        final item = _sorted(section.items)[i];
                        final tag = 'item-${section.id}-${item.id}';
                        final open = section.unavailableLabel == null;
                        return Builder(
                          builder: (tileContext) => FoodCard(
                            name: item.name,
                            price: _price(item),
                            calories: UsFormat.calories(
                              item.calories,
                              item.caloriesMax,
                            ),
                            imageUrl: mediaUrl(item.imagePath, width: 400),
                            tag: item.badges.firstOrNull,
                            soldOut: item.isSoldOut(now) || !open,
                            quantity: inBag[item.id] ?? 0,
                            heroTag: tag,
                            onTap: () =>
                                unawaited(_openItem(item, heroTag: tag)),
                            onAdd: () =>
                                unawaited(_quickAdd(tileContext, item)),
                            onRemove: () => _removeOne(item),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, s.s8, pad, s.s16 * 2),
            sliver: SliverToBoxAdapter(
              child: Text(
                [
                  if (r.showPriceDisclaimer) 'Prices may differ from in-store.',
                  _calorieNote,
                ].join(' '),
                style: context.text.bodyS.copyWith(color: c.inkSubtle),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Card height: image well + text block, grown for large text.
  double _cardHeight(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    // Name (2 lines) + price/calories (may wrap to 2 lines).
    return 116 + 12 * 2 + 44 + 8 + 12 + (36 + 22 + 18) * scale;
  }

  static const _calorieNote =
      'Calorie counts are for standard items. 2,000 calories a day is used '
      'for general nutrition advice, but calorie needs vary.';

  String _price(MenuItem item) {
    final base = Money(item.priceCents).format();
    return item.hasVariablePrice ? 'from $base' : base;
  }
}

class _InfoBlock extends ConsumerWidget {
  const new({required this.data});

  final RestaurantPageData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final c = context.tokens;
    final now = ref.watch(clockProvider)();
    final f = ref.watch(fulfillmentProvider);
    final r = data.restaurant;
    final loc = data.location;
    final status = data.status;
    final spot = data.spot;

    final rating = loc.ratingAvg == null
        ? null
        : '${loc.ratingAvg!.toStringAsFixed(1)} (${_count(loc.ratingCount)})';
    final meta = [
      ?rating,
      if (r.cuisine.isNotEmpty) r.cuisine.first,
      if (UsFormat.priceLevel(r.priceLevel).isNotEmpty)
        UsFormat.priceLevel(r.priceLevel),
    ].join(' · ');

    final statusText = status.isOpen
        ? (status.closesAt == null
              ? 'Open now'
              : 'Open until ${UsFormat.time(status.closesAt!)}')
        : status.nextOpenAt == null
        ? 'Closed'
        : 'Closed · ${UsFormat.opens(status.nextOpenAt!, now: now)}';

    final modeLine = spot == null
        ? null
        : f.isDelivery
        ? [
            'Delivery ${UsFormat.eta(spot.etaMin, spot.etaMax)}',
            if (spot.deliveryFeeCents == 0)
              'Free delivery'
            else if (spot.deliveryFeeCents != null)
              '${Money(spot.deliveryFeeCents!).format()} fee',
            if ((spot.deliveryMinCents ?? 0) > 0)
              '${Money(spot.deliveryMinCents!).formatCompact()} min',
          ].join(' · ')
        : [
            'Pickup ${UsFormat.eta(spot.etaMin, spot.etaMax)}',
            UsFormat.miles(spot.distanceMiles),
            loc.line1,
          ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(r.name, style: context.text.displayM),
        SizedBox(height: s.s2),
        Row(
          children: [
            if (rating != null) ...[
              Icon(Prime29Icons.starFill, size: 16, color: c.accent),
              SizedBox(width: s.s1),
            ],
            Expanded(
              child: Text(
                meta,
                semanticsLabel: rating == null ? null : 'Rated $meta',
                style: context.text.bodyM.copyWith(color: c.inkMuted),
              ),
            ),
          ],
        ),
        SizedBox(height: s.s1),
        Row(
          children: [
            Icon(
              status.isOpen ? Prime29Icons.checkCircle : Prime29Icons.clock,
              size: s.s4,
              color: status.isOpen ? c.basil : c.chili,
            ),
            SizedBox(width: s.s1),
            Flexible(
              child: Text(
                statusText,
                style: context.text.label.copyWith(
                  color: status.isOpen ? c.basil : c.chili,
                ),
              ),
            ),
            const Spacer(),
            QuietButton(
              label: 'More info',
              onPressed: () => showRestaurantInfo(context, data),
            ),
          ],
        ),
        if (modeLine != null)
          Text(modeLine, style: context.text.bodyM)
        else
          InfoBanner(
            tone: Tone.warning,
            message: f.isDelivery
                ? "${r.name} doesn't deliver to your address yet."
                : 'This location is far from your address.',
            actionLabel: f.isDelivery ? 'Switch to pickup' : null,
            onAction: f.isDelivery
                ? () => ref
                      .read(fulfillmentProvider.notifier)
                      .setMode(FulfillmentMode.pickup)
                : null,
          ),
        if (!status.isOpen && f.scheduledFor == null) ...[
          SizedBox(height: s.s3),
          InfoBanner(
            message: 'Closed right now — you can schedule for later.',
            actionLabel: 'Schedule',
            onAction: () => showTimeSheet(context, location: loc),
          ),
        ],
        if (data.offers.isNotEmpty) ...[
          SizedBox(height: s.s3),
          Wrap(
            spacing: s.s2,
            runSpacing: s.s2,
            children: [
              for (final o in data.offers)
                Prime29Tag(
                  label: o.name,
                  tone: Tone.accent,
                  icon: Prime29Icons.tag,
                ),
            ],
          ),
        ],
        if (data.programName != null) ...[
          SizedBox(height: s.s3),
          RewardsStrip(
            message: ref.watch(currentUserProvider) == null
                ? 'Join ${data.programName} — earn on this order'
                : 'Earn ${data.pointsPerDollar!.round()} pts per \$1 here',
          ),
        ],
      ],
    );
  }

  static String _count(int n) =>
      n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';
}

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  new({required this.height, required this.color, required this.child});

  final double height;
  final Color color;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      Material(color: color, elevation: overlaps ? 1 : 0, child: child);

  @override
  bool shouldRebuild(_TabsDelegate old) =>
      old.child != child || old.height != height || old.color != color;
}

class _RestaurantSkeleton extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: EdgeInsets.all(s.screenPhone),
        children: [
          const Skeleton(width: 220, height: 32),
          SizedBox(height: s.s3),
          const Skeleton(width: 180),
          SizedBox(height: s.s8),
          for (var i = 0; i < 5; i++) ...[
            const Skeleton(height: 96),
            SizedBox(height: s.s4),
          ],
        ],
      ),
    );
  }
}

/// Menu sort options from the design's sort sheet.
enum MenuSort {
  recommended('Recommended'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low'),
  calories('Calories: lowest first');

  new(this.label);
  final String label;
}
