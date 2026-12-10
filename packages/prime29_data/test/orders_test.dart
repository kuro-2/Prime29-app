import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

final row = <String, dynamic>{
  'id': 'o-1',
  'short_code': 'AB12',
  'restaurant_id': 'r-1',
  'location_id': 'l-1',
  'mode': 'curbside',
  'status': 'out_for_delivery',
  'created_at': '2030-07-02T23:00:00Z',
  'promised_at': '2030-07-02T23:40:00Z',
  'total_cents': 2659,
  'points_earned': 219,
  'cancel_reason': null,
  'curbside_details': {'vehicle': 'Civic'},
  'restaurants': {'name': "Tony's Pizza", 'slug': 'tonys-pizza'},
  'locations': {
    'name': 'Hoboken',
    'line1': '1 Main St',
    'city': 'Hoboken',
    'lat': 40.7,
    'lng': -74.0,
  },
  'ratings': [
    {'food_stars': 5},
  ],
  'order_items': [
    {
      'id': 'oi-1',
      'item_id': 'i-pizza',
      'name_snapshot': 'Build Your Own',
      'unit_price_cents': 1749,
      'quantity': 2,
      'line_total_cents': 3498,
      'modifiers': [
        {
          'group': 'Size',
          'group_id': 'g-size',
          'modifier_id': 'm-lg',
          'name': 'Large',
          'price_cents': 300,
          'placement': 'whole',
        },
        {
          'group': 'Toppings',
          'group_id': 'g-top',
          'modifier_id': 'm-mush',
          'name': 'Mushrooms',
          'price_cents': 150,
          'placement': 'left',
        },
      ],
    },
    {
      'id': 'oi-2',
      'item_id': null,
      'name_snapshot': 'Deleted item',
      'unit_price_cents': 100,
      'quantity': 1,
      'line_total_cents': 100,
      'modifiers': <Object>[],
    },
  ],
};

void main() {
  test('parses an order row with embedded items', () {
    final o = OrdersRepository.orderFromRow(row);
    expect(o.status, OrderStatus.outForDelivery);
    expect(o.mode, FulfillmentMode.curbside);
    expect(o.orderItems, hasLength(2));
    expect(o.orderItems.first.modifiers.last.placement, 'left');
    expect(o.curbsideDetails?['vehicle'], 'Civic');
  });

  test('reorder keeps modifiers and placements, skips deleted items', () {
    final o = OrdersRepository.orderFromRow(row);
    var n = 0;
    final lines = reorderLines(o, () => 'line-${n++}');
    expect(lines, hasLength(1));
    final l = lines.single;
    expect(l.itemId, 'i-pizza');
    expect(l.quantity, 2);
    expect(l.modifiers.map((m) => m.modifierId), ['m-lg', 'm-mush']);
    expect(l.modifiers.last.placement, ToppingPlacement.left);
  });

  test('a Realtime row without items still parses', () {
    final bare = Map<String, dynamic>.of(row)
      ..remove('order_items')
      ..remove('restaurants')
      ..remove('locations')
      ..remove('ratings');
    expect(OrdersRepository.orderFromRow(bare).orderItems, isEmpty);
  });
}
