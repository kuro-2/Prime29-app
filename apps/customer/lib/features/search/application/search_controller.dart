import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/features/discovery/application/discovery_providers.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'search_controller.g.dart';

/// Filters from PRD §4.3.
class SearchFilters {
  const new({
    this.cuisines = const {},
    this.priceLevels = const {},
    this.dietary = const {},
    this.minRating,
    this.maxDeliveryFeeCents,
    this.maxEtaMinutes,
    this.offersOnly = false,
    this.openNow = false,
  });

  final Set<String> cuisines;
  final Set<int> priceLevels;
  final Set<String> dietary;
  final double? minRating;
  final int? maxDeliveryFeeCents;
  final int? maxEtaMinutes;
  final bool offersOnly;
  final bool openNow;

  bool get isEmpty =>
      cuisines.isEmpty &&
      priceLevels.isEmpty &&
      dietary.isEmpty &&
      minRating == null &&
      maxDeliveryFeeCents == null &&
      maxEtaMinutes == null &&
      !offersOnly &&
      !openNow;

  int get count =>
      cuisines.length +
      priceLevels.length +
      dietary.length +
      (minRating == null ? 0 : 1) +
      (maxDeliveryFeeCents == null ? 0 : 1) +
      (maxEtaMinutes == null ? 0 : 1) +
      (offersOnly ? 1 : 0) +
      (openNow ? 1 : 0);

  SearchFilters copyWith({
    Set<String>? cuisines,
    Set<int>? priceLevels,
    Set<String>? dietary,
    double? Function()? minRating,
    int? Function()? maxDeliveryFeeCents,
    int? Function()? maxEtaMinutes,
    bool? offersOnly,
    bool? openNow,
  }) => SearchFilters(
    cuisines: cuisines ?? this.cuisines,
    priceLevels: priceLevels ?? this.priceLevels,
    dietary: dietary ?? this.dietary,
    minRating: minRating == null ? this.minRating : minRating(),
    maxDeliveryFeeCents: maxDeliveryFeeCents == null
        ? this.maxDeliveryFeeCents
        : maxDeliveryFeeCents(),
    maxEtaMinutes: maxEtaMinutes == null ? this.maxEtaMinutes : maxEtaMinutes(),
    offersOnly: offersOnly ?? this.offersOnly,
    openNow: openNow ?? this.openNow,
  );

  /// Applies every filter except dietary (needs a server lookup).
  bool matches(RestaurantListing l) {
    final r = l.restaurant;
    if (cuisines.isNotEmpty &&
        !r.cuisine.any((c) => cuisines.contains(c.toLowerCase()))) {
      return false;
    }
    if (priceLevels.isNotEmpty && !priceLevels.contains(r.priceLevel)) {
      return false;
    }
    if (minRating != null && (l.rating ?? 0) < minRating!) return false;
    final fee = l.spot.deliveryFeeCents;
    if (maxDeliveryFeeCents != null &&
        fee != null &&
        fee > maxDeliveryFeeCents!) {
      return false;
    }
    if (maxEtaMinutes != null && l.spot.etaMax > maxEtaMinutes!) return false;
    if (offersOnly && l.offers.isEmpty) return false;
    if (openNow && !l.spot.isOpen) return false;
    return true;
  }
}

@riverpod
class SearchQuery extends _$SearchQuery {
  @override
  String build() => '';

  void set(String q) {
    if (q != state) state = q;
  }
}

@riverpod
class SearchFilterState extends _$SearchFilterState {
  @override
  SearchFilters build() => const SearchFilters();

  void set(SearchFilters f) {
    if (!identical(f, state)) state = f;
  }

  void clear() => state = const SearchFilters();
}

@Riverpod(keepAlive: true)
class RecentSearches extends _$RecentSearches {
  static const _key = 'search.recent.v1';

  @override
  List<String> build() => ref.read(prefsProvider).getStringList(_key) ?? [];

  void add(String q) {
    final term = q.trim();
    if (term.length < 2) return;
    state = [
      term,
      ...state.where((s) => s.toLowerCase() != term.toLowerCase()),
    ].take(8).toList();
    unawaited(ref.read(prefsProvider).setStringList(_key, state));
  }

  void clear() {
    state = [];
    unawaited(ref.read(prefsProvider).remove(_key));
  }
}

/// A dish hit with the listing that serves it (null when out of area).
class DishResult {
  const new(this.hit, this.listing);

  final SearchHit hit;
  final RestaurantListing? listing;
}

class SearchResults {
  const new({required this.restaurants, required this.dishes});

  static const empty = SearchResults(restaurants: [], dishes: []);

  final List<RestaurantListing> restaurants;
  final List<DishResult> dishes;

  bool get isEmpty => restaurants.isEmpty && dishes.isEmpty;
}

/// Nearby restaurants filtered by query + filters, plus matching dishes.
@riverpod
Future<SearchResults> searchResults(Ref ref) async {
  final query = ref.watch(searchQueryProvider).trim();
  final filters = ref.watch(searchFilterStateProvider);
  final nearby = await ref.watch(nearbyProvider.future);
  final repo = ref.watch(discoveryRepositoryProvider);

  var pool = nearby.where(filters.matches).toList();
  for (final tag in filters.dietary) {
    final ids = (await repo.restaurantsWithDietary(tag)).orThrow;
    pool = pool.where((l) => ids.contains(l.restaurant.id)).toList();
  }
  if (query.length < 2) {
    return SearchResults(restaurants: pool, dishes: const []);
  }

  // Debounce typing.
  var cancelled = false;
  ref.onDispose(() => cancelled = true);
  await Future<void>.delayed(const Duration(milliseconds: 250));
  if (cancelled) return SearchResults.empty;

  final hits = (await repo.search(query)).orThrow;
  final byId = {for (final l in pool) l.restaurant.id: l};
  final restaurantIds = <String>{
    for (final h in hits)
      if (!h.isDish) h.restaurantId,
  };
  final lower = query.toLowerCase();
  return SearchResults(
    restaurants: [
      for (final l in pool)
        if (restaurantIds.contains(l.restaurant.id) ||
            l.restaurant.cuisine.any((c) => c.toLowerCase().startsWith(lower)))
          l,
    ],
    dishes: [
      for (final h in hits)
        if (h.isDish && byId.containsKey(h.restaurantId))
          DishResult(h, byId[h.restaurantId]),
    ],
  );
}
