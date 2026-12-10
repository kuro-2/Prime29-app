import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/discovery/application/discovery_providers.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/location/presentation/address_sheet.dart';
import 'package:customer/features/location/presentation/fulfillment_header.dart';
import 'package:customer/features/search/application/search_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// DESIGN.md §8.2: sticky fulfillment header, greeting, cuisine chips,
/// offers and the sortable "Near you" list. "Order again" joins in P5.
class HomeScreen extends ConsumerWidget {
  const new({super.key});

  static const List<(String, IconData)> cuisines = [
    ('Pizza', Prime29Icons.pizza),
    ('Burgers', Prime29Icons.burger),
    ('Mexican', Prime29Icons.mexican),
    ('Italian', Prime29Icons.bowl),
    ('Dessert', Prime29Icons.dessert),
    ('Coffee', Prime29Icons.coffee),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final pad = s.screenPadding(MediaQuery.sizeOf(context).width);
    final user = ref.watch(currentUserProvider);
    final now = ref.watch(clockProvider)();
    final f = ref.watch(fulfillmentProvider);
    final nearby = ref.watch(nearbyProvider);
    final sort = ref.watch(homeSortChoiceProvider);
    final firstName = (user?.userMetadata?['full_name'] as String?)
        ?.split(' ')
        .first;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(liveRestaurantsProvider)
            ..invalidate(activeOffersProvider)
            ..invalidate(nearbyProvider);
          await ref.read(nearbyProvider.future);
        },
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              titleSpacing: pad,
              title: Row(
                children: [
                  Expanded(
                    child: Text('Prime29', style: context.text.displayS),
                  ),
                  Prime29IconButton(
                    icon: Prime29Icons.account,
                    semanticLabel: user == null ? 'Sign in' : 'Account',
                    onPressed: () => const AccountRoute().push<void>(context),
                  ),
                ],
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _HeaderDelegate(
                padding: pad,
                textScale: MediaQuery.textScalerOf(context).scale(1),
                space: s,
                color: context.tokens.paper,
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              sliver: SliverList.list(
                children: [
                  SizedBox(height: s.s4),
                  Text(
                    firstName == null
                        ? UsFormat.greeting(now)
                        : '${UsFormat.greeting(now)}, $firstName',
                    style: context.text.titleL,
                  ),
                  SizedBox(height: s.s4),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: s.touchTarget,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: pad),
                  itemCount: cuisines.length,
                  separatorBuilder: (_, _) => SizedBox(width: s.s2),
                  itemBuilder: (context, i) {
                    final (label, icon) = cuisines[i];
                    return Prime29Chip(
                      label: label,
                      icon: icon,
                      selected: false,
                      onSelected: (_) {
                        ref
                            .read(searchFilterStateProvider.notifier)
                            .set(
                              SearchFilters(cuisines: {label.toLowerCase()}),
                            );
                        const SearchRoute().go(context);
                      },
                    );
                  },
                ),
              ),
            ),
            ...switch (nearby) {
              AsyncData(:final value) => _content(
                context,
                ref,
                value,
                sort,
                f,
                now,
              ),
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
                    separatorBuilder: (_, _) => SizedBox(height: s.section),
                    itemBuilder: (_, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Skeleton(radius: context.radius.rM),
                        ),
                        SizedBox(height: s.s3),
                        const Skeleton(width: 180),
                        SizedBox(height: s.s2),
                        const Skeleton(width: 240, height: 12),
                      ],
                    ),
                  ),
                ),
              ],
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    List<RestaurantListing> list,
    HomeSort sort,
    FulfillmentState f,
    DateTime now,
  ) {
    final s = context.space;
    final pad = s.screenPadding(MediaQuery.sizeOf(context).width);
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
    ].take(3).toList();
    final sorted = sortListings(list, sort);
    return [
      if (offers.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, s.section, pad, 0),
            child: const SectionHeader(title: 'Offers'),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: s.s16 * 1.75,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: pad),
              itemCount: offers.length,
              separatorBuilder: (_, _) => SizedBox(width: s.cardGap),
              itemBuilder: (context, i) {
                final (offer, listing) = offers[i];
                return _OfferCard(
                  offer: offer,
                  restaurant: listing.restaurant.name,
                  onTap: () =>
                      RestaurantRoute(slug: listing.restaurant.slug)
                          .push<void>(context),
                );
              },
            ),
          ),
        ),
      ],
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(pad, s.section, pad, s.s2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  f.isDelivery ? 'Delivering to you' : 'Near you',
                  style: context.text.titleM,
                ),
              ),
              PopupMenuButton<HomeSort>(
                tooltip: 'Sort restaurants',
                initialValue: sort,
                onSelected: ref.read(homeSortChoiceProvider.notifier).set,
                itemBuilder: (_) => [
                  for (final o in HomeSort.values)
                    PopupMenuItem(value: o, child: Text(o.label)),
                ],
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: s.touchTarget),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(sort.label, style: context.text.label),
                      Icon(Prime29Icons.chevronDown, size: s.s4),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(pad, 0, pad, s.s16),
        sliver: SliverList.separated(
          itemCount: sorted.length,
          separatorBuilder: (_, _) => SizedBox(height: s.section),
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
}

class _OfferCard extends StatelessWidget {
  const new({
    required this.offer,
    required this.restaurant,
    required this.onTap,
  });

  final Offer offer;
  final String restaurant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return SizedBox(
      width: s.s16 * 4,
      child: Material(
        color: c.tomatoTint,
        borderRadius: context.radius.rM,
        child: InkWell(
          borderRadius: context.radius.rM,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(s.cardInset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(Prime29Icons.tag, color: c.tomato),
                Text(
                  offer.name,
                  style: context.text.titleS,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  offer.minSubtotalCents > 0
                      ? '$restaurant · on '
                            '${Money(offer.minSubtotalCents).formatCompact()}+'
                      : restaurant,
                  style: context.text.bodyS.copyWith(color: c.inkMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sticky fulfillment header that collapses to the address row on scroll.
class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  new({
    required this.padding,
    required this.textScale,
    required this.space,
    required this.color,
  });

  final double padding;
  final double textScale;
  final Prime29Space space;
  final Color color;

  double get _scale => textScale.clamp(1, 1.6);

  @override
  double get maxExtent =>
      (space.segmentedHeight + space.s3 + space.touchTarget) * _scale +
      space.s4;

  @override
  double get minExtent => space.touchTarget * _scale + space.s2;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final compact = shrinkOffset > (maxExtent - minExtent) / 2;
    return Material(
      color: color,
      elevation: overlaps ? 1 : 0,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.bottomCenter,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Padding(
            padding: EdgeInsets.fromLTRB(padding, space.s1, padding, space.s1),
            child: FulfillmentHeader(compact: compact),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_HeaderDelegate old) =>
      old.padding != padding ||
      old.textScale != textScale ||
      old.color != color;
}
