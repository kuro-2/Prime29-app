import 'dart:async';

import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads restaurants, locations and menus. RLS limits anonymous users to
/// live restaurants, so no status filter is trusted on the client.
class RestaurantRepository {
  new(this._db);

  final SupabaseClient _db;

  static const _restaurantColumns =
      'id, name, slug, cuisine, price_level, logo_url, cover_url, brand_color, '
      'description, status, show_price_disclaimer, '
      'locations(*, opening_hours(weekday, opens, closes))';

  static const _menuSelect =
      'id, name, position, menu_schedules(weekday, starts, ends), '
      'categories(id, name, description, position, '
      'items(*, item_modifier_groups(position, '
      'modifier_groups(*, modifiers(*)))))';

  Future<Result<List<Restaurant>>> listRestaurants() => guard(() async {
    final rows = await _db
        .from('restaurants')
        .select(_restaurantColumns)
        .eq('status', 'live')
        .order('name');
    return rows.map(Restaurant.fromJson).toList();
  });

  Future<Result<Restaurant>> getRestaurant(String slug) => guard(() async {
    final row = await _db
        .from('restaurants')
        .select(_restaurantColumns)
        .eq('slug', slug)
        .single();
    return Restaurant.fromJson(row);
  });

  /// Full menu tree for one location: location overrides (price, hidden,
  /// sold-out) are applied and hidden/inactive entries removed.
  Future<Result<List<Menu>>> getMenus({
    required String restaurantId,
    required String locationId,
  }) => guard(() async {
    final menus = await _db
        .from('menus')
        .select(_menuSelect)
        .eq('restaurant_id', restaurantId)
        .eq('active', true);
    final overrides = await _db
        .from('item_location_overrides')
        .select('item_id, price_cents, hidden, sold_out_until')
        .eq('location_id', locationId);
    return menusFromRows(menus, overrides);
  });

  /// Emits when the menu, this store's overrides (86, prices) or its
  /// pause/busy state change, so the page refreshes live (PRD §5.4).
  Stream<void> liveChanges({
    required String restaurantId,
    required String locationId,
  }) {
    final controller = StreamController<void>.broadcast();
    final channel = _db.channel('menu-live:$locationId');
    void on(String table, String column, String value) =>
        channel.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: column,
            value: value,
          ),
          callback: (_) => controller.add(null),
        );
    on('items', 'restaurant_id', restaurantId);
    on('item_location_overrides', 'location_id', locationId);
    on('locations', 'id', locationId);
    channel.subscribe();
    controller.onCancel = () => _db.removeChannel(channel);
    return controller.stream;
  }
}

/// Postgres `infinity` ("sold out until turned back on") as a far-future
/// timestamp Dart can parse; `-infinity` means not sold out.
Object? soldOutValue(Object? v) => switch (v) {
  'infinity' => soldOutIndefinitely.toIso8601String(),
  '-infinity' => null,
  _ => v,
};

/// What "sold out indefinitely" is stored and shown as.
final soldOutIndefinitely = DateTime.utc(2999, 12, 31);

/// Pure reshaping of PostgREST rows into [Menu]s (unit-tested).
///
/// With [includeAll] (merchant editor) hidden and inactive entries stay.
List<Menu> menusFromRows(
  List<Map<String, dynamic>> menuRows,
  List<Map<String, dynamic>> overrideRows, {
  bool includeAll = false,
}) {
  final overrides = {for (final o in overrideRows) o['item_id'] as String: o};

  MenuItem item(Map<String, dynamic> raw) {
    final links = [
      ...((raw['item_modifier_groups'] as List?) ?? const [])
          .cast<Map<String, dynamic>>(),
    ]..sort((a, b) => (a['position'] as int).compareTo(b['position'] as int));
    final groups = [
      for (final link in links)
        if (link['modifier_groups'] != null)
          ModifierGroup.fromJson({
            ...(link['modifier_groups'] as Map<String, dynamic>),
            'position': link['position'],
            'modifiers':
                [
                  ...(((link['modifier_groups']
                                  as Map<String, dynamic>)['modifiers']
                              as List?) ??
                          const [])
                      .cast<Map<String, dynamic>>()
                      .where((m) => includeAll || m['active'] != false)
                      .map(
                        (m) => {
                          ...m,
                          'sold_out_until': soldOutValue(m['sold_out_until']),
                        },
                      ),
                ]..sort(
                  (a, b) =>
                      (a['position'] as int).compareTo(b['position'] as int),
                ),
          }),
    ];
    final o = overrides[raw['id']];
    return MenuItem.fromJson({
      ...Map.of(raw)..remove('item_modifier_groups'),
      'location_price_cents': ?o?['price_cents'],
      'sold_out_until': ?soldOutValue(o?['sold_out_until']),
      'hidden': o?['hidden'] ?? false,
    }).copyWith(modifierGroups: groups);
  }

  int byPosition(Map<String, dynamic> a, Map<String, dynamic> b) =>
      ((a['position'] as int?) ?? 0).compareTo((b['position'] as int?) ?? 0);

  final menus = [
    for (final m in [...menuRows]..sort(byPosition))
      Menu(
        id: m['id'] as String,
        name: m['name'] as String,
        position: (m['position'] as int?) ?? 0,
        menuSchedules: [
          for (final s
              in ((m['menu_schedules'] as List?) ?? const [])
                  .cast<Map<String, dynamic>>())
            MenuSchedule.fromJson(s),
        ],
        categories: [
          for (final c in [
            ...((m['categories'] as List?) ?? const [])
                .cast<Map<String, dynamic>>(),
          ]..sort(byPosition))
            MenuCategory(
              id: c['id'] as String,
              name: c['name'] as String,
              description: c['description'] as String?,
              position: (c['position'] as int?) ?? 0,
              items: [
                for (final i in [
                  ...((c['items'] as List?) ?? const [])
                      .cast<Map<String, dynamic>>(),
                ]..sort(byPosition))
                  item(i),
              ].where((i) => includeAll || (i.active && !i.hidden)).toList(),
            ),
        ],
      ),
  ];
  return menus;
}
