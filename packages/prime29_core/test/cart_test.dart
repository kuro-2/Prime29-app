import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';

const _size = ModifierGroup(
  id: 'size',
  name: 'Size',
  required: true,
  minSelect: 1,
  maxSelect: 1,
  modifiers: [
    Modifier(id: 'med', name: 'Medium', isDefault: true),
    Modifier(id: 'lg', name: 'Large', priceCents: 300, position: 1),
  ],
);

const _toppings = ModifierGroup(
  id: 'top',
  name: 'Toppings',
  selection: ModifierSelection.multi,
  maxSelect: 3,
  allowPlacement: true,
  freeQuantity: 1,
  modifiers: [
    Modifier(id: 'pep', name: 'Pepperoni', priceCents: 200),
    Modifier(id: 'mush', name: 'Mushrooms', priceCents: 150),
    Modifier(id: 'oli', name: 'Olives', priceCents: 150),
    Modifier(id: 'bas', name: 'Basil', priceCents: 100),
  ],
);

const _crust = ModifierGroup(
  id: 'crust',
  name: 'Crust',
  required: true,
  minSelect: 1,
  maxSelect: 1,
  modifiers: [
    Modifier(id: 'hand', name: 'Hand-tossed'),
    Modifier(id: 'thin', name: 'Thin'),
  ],
);

const _pizza = MenuItem(
  id: 'pizza',
  restaurantId: 'r',
  name: 'Build Your Own',
  basePriceCents: 1299,
  modifierGroups: [_size, _crust, _toppings],
);

void main() {
  group('ItemConfig validation', () {
    test('defaults are preselected; missing required groups are issues', () {
      final c = ItemConfig.withDefaults(_pizza);
      expect(c.isSelected('size', 'med'), isTrue);
      expect(c.isValid, isFalse);
      expect(c.issues.single.groupId, 'crust');
      expect(c.issues.single.message, 'Choose 1');
    });

    test('single groups replace, required ones cannot be cleared', () {
      var c = ItemConfig.withDefaults(_pizza).toggle(_size, 'lg');
      expect(c.selectedIn('size').single.modifierId, 'lg');
      c = c.toggle(_size, 'lg');
      expect(c.selectedIn('size').single.modifierId, 'lg');
    });

    test('multi groups toggle and stop at max', () {
      var c = ItemConfig.withDefaults(_pizza)
          .toggle(_toppings, 'pep')
          .toggle(_toppings, 'mush')
          .toggle(_toppings, 'oli')
          .toggle(_toppings, 'bas');
      expect(c.selectedIn('top').length, 3);
      expect(c.isSelected('top', 'bas'), isFalse);
      c = c.toggle(_toppings, 'pep');
      expect(c.isSelected('top', 'pep'), isFalse);
    });

    test('min select on a multi group', () {
      const group = ModifierGroup(
        id: 'sides',
        name: 'Sides',
        selection: ModifierSelection.multi,
        minSelect: 2,
        maxSelect: 3,
        modifiers: [
          Modifier(id: 'a', name: 'A'),
          Modifier(id: 'b', name: 'B'),
        ],
      );
      const item = MenuItem(
        id: 'x',
        restaurantId: 'r',
        name: 'Combo',
        basePriceCents: 500,
        modifierGroups: [group],
      );
      final c = ItemConfig.withDefaults(item).toggle(group, 'a');
      expect(c.issues.single.message, 'Choose at least 2');
      expect(c.toggle(group, 'b').isValid, isTrue);
    });

    test('helper text', () {
      expect(ItemConfig.helperFor(_size), 'Required · Choose 1');
      expect(
        ItemConfig.helperFor(_toppings),
        'Optional · Choose up to 3 · First 1 free',
      );
    });
  });

  group('ItemConfig pricing estimate', () {
    test('base + size + toppings with first one free; halves cost full', () {
      final c = ItemConfig.withDefaults(_pizza)
          .toggle(_size, 'lg')
          .toggle(_crust, 'thin')
          .toggle(_toppings, 'pep')
          .toggle(_toppings, 'mush', placement: ToppingPlacement.left);
      // 1299 + 300 (large) + 0 (pep free) + 150 (mushrooms, half)
      expect(c.unitEstimateCents, 1749);
      expect(c.estimateFor(2), 3498);
      expect(c.chosen.map((m) => m.label), [
        'Large',
        'Thin',
        'Pepperoni',
        'Left half: Mushrooms',
      ]);
    });

    test('location price override is the base', () {
      final c = ItemConfig.withDefaults(
        _pizza.copyWith(locationPriceCents: 1399),
      ).toggle(_crust, 'hand');
      expect(c.unitEstimateCents, 1399);
    });

    test('placement changes keep selection', () {
      final c = ItemConfig.withDefaults(_pizza)
          .toggle(_toppings, 'oli')
          .setPlacement('top', 'oli', ToppingPlacement.right);
      expect(c.placementOf('top', 'oli'), ToppingPlacement.right);
    });
  });

  group('Cart', () {
    CartLine line(String id, {int qty = 1, String? notes, int unit = 1000}) =>
        CartLine(
          lineId: id,
          itemId: 'item',
          name: 'Pizza',
          unitEstimateCents: unit,
          quantity: qty,
          notes: notes,
        );

    const empty = Cart(
      restaurantId: 'r',
      restaurantName: "Tony's",
      locationId: 'l',
    );

    test('identical lines merge; different notes do not', () {
      final cart = empty
          .add(line('1'))
          .add(line('2', qty: 2))
          .add(line('3', notes: 'well done'));
      expect(cart.lines.length, 2);
      expect(cart.lines.first.quantity, 3);
      expect(cart.itemCount, 4);
      expect(cart.subtotalEstimateCents, 4000);
    });

    test('quantity 0 removes; restore puts it back in place', () {
      final cart = empty.add(line('1')).add(line('2', notes: 'x'));
      final removed = cart.setQuantity('1', 0);
      expect(removed.lines.single.lineId, '2');
      final back = removed.restore(cart.lines.first, 0);
      expect(back.lines.map((l) => l.lineId), ['1', '2']);
    });

    test('minimum order shortfall and progress', () {
      final cart = empty.add(line('1', unit: 1080));
      expect(cart.shortfallCents(1500), 420);
      expect(cart.minOrderProgress(1500), closeTo(0.72, 0.001));
      expect(cart.shortfallCents(1000), 0);
      expect(cart.minOrderProgress(0), 1);
    });

    test('unavailable lines are excluded from the estimate', () {
      final cart = empty
          .add(line('1'))
          .add(line('2', notes: 'x', unit: 500))
          .markUnavailable({'item'});
      expect(cart.subtotalEstimateCents, 0);
    });

    test('json round trip', () {
      final cart = empty
          .add(
            lineFromConfig(
              ItemConfig.withDefaults(_pizza).toggle(_crust, 'thin'),
              lineId: 'a',
              quantity: 2,
              notes: '  extra crispy ',
            ),
          )
          .withFulfillment(
            mode: FulfillmentMode.pickup,
            scheduledFor: DateTime.utc(2030, 1, 1, 19),
          )
          .withPromo('WELCOME20');
      final copy = Cart.fromJson(cart.toJson());
      expect(copy.mode, FulfillmentMode.pickup);
      expect(copy.scheduledFor, DateTime.utc(2030, 1, 1, 19));
      expect(copy.promoCode, 'WELCOME20');
      expect(copy.lines.single.notes, 'extra crispy');
      expect(copy.lines.single.modifierSummary, 'Medium · Thin');
      expect(copy.subtotalEstimateCents, 2598);
    });
  });
}
