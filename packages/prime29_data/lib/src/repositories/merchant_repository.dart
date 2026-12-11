import 'dart:async';
import 'dart:typed_data';

import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/repositories/ops_repository.dart';
import 'package:prime29_data/src/repositories/orders_repository.dart';
import 'package:prime29_data/src/repositories/restaurant_repository.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One restaurant + location the signed-in team member works at (a
/// restaurant without locations yet appears once, with a null location).
class WorkPlace {
  const new({
    required this.restaurantId,
    required this.restaurantName,
    required this.restaurantStatus,
    required this.role,
    this.locationId,
    this.locationName,
    this.timezone,
  });

  factory fromJson(Map<String, dynamic> j) => WorkPlace(
    restaurantId: j['restaurant_id'] as String,
    restaurantName: j['restaurant_name'] as String,
    restaurantStatus: j['restaurant_status'] as String,
    role: MemberRole.values.byName(j['role'] as String),
    locationId: j['location_id'] as String?,
    locationName: j['location_name'] as String?,
    timezone: j['timezone'] as String?,
  );

  final String restaurantId;
  final String restaurantName;
  final String restaurantStatus;
  final MemberRole role;

  /// Null when the restaurant has no location yet (onboarding).
  final String? locationId;
  final String? locationName;
  final String? timezone;

  bool atLeast(MemberRole min) => role.index >= min.index;
}

/// Store controls shown in the top bar.
class StoreState {
  const new({
    required this.override,
    required this.busyExtraMinutes,
    required this.defaultPrepMinutes,
    required this.autoAccept,
    this.pausedUntil,
  });

  factory fromJson(Map<String, dynamic> j) => StoreState(
    override: j['is_open_override'] as String? ?? 'auto',
    pausedUntil: j['paused_until'] == null
        ? null
        : DateTime.parse(j['paused_until'] as String).toLocal(),
    busyExtraMinutes: j['busy_extra_minutes'] as int? ?? 0,
    defaultPrepMinutes: j['default_prep_minutes'] as int? ?? 20,
    autoAccept: j['auto_accept'] as bool? ?? false,
  );

  final String override;
  final DateTime? pausedUntil;
  final int busyExtraMinutes;
  final int defaultPrepMinutes;
  final bool autoAccept;

  bool pausedAt(DateTime now) =>
      override == 'closed' ||
      (override == 'paused' &&
          (pausedUntil == null || pausedUntil!.isAfter(now)));
}

/// Merchant actions on an order (server enforces role + state machine).
enum MerchantAction {
  accept,
  reject,
  start,
  ready,
  handedOff('handed_off'),
  outForDelivery('out_for_delivery'),
  delivered,
  cancel,
  refund;

  new([this._wire]);
  final String? _wire;
  String get wire => _wire ?? name;
}

/// Everything the merchant app reads and writes. RLS + SQL functions decide
/// what each role may do; the UI only hides what the server would refuse.
class MerchantRepository {
  new(this._db);

  final SupabaseClient _db;

  // ---------------------------------------------------------------- access
  Future<Result<List<WorkPlace>>> memberships() => guard(() async {
    final rows = await _db.rpc<List<dynamic>>('my_memberships');
    return [
      for (final r in rows.cast<Map<String, dynamic>>()) WorkPlace.fromJson(r),
    ];
  });

  Future<Result<void>> setPin(String restaurantId, String pin) => guard(
    () => _db.rpc<void>(
      'set_my_pin',
      params: {'p_restaurant': restaurantId, 'p_pin': pin},
    ),
  );

  /// Name and role of the team member a PIN belongs to (null = no match).
  Future<Result<({String userId, String name, MemberRole role})?>> checkPin(
    String restaurantId,
    String pin,
  ) => guard(() async {
    final rows = await _db.rpc<List<dynamic>>(
      'check_pin',
      params: {'p_restaurant': restaurantId, 'p_pin': pin},
    );
    if (rows.isEmpty) return null;
    final r = rows.first as Map<String, dynamic>;
    return (
      userId: r['user_id'] as String,
      name: r['name'] as String,
      role: MemberRole.values.byName(r['role'] as String),
    );
  });

  // ------------------------------------------------------------ onboarding
  Future<Result<String>> createRestaurant({
    required String name,
    List<String> cuisine = const [],
    int priceLevel = 2,
  }) => guard(
    () => _db.rpc<String>(
      'create_restaurant',
      params: {
        'p_name': name,
        'p_cuisine': cuisine,
        'p_price_level': priceLevel,
      },
    ),
  );

  Future<Result<Map<String, dynamic>>> restaurant(String id) =>
      guard(() => _db.from('restaurants').select().eq('id', id).single());

  Future<Result<void>> updateRestaurant(
    String id,
    Map<String, Object?> fields,
  ) => guard(() => _db.from('restaurants').update(fields).eq('id', id));

  Future<Result<String>> createLocation(Map<String, Object?> fields) =>
      guard(() async {
        final row = await _db
            .from('locations')
            .insert(fields)
            .select('id')
            .single();
        return row['id'] as String;
      });

  Future<Result<Map<String, dynamic>>> location(String id) => guard(
    () => _db
        .from('locations')
        .select(
          '*, opening_hours(*), delivery_zones(id, name, fee_cents, '
          'min_order_cents, extra_minutes, provider, active), fees(*), '
          'special_hours(*)',
        )
        .eq('id', id)
        .single(),
  );

  Future<Result<void>> updateLocation(String id, Map<String, Object?> fields) =>
      guard(() => _db.from('locations').update(fields).eq('id', id));

  /// Replaces the weekly hours (weekday 0 = Sunday).
  Future<Result<void>> saveHours(
    String locationId,
    List<({int weekday, String opens, String closes})> ranges,
  ) => guard(() async {
    await _db.from('opening_hours').delete().eq('location_id', locationId);
    if (ranges.isEmpty) return;
    await _db.from('opening_hours').insert([
      for (final r in ranges)
        {
          'location_id': locationId,
          'weekday': r.weekday,
          'opens': r.opens,
          'closes': r.closes,
        },
    ]);
  });

  Future<Result<String>> saveRadiusZone({
    required String locationId,
    required double miles,
    required int feeCents,
    int minOrderCents = 0,
    int extraMinutes = 0,
    String? zoneId,
  }) => guard(
    () => _db.rpc<String>(
      'upsert_radius_zone',
      params: {
        'p_location': locationId,
        'p_miles': miles,
        'p_fee_cents': feeCents,
        'p_min_order_cents': minOrderCents,
        'p_extra_minutes': extraMinutes,
        'p_zone': ?zoneId,
      },
    ),
  );

  Future<Result<Map<String, bool>>> checklist(String restaurantId) =>
      guard(() async {
        final c = await _db.rpc<Map<String, dynamic>?>(
          'go_live_checklist',
          params: {'p_restaurant': restaurantId},
        );
        return {
          for (final e in (c ?? const <String, dynamic>{}).entries)
            e.key: e.value == true,
        };
      });

  Future<Result<String>> submitForReview(String restaurantId) => guard(
    () => _db.rpc<String>(
      'submit_for_review',
      params: {'p_restaurant': restaurantId},
    ),
  );

  /// Stripe Express onboarding (or dashboard) link for owners.
  Future<Result<String>> payoutsLink(
    String restaurantId, {
    bool dashboard = false,
  }) => guard(() async {
    final res = await _invoke('stripe_connect_onboarding', {
      'restaurant_id': restaurantId,
      'action': dashboard ? 'dashboard' : 'onboard',
    });
    return res['url'] as String;
  });

  /// Recent Stripe payouts to the restaurant's bank (owners).
  Future<Result<List<Payout>>> payouts(String restaurantId) => guard(() async {
    final res = await _invoke('stripe_connect_onboarding', {
      'restaurant_id': restaurantId,
      'action': 'payouts',
    });
    return [
      for (final p in res['payouts'] as List? ?? const [])
        Payout.fromJson((p as Map).cast<String, dynamic>()),
    ];
  });

  // ---------------------------------------------------------------- orders
  static const _orderSelect =
      '*, order_items(*), restaurants(name, slug, logo_url), '
      'locations(name, line1, city, lat, lng, phone), ratings(food_stars)';

  /// Today's board for a location: active orders + the last 12 hours.
  Future<Result<List<Order>>> boardOrders(String locationId) => guard(() async {
    final since = DateTime.now()
        .toUtc()
        .subtract(const Duration(hours: 12))
        .toIso8601String();
    final rows = await _db
        .from('orders')
        .select(_orderSelect)
        .eq('location_id', locationId)
        .neq('status', 'pending_payment')
        .or(
          'created_at.gte.$since,'
          'status.in.(placed,accepted,preparing,ready,out_for_delivery)',
        )
        .order('created_at');
    return [for (final r in rows) OrdersRepository.orderFromRow(r)];
  });

  /// Any change to this location's orders (new order, status, arrival).
  Stream<List<Order>> watchLocationOrders(String locationId) => _db
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('location_id', locationId)
      .order('created_at')
      .limit(200)
      .map((rows) => [for (final r in rows) OrdersRepository.orderFromRow(r)]);

  Future<Result<List<OrderItem>>> orderItems(String orderId) => guard(() async {
    final rows = await _db
        .from('order_items')
        .select()
        .eq('order_id', orderId)
        .order('created_at');
    return [for (final r in rows) OrderItem.fromJson(r)];
  });

  Future<Result<void>> act(
    String orderId,
    MerchantAction action, {
    int? prepMinutes,
    String? reason,
    int? amountCents,
  }) => guard(() async {
    await _invoke('merchant_order_action', {
      'order_id': orderId,
      'action': action.wire,
      'prep_minutes': ?prepMinutes,
      'reason': ?reason,
      'amount_cents': ?amountCents,
    });
  });

  Future<Result<StoreState>> storeState(String locationId) => guard(() async {
    final row = await _db
        .from('locations')
        .select(
          'is_open_override, paused_until, busy_extra_minutes, '
          'default_prep_minutes, auto_accept',
        )
        .eq('id', locationId)
        .single();
    return StoreState.fromJson(row);
  });

  /// Pause / busy controls (staff allowed, via a SQL function).
  Future<Result<void>> setStore(
    String locationId, {
    required String override,
    DateTime? until,
    int extraMinutes = 0,
  }) => guard(
    () => _db.rpc<void>(
      'set_location_busy',
      params: {
        'lid': locationId,
        'override': override,
        'until': until?.toUtc().toIso8601String(),
        'extra_minutes': extraMinutes,
      },
    ),
  );

  // ------------------------------------------------------------------ menu
  /// Full editable menu (inactive and hidden entries included).
  Future<Result<List<Menu>>> menus(String restaurantId, String? locationId) =>
      guard(() async {
        final menus = await _db
            .from('menus')
            .select(
              'id, name, position, active, menu_schedules(weekday, starts, '
              'ends), categories(id, name, description, position, items(*, '
              'item_modifier_groups(position, modifier_groups(*, '
              'modifiers(*)))))',
            )
            .eq('restaurant_id', restaurantId);
        final overrides = locationId == null
            ? const <Map<String, dynamic>>[]
            : await _db
                  .from('item_location_overrides')
                  .select('item_id, price_cents, hidden, sold_out_until')
                  .eq('location_id', locationId);
        return menusFromRows(menus, overrides, includeAll: true);
      });

  Future<Result<List<ModifierGroup>>> modifierGroups(String restaurantId) =>
      guard(() async {
        final rows = await _db
            .from('modifier_groups')
            .select('*, modifiers(*)')
            .eq('restaurant_id', restaurantId)
            .order('name');
        return [
          for (final r in rows)
            ModifierGroup.fromJson({
              ...r,
              'modifiers':
                  [
                    ...(r['modifiers'] as List).cast<Map<String, dynamic>>(),
                  ]..sort(
                    (a, b) =>
                        (a['position'] as int).compareTo(b['position'] as int),
                  ),
            }),
        ];
      });

  /// Inserts (no id) or updates a row; returns its id.
  Future<Result<String>> save(String table, Map<String, Object?> row) =>
      guard(() async {
        final id = row['id'] as String?;
        if (id == null) {
          final r = await _db.from(table).insert(row).select('id').single();
          return r['id'] as String;
        }
        await _db.from(table).update(Map.of(row)..remove('id')).eq('id', id);
        return id;
      });

  Future<Result<void>> delete(String table, String id) =>
      guard(() => _db.from(table).delete().eq('id', id));

  /// Writes new positions after a drag-and-drop reorder.
  Future<Result<void>> reorder(String table, List<String> idsInOrder) =>
      guard(() async {
        await Future.wait([
          for (final (i, id) in idsInOrder.indexed)
            _db.from(table).update({'position': i}).eq('id', id),
        ]);
      });

  /// Sets which modifier groups an item uses, in order.
  Future<Result<void>> setItemGroups(String itemId, List<String> groupIds) =>
      guard(() async {
        await _db.from('item_modifier_groups').delete().eq('item_id', itemId);
        if (groupIds.isEmpty) return;
        await _db.from('item_modifier_groups').insert([
          for (final (i, g) in groupIds.indexed)
            {'item_id': itemId, 'group_id': g, 'position': i},
        ]);
      });

  /// Location price / hidden override (managers). Null price = base.
  Future<Result<void>> saveOverride({
    required String itemId,
    required String locationId,
    required int? priceCents,
    required bool hidden,
  }) => guard(
    () => _db.from('item_location_overrides').upsert({
      'item_id': itemId,
      'location_id': locationId,
      'price_cents': priceCents,
      'hidden': hidden,
    }, onConflict: 'item_id,location_id'),
  );

  /// "86" an item at a location; null puts it back on sale.
  Future<Result<void>> setItemSoldOut(
    String itemId,
    String locationId,
    DateTime? until,
  ) => guard(
    () => _db.rpc<void>(
      'set_item_sold_out',
      params: {
        'p_item_id': itemId,
        'p_location_id': locationId,
        'p_until': until?.toUtc().toIso8601String(),
      },
    ),
  );

  Future<Result<void>> setModifierSoldOut(String modifierId, DateTime? until) =>
      guard(
        () => _db.rpc<void>(
          'set_modifier_sold_out',
          params: {
            'p_modifier_id': modifierId,
            'p_until': until?.toUtc().toIso8601String(),
          },
        ),
      );

  Future<Result<void>> saveSchedules(
    String menuId,
    List<({int weekday, String starts, String ends})> ranges,
  ) => guard(() async {
    await _db.from('menu_schedules').delete().eq('menu_id', menuId);
    if (ranges.isEmpty) return;
    await _db.from('menu_schedules').insert([
      for (final r in ranges)
        {
          'menu_id': menuId,
          'weekday': r.weekday,
          'starts': r.starts,
          'ends': r.ends,
        },
    ]);
  });

  /// Uploads a (cropped) JPEG to `restaurant-media/<restaurant>/items/…`
  /// and returns the storage path to save on the item.
  Future<Result<String>> uploadItemImage(
    String restaurantId,
    String itemId,
    Uint8List jpeg,
  ) => guard(() async {
    final path =
        '$restaurantId/items/$itemId-${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _db.storage
        .from('restaurant-media')
        .uploadBinary(
          path,
          jpeg,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
    return path;
  });

  /// Realtime: any menu change for this restaurant (to refresh editors).
  Stream<void> menuChanges(String restaurantId) {
    final controller = StreamController<void>.broadcast();
    // Items are filtered to this restaurant; categories and modifiers have
    // no restaurant column, and RLS already limits rows to members.
    final channel = _db.channel('menu:$restaurantId')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'items',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'restaurant_id',
          value: restaurantId,
        ),
        callback: (_) => controller.add(null),
      );
    for (final table in ['modifiers', 'categories']) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => controller.add(null),
      );
    }
    channel.subscribe();
    controller.onCancel = () => _db.removeChannel(channel);
    return controller.stream;
  }

  // ----------------------------------------------------------- settings (P7)

  /// Delivery zones with their outline as [lat, lng] points.
  Future<Result<List<DeliveryZoneRow>>> zones(String locationId) =>
      guard(() async {
        final rows = await _db.rpc<List<dynamic>>(
          'location_zones',
          params: {'p_location': locationId},
        );
        return [
          for (final r in rows)
            DeliveryZoneRow.fromJson((r as Map).cast<String, dynamic>()),
        ];
      });

  Future<Result<String>> savePolygonZone({
    required String locationId,
    required List<(double, double)> points,
    required int feeCents,
    int minOrderCents = 0,
    int extraMinutes = 0,
    String provider = 'in_house',
    String? name,
    String? zoneId,
  }) => guard(
    () => _db.rpc<String>(
      'upsert_polygon_zone',
      params: {
        'p_location': locationId,
        'p_points': [
          for (final p in points) [p.$1, p.$2],
        ],
        'p_fee_cents': feeCents,
        'p_min_order_cents': minOrderCents,
        'p_extra_minutes': extraMinutes,
        'p_provider': provider,
        'p_name': ?name,
        'p_zone': ?zoneId,
      },
    ),
  );

  Future<Result<List<Map<String, dynamic>>>> rows(
    String table, {
    required String column,
    required String equals,
    String? orderBy,
  }) => guard(() async {
    final q = _db.from(table).select().eq(column, equals);
    final rows = orderBy == null ? await q : await q.order(orderBy);
    return [for (final r in rows) r];
  });

  /// Redemptions / discount cost / revenue per promotion (all time).
  Future<Result<Map<String, PromotionStats>>> promotionStats(
    String restaurantId,
  ) => guard(() async {
    final rows = await _db.rpc<List<dynamic>>(
      'promotion_stats',
      params: {'p_restaurant': restaurantId},
    );
    return {
      for (final r in rows.cast<Map<String, dynamic>>())
        r['promotion_id'] as String: PromotionStats(
          redemptions: (r['redemptions'] as num).toInt(),
          discountCents: (r['discount_cents'] as num).toInt(),
          revenueCents: (r['revenue_cents'] as num).toInt(),
        ),
    };
  });

  /// Ask the zone's courier service again after a failed request.
  Future<Result<void>> requestCourier(String orderId) =>
      guard(() => _invoke('delivery_dispatch', {'order_id': orderId}));

  // ------------------------------------------------------------ Toast (P7.5)

  /// Link, mapping, failed jobs and counts for the health panel (managers).
  Future<Result<ToastHealth?>> toastHealth(String locationId) =>
      guard(() async {
        final res = await _db.rpc<dynamic>(
          'toast_health',
          params: {'p_location': locationId},
        );
        return res == null
            ? null
            : ToastHealth.fromJson((res as Map).cast<String, dynamic>());
      });

  /// Calls the toast_connect function (link, config, map, status, unlink).
  Future<Result<Map<String, dynamic>>> toastConnect(
    String action,
    String locationId, [
    Map<String, Object?> extra = const {},
  ]) => guard(
    () => _invoke('toast_connect', {
      'action': action,
      'location_id': locationId,
      ...extra,
    }),
  );

  /// Imports the Toast menu and stock now.
  Future<Result<Map<String, dynamic>>> syncToastMenu(String locationId) =>
      guard(() => _invoke('toast_menu_sync', {'location_id': locationId}));

  /// Runs the Toast outbox now (after a retry).
  Future<Result<void>> pushToastNow(String locationId) =>
      guard(() => _invoke('toast_order_push', {'location_id': locationId}));

  Future<Result<void>> retryPosSync(String orderId) => guard(
    () => _db.rpc<void>('retry_pos_sync', params: {'p_order': orderId}),
  );

  Future<Result<void>> markPosEnteredManually(String orderId) => guard(
    () => _db.rpc<void>(
      'mark_pos_entered_manually',
      params: {'p_order': orderId},
    ),
  );

  Future<Map<String, dynamic>> _invoke(
    String fn,
    Map<String, Object?> body,
  ) async {
    try {
      final res = await _db.functions.invoke(fn, body: body);
      return (res.data as Map).cast<String, dynamic>();
    } on FunctionException catch (e) {
      final d = e.details;
      final message = d is Map && d['error'] is Map
          ? (d['error'] as Map)['message'] as String?
          : null;
      if (e.status == 403) {
        throw PermissionFailure(message ?? "You don't have access to do that.");
      }
      if (message != null && e.status < 500) throw ValidationFailure(message);
      throw UnknownFailure(cause: e);
    }
  }
}

/// A delivery zone as the map editor sees it.
class DeliveryZoneRow {
  const new({
    required this.id,
    required this.name,
    required this.feeCents,
    required this.minOrderCents,
    required this.extraMinutes,
    required this.provider,
    required this.active,
    required this.points,
  });

  factory fromJson(Map<String, dynamic> j) => DeliveryZoneRow(
    id: j['id'] as String,
    name: j['name'] as String,
    feeCents: (j['fee_cents'] as num).toInt(),
    minOrderCents: (j['min_order_cents'] as num).toInt(),
    extraMinutes: (j['extra_minutes'] as num).toInt(),
    provider: j['provider'] as String,
    active: j['active'] as bool,
    points: [
      for (final p in (j['points'] as List?) ?? const <dynamic>[])
        (((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()),
    ],
  );

  final String id;
  final String name;
  final int feeCents;
  final int minOrderCents;
  final int extraMinutes;
  final String provider;
  final bool active;

  /// Outline as (lat, lng); the ring is closed (last = first).
  final List<(double, double)> points;
}

class PromotionStats {
  const new({
    required this.redemptions,
    required this.discountCents,
    required this.revenueCents,
  });

  final int redemptions;
  final int discountCents;
  final int revenueCents;
}

/// A Toast job that needs attention.
class PosJobIssue {
  const new({
    required this.orderId,
    required this.shortCode,
    required this.kind,
    required this.dead,
    required this.attempts,
    required this.error,
    required this.at,
  });

  final String orderId;
  final String shortCode;
  final String kind;

  /// Retries are used up: someone has to act.
  final bool dead;
  final int attempts;
  final String? error;
  final DateTime? at;
}

/// The Toast health panel's data (toast_health()).
class ToastHealth {
  const new({
    required this.posProvider,
    required this.kitchenSource,
    required this.link,
    required this.issues,
    required this.pendingJobs,
    required this.mappedItems,
    required this.lastReconcile,
  });

  factory fromJson(Map<String, dynamic> j) => ToastHealth(
    posProvider: j['pos_provider'] as String? ?? 'none',
    kitchenSource: j['kitchen_source'] as String? ?? 'prime29',
    link: (j['link'] as Map?)?.cast<String, dynamic>(),
    issues: [
      for (final r
          in (j['failed_jobs'] as List? ?? const [])
              .cast<Map<String, dynamic>>())
        PosJobIssue(
          orderId: r['order_id'] as String,
          shortCode: r['short_code'] as String? ?? '',
          kind: r['kind'] as String,
          dead: r['status'] == 'dead',
          attempts: (r['attempts'] as num? ?? 0).toInt(),
          error: r['error'] as String?,
          at: DateTime.tryParse(r['at'] as String? ?? '')?.toLocal(),
        ),
    ],
    pendingJobs: (j['pending_jobs'] as num? ?? 0).toInt(),
    mappedItems: (j['mapped_items'] as num? ?? 0).toInt(),
    lastReconcile: (j['last_reconcile'] as Map?)?.cast<String, dynamic>(),
  );

  final String posProvider;
  final String kitchenSource;

  /// toast_location_links row (null = not linked).
  final Map<String, dynamic>? link;
  final List<PosJobIssue> issues;
  final int pendingJobs;
  final int mappedItems;
  final Map<String, dynamic>? lastReconcile;

  bool get linked => link != null;
  String get status => link?['status'] as String? ?? 'none';
  String? get lastError => link?['last_error'] as String?;
  DateTime? at(String key) =>
      DateTime.tryParse(link?[key] as String? ?? '')?.toLocal();
}
