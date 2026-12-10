import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A location available for the current address and mode
/// (`discover_locations`).
class DiscoveredLocation {
  const new({
    required this.locationId,
    required this.restaurantId,
    required this.distanceMiles,
    required this.etaMin,
    required this.etaMax,
    required this.isOpen,
    this.zoneId,
    this.deliveryFeeCents,
    this.deliveryMinCents,
    this.closesAt,
    this.nextOpenAt,
  });

  factory fromRow(Map<String, dynamic> r) => DiscoveredLocation(
    locationId: r['location_id'] as String,
    restaurantId: r['restaurant_id'] as String,
    distanceMiles: (r['distance_miles'] as num).toDouble(),
    etaMin: r['eta_min'] as int,
    etaMax: r['eta_max'] as int,
    isOpen: r['is_open'] as bool? ?? false,
    zoneId: r['zone_id'] as String?,
    deliveryFeeCents: r['delivery_fee_cents'] as int?,
    deliveryMinCents: r['delivery_min_cents'] as int?,
    closesAt: _time(r['closes_at']),
    nextOpenAt: _time(r['next_open_at']),
  );

  final String locationId;
  final String restaurantId;
  final double distanceMiles;
  final int etaMin;
  final int etaMax;
  final bool isOpen;
  final String? zoneId;
  final int? deliveryFeeCents;
  final int? deliveryMinCents;
  final DateTime? closesAt;
  final DateTime? nextOpenAt;
}

/// Open/closed state of one location (`location_status`).
class LocationStatus {
  const new({required this.isOpen, this.closesAt, this.nextOpenAt});

  factory fromRow(Map<String, dynamic> r) => LocationStatus(
    isOpen: r['is_open'] as bool? ?? false,
    closesAt: _time(r['closes_at']),
    nextOpenAt: _time(r['next_open_at']),
  );

  static const closed = LocationStatus(isOpen: false);

  final bool isOpen;
  final DateTime? closesAt;
  final DateTime? nextOpenAt;
}

/// One search result (`search_catalog`).
class SearchHit {
  const new({
    required this.kind,
    required this.restaurantId,
    required this.name,
    required this.score,
    this.itemId,
  });

  factory fromRow(Map<String, dynamic> r) => SearchHit(
    kind: r['kind'] as String,
    restaurantId: r['restaurant_id'] as String,
    itemId: r['item_id'] as String?,
    name: r['name'] as String,
    score: (r['score'] as num).toDouble(),
  );

  final String kind;
  final String restaurantId;
  final String? itemId;
  final String name;
  final double score;

  bool get isDish => kind == 'item';
}

/// An automatic, code-less offer visible to everyone.
class Offer {
  const new({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.type,
    required this.value,
    required this.minSubtotalCents,
    required this.modes,
  });

  factory fromRow(Map<String, dynamic> r) => Offer(
    id: r['id'] as String,
    restaurantId: r['restaurant_id'] as String,
    name: r['name'] as String,
    type: r['type'] as String,
    value: r['value'] as int? ?? 0,
    minSubtotalCents: r['min_subtotal_cents'] as int? ?? 0,
    modes: [
      for (final m in (r['modes'] as List? ?? const []))
        FulfillmentMode.values.byName(m as String),
    ],
  );

  final String id;
  final String restaurantId;
  final String name;
  final String type;
  final int value;
  final int minSubtotalCents;
  final List<FulfillmentMode> modes;
}

DateTime? _time(Object? v) => v == null ? null : DateTime.parse(v as String);

/// Discovery, search, open status, offers, saved addresses and cart sync.
class DiscoveryRepository {
  new(this._db);

  final SupabaseClient _db;

  Future<Result<List<DiscoveredLocation>>> discover({
    required double lat,
    required double lng,
    required FulfillmentMode mode,
  }) => guard(() async {
    final rows = await _db.rpc<List<dynamic>>(
      'discover_locations',
      params: {'p_lat': lat, 'p_lng': lng, 'p_mode': mode.name},
    );
    return [
      for (final r in rows)
        DiscoveredLocation.fromRow((r as Map).cast<String, dynamic>()),
    ];
  });

  Future<Result<LocationStatus>> status(String locationId) => guard(() async {
    final rows = await _db.rpc<List<dynamic>>(
      'location_status',
      params: {'lid': locationId},
    );
    if (rows.isEmpty) return LocationStatus.closed;
    return LocationStatus.fromRow((rows.first as Map).cast<String, dynamic>());
  });

  Future<Result<Set<String>>> activeMenuIds(String locationId) =>
      guard(() async {
        final rows = await _db.rpc<List<dynamic>>(
          'active_menu_ids',
          params: {'lid': locationId},
        );
        return {for (final r in rows) r as String};
      });

  Future<Result<List<SearchHit>>> search(String query) => guard(() async {
    final rows = await _db.rpc<List<dynamic>>(
      'search_catalog',
      params: {'q': query},
    );
    return [
      for (final r in rows)
        SearchHit.fromRow((r as Map).cast<String, dynamic>()),
    ];
  });

  /// Auto-applied, code-less offers that are running now (RLS hides codes).
  Future<Result<List<Offer>>> offers() => guard(() async {
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await _db
        .from('promotions')
        .select(
          'id, restaurant_id, name, type, value, min_subtotal_cents, modes',
        )
        .eq('active', true)
        .or('starts_at.is.null,starts_at.lte.$now')
        .or('ends_at.is.null,ends_at.gt.$now');
    return rows.map(Offer.fromRow).toList();
  });

  /// The signed-in customer's saved addresses (default first).
  Future<Result<List<Address>>> myAddresses() => guard(() async {
    final rows = await _db
        .from('addresses')
        .select()
        .order('is_default', ascending: false)
        .order('created_at');
    return rows.map(Address.fromJson).toList();
  });

  /// Server copy of the cart for signed-in users (one row per location).
  Future<Result<void>> saveCart(String userId, Cart cart) => guard(() async {
    await _db.from('carts').upsert({
      'user_id': userId,
      'location_id': cart.locationId,
      'mode': cart.mode.name,
      'scheduled_for': cart.scheduledFor?.toUtc().toIso8601String(),
      'payload': cart.toJson(),
    }, onConflict: 'user_id,location_id');
    await _db
        .from('carts')
        .delete()
        .eq('user_id', userId)
        .neq('location_id', cart.locationId);
  });

  Future<Result<void>> clearCarts(String userId) => guard(() async {
    await _db.from('carts').delete().eq('user_id', userId);
  });

  /// Most recently updated server cart, if any.
  Future<Result<Cart?>> latestCart() => guard(() async {
    final rows = await _db
        .from('carts')
        .select('payload')
        .order('updated_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    final payload = (rows.first['payload'] as Map).cast<String, dynamic>();
    return payload.isEmpty ? null : Cart.fromJson(payload);
  });

  /// Restaurants with at least one active item tagged [tag] (e.g. vegan).
  Future<Result<Set<String>>> restaurantsWithDietary(String tag) =>
      guard(() async {
        final rows = await _db
            .from('items')
            .select('restaurant_id')
            .eq('active', true)
            .contains('dietary', [tag]);
        return {for (final r in rows) r['restaurant_id'] as String};
      });

  /// "Goes well with" item ids for a restaurant, in operator order.
  Future<Result<List<String>>> upsellItemIds(String restaurantId) =>
      guard(() async {
        final rows = await _db
            .from('upsells')
            .select('item_id')
            .eq('restaurant_id', restaurantId)
            .order('position');
        return [for (final r in rows) r['item_id'] as String];
      });

  /// Points programme name and earn rate, when the restaurant has one.
  Future<Result<({String id, String name, double pointsPerDollar})?>>
  loyaltyProgram(String restaurantId) => guard(() async {
    final row = await _db
        .from('loyalty_programs')
        .select('id, name, points_per_dollar')
        .eq('restaurant_id', restaurantId)
        .eq('active', true)
        .maybeSingle();
    if (row == null) return null;
    return (
      id: row['id'] as String,
      name: row['name'] as String,
      pointsPerDollar: (row['points_per_dollar'] as num).toDouble(),
    );
  });
}
