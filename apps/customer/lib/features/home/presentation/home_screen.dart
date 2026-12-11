import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/discovery/application/discovery_providers.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/location/presentation/address_sheet.dart';
import 'package:customer/features/location/presentation/fulfillment_header.dart';
import 'package:customer/features/pip/application/pip_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Customer home in the "Pip" layout: location row, Pip's stage, search
/// pill, swipeable deals, category circles and the sortable restaurant
/// list.
class HomeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Selected category; null = All.
  String? _cuisine;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final pad = s.screenPadding(MediaQuery.sizeOf(context).width);
    final user = ref.watch(currentUserProvider);
    final now = ref.watch(clockProvider)();
    final f = ref.watch(fulfillmentProvider);
    final nearby = ref.watch(nearbyProvider);
    final pip = ref.watch(pipControllerProvider);
    final firstName = (user?.userMetadata?['full_name'] as String?)
        ?.split(' ')
        .first;

    final where = f.address == null
        ? 'Choose an address'
        : (f.addressLabel ?? f.address!.shortLine);
    final when = f.scheduledFor == null
        ? 'ASAP'
        : UsFormat.dayTime(f.scheduledFor!, now: now);
    final (line, mood) = switch (nearby) {
      _ when pip != null => (pip.text, pip.mood),
      AsyncError() => (
        "Hmm, I can't reach the kitchen. Try again?",
        PipMood.sorry,
      ),
      _ when !f.hasAddress => (
        'Where should we bring it? Add your address!',
        PipMood.happy,
      ),
      _ => (
        firstName == null
            ? 'Hey! What are we craving today?'
            : 'Hey $firstName! What are we craving today?',
        PipMood.happy,
      ),
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref
              ..invalidate(liveRestaurantsProvider)
              ..invalidate(activeOffersProvider)
              ..invalidate(nearbyProvider);
            await ref.read(nearbyProvider.future);
          },
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, s.s2, pad, 0),
                sliver: SliverList.list(
                  children: [
                    LocationRow(
                      title: '${f.isDelivery ? 'Delivery' : 'Pickup'} · $where',
                      trailing: when,
                      onTap: () => _showFulfillment(context),
                    ),
                    SizedBox(height: s.s2),
                    PipStage(
                      message: line,
                      mood: mood,
                      celebrate: pip?.beat ?? 0,
                    ),
                    SizedBox(height: s.s3),
                    SearchPill(
                      hint: 'Search restaurants or dishes',
                      onTap: () => const SearchRoute().go(context),
                    ),
                  ],
                ),
              ),
              ...switch (nearby) {
                AsyncData(:final value) => _content(context, value, f, now),
                AsyncError(:final error) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Prime29Icons.warning,
                      title: 'Something went wrong',
                      message: error is AppFailure
                          ? error.message
                          : "We couldn't load restaurants. Check your "
                                'connection.',
                      actionLabel: 'Try again',
                      onAction: () => ref.invalidate(nearbyProvider),
                    ),
                  ),
                ],
                _ => [
                  SliverPadding(
                    padding: EdgeInsets.all(pad),
                    sliver: SliverList.separated(
                      itemCount: 3,
                      separatorBuilder: (_, _) => SizedBox(height: s.s4),
                      itemBuilder: (_, _) => AspectRatio(
                        aspectRatio: 1.6,
                        child: Skeleton(radius: context.radius.rM),
                      ),
                    ),
                  ),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showFulfillment(BuildContext context) => showPrime29Sheet<void>(
    context,
    builder: (context) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.space.s4,
          0,
          context.space.s4,
          context.space.s4,
        ),
        child: const FulfillmentHeader(),
      ),
    ),
  );

  List<Widget> _content(
    BuildContext context,
    List<RestaurantListing> list,
    FulfillmentState f,
    DateTime now,
  ) {
    final s = context.space;
    final pad = s.screenPadding(MediaQuery.sizeOf(context).width);
    final sort = ref.watch(homeSortChoiceProvider);
    if (!f.hasAddress) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Prime29Icons.location,
            title: 'Where should we bring it?',
            message: 'Add your address to see restaurants near you.',
            actionLabel: 'Add address',
            onAction: () => showAddressSheet(context),
          ),
        ),
      ];
    }
    if (list.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: f.isDelivery ? Prime29Icons.delivery : Prime29Icons.store,
            title: f.isDelivery
                ? 'No delivery here yet'
                : 'Nothing nearby for pickup',
            message: f.isDelivery
                ? 'No restaurants deliver to this address yet. Try pickup or '
                      'another address.'
                : 'No restaurants within 15 miles. Try another address.',
            actionLabel: f.isDelivery ? 'Switch to pickup' : 'Change address',
            onAction: f.isDelivery
                ? () => ref
                      .read(fulfillmentProvider.notifier)
                      .setMode(FulfillmentMode.pickup)
                : () => showAddressSheet(context),
          ),
        ),
      ];
    }
    final offers = [
      for (final l in list)
        for (final o in l.offers) (o, l),
    ].take(5).toList();
    final cuisines = <String>{
      for (final l in list) ...l.restaurant.cuisine.take(1),
    }.toList();
    final filtered = _cuisine == null
        ? list
        : [
            for (final l in list)
              if (l.restaurant.cuisine.any(
                (c) => c.toLowerCase() == _cuisine!.toLowerCase(),
              ))
                l,
          ];
    final sorted = sortListings(filtered, sort);
    return [
      if (offers.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: s.s4),
            child: _OfferCarousel(offers: offers, padding: pad),
          ),
        ),
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: s.s4),
          child: SizedBox(
            height: 80,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: pad - 4),
              children: [
                CategoryCircle(
                  label: 'All',
                  icon: Prime29Icons.star,
                  selected: _cuisine == null,
                  onTap: () => setState(() => _cuisine = null),
                ),
                for (final c in cuisines)
                  CategoryCircle(
                    label: _title(c),
                    art: foodKindFor(c),
                    selected: _cuisine == c,
                    onTap: () => setState(() => _cuisine = c),
                  ),
              ],
            ),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(pad, s.s4, pad, s.s3),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    f.isDelivery ? 'Popular near you' : 'Pick up nearby',
                    style: context.text.titleM,
                  ),
                ),
              ),
              PillButton(
                label: 'Sort',
                icon: Prime29Icons.filter,
                onPressed: () async {
                  final picked = await showChoiceSheet<HomeSort>(
                    context,
                    title: 'Sort by',
                    options: HomeSort.values,
                    selected: sort,
                    labelOf: (o) => o.label,
                  );
                  if (picked != null) {
                    ref.read(homeSortChoiceProvider.notifier).set(picked);
                  }
                },
              ),
            ],
          ),
        ),
      ),
      if (sorted.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(pad),
            child: Text(
              'Nothing in ${_title(_cuisine ?? '')} near you yet.',
              style: context.text.bodyM.copyWith(
                color: context.tokens.inkMuted,
              ),
            ),
          ),
        ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(pad, 0, pad, s.s8),
        sliver: SliverList.separated(
          itemCount: sorted.length,
          separatorBuilder: (_, _) => SizedBox(height: s.s4),
          itemBuilder: (context, i) {
            final l = sorted[i];
            return RestaurantCard(
              name: l.restaurant.name,
              meta: l.meta(f.mode),
              coverUrl: mediaUrl(l.restaurant.coverUrl, width: 800),
              logoUrl: mediaUrl(l.restaurant.logoUrl, width: 120),
              offer: l.offerLabel,
              rating: l.rating?.toStringAsFixed(1),
              closedLabel: l.closedLabel(now),
              onTap: () =>
                  RestaurantRoute(slug: l.restaurant.slug).push<void>(context),
            );
          },
        ),
      ),
    ];
  }

  static String _title(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Swipeable offer heroes with dot indicators.
class _OfferCarousel extends StatefulWidget {
  const new({required this.offers, required this.padding});

  final List<(Offer, RestaurantListing)> offers;
  final double padding;

  @override
  State<_OfferCarousel> createState() => _OfferCarouselState();
}

class _OfferCarouselState extends State<_OfferCarousel> {
  final _controller = ScrollController();
  int _index = 0;

  static const _cardWidth = 306.0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final gap = context.space.s3;
      final i = (_controller.offset / (_cardWidth + gap)).round().clamp(
        0,
        widget.offers.length - 1,
      );
      if (i != _index) setState(() => _index = i);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    const tones = OfferTone.values;
    return Column(
      children: [
        SizedBox(
          height: 168,
          child: ListView.separated(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: widget.padding),
            physics: const BouncingScrollPhysics(),
            itemCount: widget.offers.length,
            separatorBuilder: (_, _) => SizedBox(width: s.s3),
            itemBuilder: (context, i) {
              final (offer, listing) = widget.offers[i];
              final min = offer.minSubtotalCents;
              return OfferHeroCard(
                title: offer.name,
                subtitle: min > 0
                    ? '${listing.restaurant.name} · on '
                          '${Money(min).formatCompact()}+ orders'
                    : listing.restaurant.name,
                actionLabel: 'Order now',
                tone: tones[i % tones.length],
                art: foodKindFor(
                  '${offer.name} ${listing.restaurant.cuisine.join(' ')}',
                ),
                onTap: () =>
                    RestaurantRoute(slug: listing.restaurant.slug)
                        .push<void>(context),
              );
            },
          ),
        ),
        if (widget.offers.length > 1) ...[
          SizedBox(height: s.s3),
          PageDots(count: widget.offers.length, index: _index),
        ],
      ],
    );
  }
}
