import 'dart:async';

import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Restaurant/location context shown with an order.
class OrderPlace {
  const new({
    required this.restaurantName,
    required this.restaurantSlug,
    required this.locationName,
    required this.line1,
    required this.city,
    required this.lat,
    required this.lng,
    this.phone,
    this.logoPath,
  });

  factory fromJson(Map<String, dynamic> o) {
    final r = (o['restaurants'] as Map?)?.cast<String, dynamic>() ?? const {};
    final l = (o['locations'] as Map?)?.cast<String, dynamic>() ?? const {};
    return OrderPlace(
      restaurantName: r['name'] as String? ?? 'Restaurant',
      restaurantSlug: r['slug'] as String? ?? '',
      logoPath: r['logo_url'] as String?,
      locationName: l['name'] as String? ?? '',
      line1: l['line1'] as String? ?? '',
      city: l['city'] as String? ?? '',
      lat: (l['lat'] as num?)?.toDouble() ?? 0,
      lng: (l['lng'] as num?)?.toDouble() ?? 0,
      phone: l['phone'] as String?,
    );
  }

  final String restaurantName;
  final String restaurantSlug;
  final String locationName;
  final String line1;
  final String city;
  final double lat;
  final double lng;
  final String? phone;
  final String? logoPath;
}

/// An order with where it's from, for the tracker, history and receipt.
class OrderDetail {
  const new({required this.order, required this.place, this.rated});

  final Order order;
  final OrderPlace place;

  /// Stars already given (null = not rated yet).
  final int? rated;

  OrderDetail withOrder(Order next) =>
      OrderDetail(order: next, place: place, rated: rated);
}

/// What a guest can report from "Need help?".
enum TicketType {
  missingItem('missing_item', 'Something was missing'),
  wrongItem('wrong_item', 'I got the wrong item'),
  late('late', 'My order was late'),
  quality('quality', "Food wasn't right"),
  other('other', 'Something else');

  new(this.value, this.label);
  final String value;
  final String label;
}

/// Orders for the signed-in guest: live tracking via Realtime, history,
/// and post-order actions. All status changes happen on the server.
class OrdersRepository {
  new(this._client);

  final SupabaseClient _client;

  static const _select =
      '*, order_items(*), restaurants(name, slug, logo_url), '
      'locations(name, line1, city, lat, lng, phone), ratings(food_stars)';

  static OrderDetail _detail(Map<String, dynamic> row) {
    final ratings = row['ratings'];
    final stars = ratings is List && ratings.isNotEmpty
        ? (ratings.first as Map)['food_stars'] as int?
        : ratings is Map
        ? ratings['food_stars'] as int?
        : null;
    return OrderDetail(
      order: orderFromRow(row),
      place: OrderPlace.fromJson(row),
      rated: stars,
    );
  }

  /// Parses an `orders` row (with or without embedded items).
  static Order orderFromRow(Map<String, dynamic> row) {
    final json = Map<String, dynamic>.of(row)
      ..remove('restaurants')
      ..remove('locations')
      ..remove('ratings');
    json['order_items'] ??= const <Object>[];
    return Order.fromJson(json);
  }

  Future<Result<OrderDetail>> order(String id) => guard(() async {
    final row = await _client
        .from('orders')
        .select(_select)
        .eq('id', id)
        .single();
    return _detail(row);
  });

  /// Live order row updates (status, ETA, driver). Re-subscribes on resume.
  Stream<Order> watch(String id) => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('id', id)
      .where((rows) => rows.isNotEmpty)
      .map((rows) => orderFromRow(rows.first));

  Future<Result<List<OrderDetail>>> myOrders({int limit = 50}) =>
      guard(() async {
        final uid = _client.auth.currentUser?.id;
        if (uid == null) return const <OrderDetail>[];
        final rows = await _client
            .from('orders')
            .select(_select)
            .eq('user_id', uid)
            .neq('status', 'pending_payment')
            .order('created_at', ascending: false)
            .limit(limit);
        return [for (final r in rows) _detail(r)];
      });

  Future<Result<void>> cancel(String orderId) => guard(() async {
    await _invoke('customer_order_action', {
      'action': 'cancel',
      'order_id': orderId,
    });
  });

  Future<Result<void>> arrived(String orderId, {String? spot}) =>
      guard(() async {
        await _invoke('customer_order_action', {
          'action': 'arrived',
          'order_id': orderId,
          if (spot != null && spot.trim().isNotEmpty) 'spot': spot.trim(),
        });
      });

  Future<Result<void>> rate({
    required Order order,
    required int stars,
    bool? deliveryThumb,
    String? comment,
  }) => guard(() async {
    await _client.from('ratings').insert({
      'order_id': order.id,
      'user_id': _client.auth.currentUser!.id,
      'location_id': order.locationId,
      'food_stars': stars,
      'delivery_thumb': ?deliveryThumb,
      if (comment != null && comment.trim().isNotEmpty)
        'comment': comment.trim(),
    });
  });

  Future<Result<void>> openTicket({
    required TicketType type,
    required String message,
    String? orderId,
  }) => guard(() async {
    await _client.from('support_tickets').insert({
      'user_id': _client.auth.currentUser!.id,
      'order_id': ?orderId,
      'type': type.value,
      'message': message.trim(),
    });
  });

  /// Saves this device's push token for the signed-in user.
  Future<Result<void>> registerDevice({
    required String token,
    required String platform,
    String app = 'customer',
  }) => guard(() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return;
    await _client.from('devices').upsert({
      'user_id': uid,
      'fcm_token': token,
      'platform': platform,
      'app': app,
      'last_seen_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'fcm_token,app');
  });

  Future<void> _invoke(String fn, Map<String, Object?> body) async {
    try {
      await _client.functions.invoke(fn, body: body);
    } on FunctionException catch (e) {
      final d = e.details;
      final message = d is Map && d['error'] is Map
          ? (d['error'] as Map)['message'] as String?
          : null;
      if (message != null && e.status < 500) throw ValidationFailure(message);
      throw UnknownFailure(cause: e);
    }
  }
}

/// Cart lines to re-add an old order (server re-prices at checkout).
List<CartLine> reorderLines(Order order, String Function() newId) => [
  for (final i in order.orderItems)
    if (i.itemId != null)
      CartLine(
        lineId: newId(),
        itemId: i.itemId!,
        name: i.nameSnapshot,
        unitEstimateCents: i.unitPriceCents,
        quantity: i.quantity,
        notes: i.notes,
        modifiers: [
          for (final m in i.modifiers)
            if (m.modifierId != null)
              ChosenModifier(
                groupId: m.groupId ?? '',
                groupName: m.group,
                modifierId: m.modifierId!,
                name: m.name,
                priceCents: m.priceCents,
                placement: ToppingPlacement.values.firstWhere(
                  (p) => p.name == m.placement,
                  orElse: () => ToppingPlacement.whole,
                ),
              ),
        ],
      ),
];
