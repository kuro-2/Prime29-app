import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_data/prime29_data.dart';

Map<String, dynamic> _item(
  String id,
  int position, {
  bool active = true,
  List<Map<String, dynamic>> groups = const [],
}) => {
  'id': id,
  'restaurant_id': 'r1',
  'category_id': 'c1',
  'name': 'Item $id',
  'base_price_cents': 1000,
  'position': position,
  'active': active,
  'item_modifier_groups': groups,
};

void main() {
  final menuRows = <Map<String, dynamic>>[
    {
      'id': 'm2',
      'name': 'All day',
      'position': 2,
      'menu_schedules': <Map<String, dynamic>>[],
      'categories': [
        {
          'id': 'c2',
          'name': 'Drinks',
          'position': 2,
          'items': [_item('soda', 1)],
        },
        {
          'id': 'c1',
          'name': 'Pizza',
          'position': 1,
          'items': [
            _item(
              'pep',
              2,
              groups: [
                {
                  'position': 2,
                  'modifier_groups': {
                    'id': 'g-top',
                    'name': 'Toppings',
                    'selection': 'multi',
                    'modifiers': [
                      {'id': 'b', 'name': 'Basil', 'position': 2},
                      {'id': 'a', 'name': 'Olives', 'position': 1},
                      {
                        'id': 'x',
                        'name': 'Gone',
                        'position': 3,
                        'active': false,
                      },
                    ],
                  },
                },
                {
                  'position': 1,
                  'modifier_groups': {
                    'id': 'g-size',
                    'name': 'Size',
                    'required': true,
                    'modifiers': [
                      {'id': 'm', 'name': 'Medium', 'position': 1},
                      {
                        'id': 'l',
                        'name': 'Large',
                        'position': 2,
                        'price_cents': 300,
                      },
                    ],
                  },
                },
              ],
            ),
            _item('marg', 1),
            _item('retired', 3, active: false),
            _item('secret', 4),
          ],
        },
      ],
    },
    {
      'id': 'm1',
      'name': 'Breakfast',
      'position': 1,
      'menu_schedules': [
        {'weekday': 1, 'starts': '08:00:00', 'ends': '11:00:00'},
      ],
      'categories': <Map<String, dynamic>>[],
    },
  ];

  final overrides = <Map<String, dynamic>>[
    {'item_id': 'pep', 'price_cents': 1599, 'hidden': false},
    {'item_id': 'secret', 'hidden': true},
    {
      'item_id': 'soda',
      'hidden': false,
      'sold_out_until': '2999-01-01T00:00:00Z',
    },
  ];

  final menus = menusFromRows(menuRows, overrides);

  test('menus and categories are sorted by position', () {
    expect(menus.map((m) => m.name), ['Breakfast', 'All day']);
    expect(menus[1].categories.map((c) => c.name), ['Pizza', 'Drinks']);
    expect(menus[0].menuSchedules.single.starts, '08:00:00');
  });

  test('inactive and hidden items are removed, the rest sorted', () {
    expect(menus[1].categories[0].items.map((i) => i.id), ['marg', 'pep']);
  });

  test('location overrides apply price and sold-out', () {
    final pep = menus[1].categories[0].items[1];
    expect(pep.priceCents, 1599);
    final soda = menus[1].categories[1].items.single;
    expect(soda.isSoldOut(DateTime.utc(2030)), isTrue);
  });

  test('modifier groups and modifiers are ordered; inactive dropped', () {
    final pep = menus[1].categories[0].items[1];
    expect(pep.modifierGroups.map((g) => g.name), ['Size', 'Toppings']);
    expect(pep.modifierGroups[1].modifiers.map((m) => m.name), [
      'Olives',
      'Basil',
    ]);
    expect(pep.hasVariablePrice, isTrue);
  });

  test('Postgres infinity (sold out until turned back on) parses', () {
    final m = menusFromRows(menuRows, [
      {'item_id': 'soda', 'hidden': false, 'sold_out_until': 'infinity'},
    ], includeAll: true);
    final soda = m[1].categories[1].items.single;
    expect(soda.isSoldOut(DateTime.utc(2100)), isTrue);
    expect(soldOutValue('-infinity'), isNull);
  });

  test('includeAll keeps inactive and hidden items for the editor', () {
    final all = menusFromRows(menuRows, overrides, includeAll: true);
    expect(all[1].categories[0].items.length, greaterThan(2));
  });
}
