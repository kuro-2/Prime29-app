import 'dart:math' as math;

import 'package:customer/app/providers.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/discovery/application/discovery_providers.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'restaurant_providers.g.dart';

/// One scroll section of the menu (a category, or "Popular").
class MenuSection {
  const new({
    required this.id,
    required this.title,
    required this.items,
    this.description,
    this.unavailableLabel,
  });

  final String id;
  final String title;
  final String? description;
  final List<MenuItem> items;

  /// Set when the section's menu is not orderable now, e.g.
  /// "Available from 11:00 AM".
  final String? unavailableLabel;
}

/// Everything the restaurant page needs.
class RestaurantPageData {
  const new({
    required this.restaurant,
    required this.location,
    required this.status,
    required this.sections,
    required this.mode,
    this.spot,
    this.offers = const [],
    this.programName,
    this.pointsPerDollar,
    this.upsellIds = const [],
  });

  final Restaurant restaurant;
  final Location location;
  final LocationStatus status;
  final List<MenuSection> sections;
  final FulfillmentMode mode;

  /// null when the location does not serve the address in this mode.
  final DiscoveredLocation? spot;
  final List<Offer> offers;
  final String? programName;
  final double? pointsPerDollar;
  final List<String> upsellIds;

  bool get servesAddress => spot != null;

  MenuItem? item(String id) {
    for (final s in sections) {
      for (final i in s.items) {
        if (i.id == id) return i;
      }
    }
    return null;
  }

  /// Unavailable label for an item, or null when orderable now.
  String? unavailableFor(String itemId) {
    for (final s in sections) {
      if (s.items.any((i) => i.id == itemId)) return s.unavailableLabel;
    }
    return null;
  }

  List<MenuItem> get upsells => [
    for (final id in upsellIds)
      if (item(id) case final i? when unavailableFor(id) == null) i,
  ];
}

/// Builds sections: "Popular" first, then categories of the active menus,
/// then categories of menus that are not available right now.
List<MenuSection> buildSections(
  List<Menu> menus,
  Set<String> activeMenuIds,
  DateTime now,
) {
  final active = menus.where((m) => activeMenuIds.contains(m.id)).toList()
    ..sort((a, b) => a.position.compareTo(b.position));
  final later = menus.where((m) => !activeMenuIds.contains(m.id)).toList()
    ..sort((a, b) => a.position.compareTo(b.position));
  final seenItems = <String>{};
  final popular = <MenuItem>[
    for (final m in active)
      for (final c in m.categories)
        for (final i in c.items)
          if (i.badges.contains('Popular') && seenItems.add(i.id)) i,
  ];
  return [
    if (popular.isNotEmpty)
      MenuSection(
        id: 'popular',
        title: 'Popular',
        items: popular.take(6).toList(),
      ),
    for (final m in active)
      for (final c in m.categories)
        if (c.items.isNotEmpty)
          MenuSection(
            id: c.id,
            title: c.name,
            description: c.description,
            items: c.items,
          ),
    for (final m in later)
      for (final c in m.categories)
        if (c.items.isNotEmpty)
          MenuSection(
            id: c.id,
            title: '${c.name} · ${m.name}',
            description: c.description,
            items: c.items,
            unavailableLabel: _availableFrom(m, now),
          ),
  ];
}

String _availableFrom(Menu m, DateTime now) {
  for (var d = 0; d < 7; d++) {
    final day = DateTime(now.year, now.month, now.day + d);
    final ranges =
        m.menuSchedules.where((s) => s.weekday == day.weekday % 7).toList()
          ..sort((a, b) => a.starts.compareTo(b.starts));
    for (final s in ranges) {
      final p = s.starts.split(':');
      final start = DateTime(
        day.year,
        day.month,
        day.day,
        int.parse(p[0]),
        int.parse(p[1]),
      );
      if (start.isAfter(now)) {
        return d == 0
            ? 'Available from ${UsFormat.time(start)}'
            : 'Available ${UsFormat.dayTime(start, now: now)}';
      }
    }
  }
  return 'Not available right now';
}

double _miles(double lat1, double lng1, double lat2, double lng2) {
  const r = 3958.8;
  double rad(double d) => d * math.pi / 180;
  final a =
      math.pow(math.sin(rad(lat2 - lat1) / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(rad(lng2 - lng1) / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

@riverpod
Future<Restaurant> restaurantBySlug(Ref ref, String slug) async {
  final cached = (await ref.watch(liveRestaurantsProvider.future))
      .where((r) => r.slug == slug)
      .firstOrNull;
  if (cached != null) return cached;
  return (await ref.watch(restaurantRepositoryProvider).getRestaurant(slug))
      .orThrow;
}

@riverpod
Future<RestaurantPageData> restaurantPage(Ref ref, String slug) async {
  final restaurant = await ref.watch(restaurantBySlugProvider(slug).future);
  final f = ref.watch(fulfillmentProvider);
  final now = ref.watch(clockProvider)();
  final discovery = ref.watch(discoveryRepositoryProvider);

  // Best location: the one discovery chose for this address, else nearest.
  final listing = (await ref.watch(nearbyProvider.future))
      .where((l) => l.restaurant.id == restaurant.id)
      .firstOrNull;
  if (restaurant.locations.isEmpty) {
    throw const NotFoundFailure('This restaurant has no open locations yet.');
  }
  final address = f.address;
  // Keep the cart's location while the cart belongs to this restaurant.
  final cartLocationId = ref.read(cartControllerProvider)?.locationId;
  final cartLocation = restaurant.locations
      .where((l) => l.id == cartLocationId)
      .firstOrNull;
  final location =
      cartLocation ??
      listing?.location ??
      (address == null
          ? restaurant.locations.first
          : ([...restaurant.locations]..sort(
                  (a, b) => _miles(
                    address.lat,
                    address.lng,
                    a.lat,
                    a.lng,
                  ).compareTo(_miles(address.lat, address.lng, b.lat, b.lng)),
                ))
                .first);

  // Menu edits, sold-out changes and pause/busy show up live.
  final live = ref
      .watch(restaurantRepositoryProvider)
      .liveChanges(restaurantId: restaurant.id, locationId: location.id)
      .listen((_) => ref.invalidateSelf());
  ref.onDispose(live.cancel);

  final results = await Future.wait([
    ref
        .watch(restaurantRepositoryProvider)
        .getMenus(restaurantId: restaurant.id, locationId: location.id),
    discovery.activeMenuIds(location.id),
    discovery.status(location.id),
    discovery.loyaltyProgram(restaurant.id),
    discovery.upsellItemIds(restaurant.id),
  ]);
  final menus = (results[0] as Result<List<Menu>>).orThrow;
  final activeIds = (results[1] as Result<Set<String>>).orThrow;
  final status = (results[2] as Result<LocationStatus>).orThrow;
  final program =
      (results[3]
              as Result<({String id, String name, double pointsPerDollar})?>)
          .valueOrNull;
  final upsells = (results[4] as Result<List<String>>).valueOrNull ?? const [];

  return RestaurantPageData(
    restaurant: restaurant,
    location: location,
    status: status,
    mode: f.mode,
    spot: listing?.spot,
    sections: buildSections(menus, activeIds, now),
    offers: listing?.offers ?? const [],
    programName: program?.name,
    pointsPerDollar: program?.pointsPerDollar,
    upsellIds: upsells,
  );
}
