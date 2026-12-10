import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/discovery/application/discovery_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';

import 'helpers.dart';

CartLine line(String id, {String item = 'i-knots', int unit = 649}) => CartLine(
  lineId: id,
  itemId: item,
  name: 'Garlic Knots',
  unitEstimateCents: unit,
  quantity: 1,
);

void main() {
  test('adds lines; another restaurant needs confirmation', () async {
    final c = containerWith(await testOverrides());
    addTearDown(c.dispose);
    final cart = c.read(cartControllerProvider.notifier);

    expect(
      cart.add(
        restaurantId: 'r-tonys',
        restaurantName: "Tony's Pizza",
        locationId: 'l-hoboken',
        mode: FulfillmentMode.delivery,
        line: line('a'),
      ),
      AddOutcome.added,
    );
    expect(
      cart.add(
        restaurantId: 'r-other',
        restaurantName: 'Smash Shack',
        locationId: 'l-2',
        mode: FulfillmentMode.delivery,
        line: line('b'),
      ),
      AddOutcome.otherRestaurant,
    );
    expect(c.read(cartControllerProvider)!.restaurantId, 'r-tonys');

    cart.add(
      restaurantId: 'r-other',
      restaurantName: 'Smash Shack',
      locationId: 'l-2',
      mode: FulfillmentMode.delivery,
      line: line('b'),
      replace: true,
    );
    final now = c.read(cartControllerProvider)!;
    expect(now.restaurantName, 'Smash Shack');
    expect(now.lines.single.lineId, 'b');
  });

  test('cart survives a restart (local persistence)', () async {
    final overrides = await testOverrides();
    final first = containerWith(overrides);
    first
        .read(cartControllerProvider.notifier)
        .add(
          restaurantId: 'r-tonys',
          restaurantName: "Tony's Pizza",
          locationId: 'l-hoboken',
          mode: FulfillmentMode.pickup,
          line: line('a'),
        );
    first.dispose();

    final second = containerWith(overrides);
    addTearDown(second.dispose);
    final restored = second.read(cartControllerProvider)!;
    expect(restored.mode, FulfillmentMode.pickup);
    expect(restored.subtotalEstimateCents, 649);
  });

  test('removing the last line empties the cart; undo restores it', () async {
    final c = containerWith(await testOverrides());
    addTearDown(c.dispose);
    final cart = c.read(cartControllerProvider.notifier)
      ..add(
        restaurantId: 'r-tonys',
        restaurantName: "Tony's Pizza",
        locationId: 'l-hoboken',
        mode: FulfillmentMode.delivery,
        line: line('a'),
      );
    final removed = c.read(cartControllerProvider)!.lines.single;
    final index = cart.remove('a');
    expect(c.read(cartControllerProvider), isNull);
    cart
      ..add(
        restaurantId: 'r-tonys',
        restaurantName: "Tony's Pizza",
        locationId: 'l-hoboken',
        mode: FulfillmentMode.delivery,
        line: line('z', item: 'i-pizza', unit: 1499),
      )
      ..restore(removed, index);
    expect(c.read(cartControllerProvider)!.lines.first.lineId, 'a');
  });

  test('sort keeps open restaurants first', () {
    RestaurantListing listing(
      String id, {
      required bool open,
      double miles = 1,
    }) => RestaurantListing(
      restaurant: tonys.copyWith(id: id),
      location: location,
      spot: spotWith(open: open, miles: miles),
    );
    final sorted = sortListings([
      listing('closed', open: false, miles: 0.1),
      listing('far', open: true, miles: 5),
      listing('near', open: true, miles: 1),
    ], HomeSort.distance);
    expect(sorted.map((l) => l.restaurant.id), ['near', 'far', 'closed']);
  });
}
