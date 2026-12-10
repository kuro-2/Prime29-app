import 'package:customer/app/providers.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'discovery_providers.g.dart';

/// A restaurant with its best location for the current address and mode.
class RestaurantListing {
  const new({
    required this.restaurant,
    required this.location,
    required this.spot,
    this.offers = const [],
  });

  final Restaurant restaurant;
  final Location location;
  final DiscoveredLocation spot;
  final List<Offer> offers;

  /// The headline offer for the card.
  String? get offerLabel => offers.isEmpty ? null : offers.first.name;

  double? get rating => location.ratingAvg;

  /// "Pizza · 25–35 min · $1.99 delivery · 1.2 mi"
  String meta(FulfillmentMode mode) {
    final parts = <String>[
      if (restaurant.cuisine.isNotEmpty) restaurant.cuisine.first,
      UsFormat.eta(spot.etaMin, spot.etaMax),
      if (mode == FulfillmentMode.delivery && spot.deliveryFeeCents == 0)
        'Free delivery'
      else if (mode == FulfillmentMode.delivery &&
          spot.deliveryFeeCents != null)
        '${Money(spot.deliveryFeeCents!).format()} delivery',
      UsFormat.miles(spot.distanceMiles),
    ];
    return parts.join(' · ');
  }

  /// null when open; otherwise "Opens 11:00 AM" / "Closed".
  String? closedLabel(DateTime now) {
    if (spot.isOpen) return null;
    final next = spot.nextOpenAt;
    return next == null ? 'Closed' : UsFormat.opens(next, now: now);
  }
}

enum HomeSort {
  recommended('Recommended'),
  fastest('Fastest'),
  distance('Distance'),
  rating('Rating');

  new(this.label);
  final String label;
}

@Riverpod(keepAlive: true)
Future<List<Restaurant>> liveRestaurants(Ref ref) async =>
    (await ref.watch(restaurantRepositoryProvider).listRestaurants()).orThrow;

@riverpod
Future<List<Offer>> activeOffers(Ref ref) async =>
    (await ref.watch(discoveryRepositoryProvider).offers()).orThrow;

/// Restaurants serving the current address in the current mode, open first.
@riverpod
Future<List<RestaurantListing>> nearby(Ref ref) async {
  final f = ref.watch(fulfillmentProvider);
  final address = f.address;
  if (address == null) return const [];
  final spots =
      (await ref
              .watch(discoveryRepositoryProvider)
              .discover(lat: address.lat, lng: address.lng, mode: f.mode))
          .orThrow;
  final restaurants = {
    for (final r in await ref.watch(liveRestaurantsProvider.future)) r.id: r,
  };
  final offers = await ref.watch(activeOffersProvider.future);
  final seen = <String>{};
  final out = <RestaurantListing>[];
  for (final s in spots) {
    // One card per restaurant: its best (first-ranked) location.
    if (!seen.add(s.restaurantId)) continue;
    final r = restaurants[s.restaurantId];
    if (r == null) continue;
    final loc = r.locations.where((l) => l.id == s.locationId).firstOrNull;
    if (loc == null) continue;
    out.add(
      RestaurantListing(
        restaurant: r,
        location: loc,
        spot: s,
        offers: [
          for (final o in offers)
            if (o.restaurantId == r.id && o.modes.contains(f.mode)) o,
        ],
      ),
    );
  }
  return out;
}

@riverpod
class HomeSortChoice extends _$HomeSortChoice {
  @override
  HomeSort build() => HomeSort.recommended;

  void set(HomeSort sort) {
    if (sort != state) state = sort;
  }
}

/// Pure sort used by Home (open restaurants always first).
List<RestaurantListing> sortListings(
  List<RestaurantListing> list,
  HomeSort sort,
) {
  int byOpen(RestaurantListing a, RestaurantListing b) =>
      (b.spot.isOpen ? 1 : 0) - (a.spot.isOpen ? 1 : 0);
  return [...list]..sort((a, b) {
    final open = byOpen(a, b);
    if (open != 0) return open;
    return switch (sort) {
      HomeSort.recommended =>
        // Offers and rating lift; distance breaks ties.
        (b.offers.length - a.offers.length) != 0
            ? b.offers.length - a.offers.length
            : ((b.rating ?? 0) - (a.rating ?? 0)).sign.toInt() != 0
            ? ((b.rating ?? 0) - (a.rating ?? 0)).sign.toInt()
            : a.spot.distanceMiles.compareTo(b.spot.distanceMiles),
      HomeSort.fastest => a.spot.etaMin.compareTo(b.spot.etaMin),
      HomeSort.distance => a.spot.distanceMiles.compareTo(b.spot.distanceMiles),
      HomeSort.rating => (b.rating ?? 0).compareTo(a.rating ?? 0),
    };
  });
}

/// Customer's saved addresses (empty for guests).
@riverpod
Future<List<Address>> savedAddresses(Ref ref) async {
  if (ref.watch(currentUserProvider) == null) return const [];
  return (await ref.watch(discoveryRepositoryProvider).myAddresses()).orThrow;
}
