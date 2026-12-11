import 'dart:convert';

import 'package:customer/app/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;
import 'package:mocktail/mocktail.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockRestaurantRepository extends Mock implements RestaurantRepository;

class MockDiscoveryRepository extends Mock implements DiscoveryRepository;

final now = DateTime(2030, 7, 2, 18);

const size = ModifierGroup(
  id: 'g-size',
  name: 'Size',
  required: true,
  minSelect: 1,
  maxSelect: 1,
  modifiers: [
    Modifier(id: 'm-med', name: 'Medium'),
    Modifier(id: 'm-lg', name: 'Large', priceCents: 300),
  ],
);

const pizza = MenuItem(
  id: 'i-pizza',
  restaurantId: 'r-tonys',
  name: 'Margherita',
  basePriceCents: 1499,
  badges: ['Popular'],
  modifierGroups: [size],
);

const knots = MenuItem(
  id: 'i-knots',
  restaurantId: 'r-tonys',
  name: 'Garlic Knots',
  basePriceCents: 649,
);

const location = Location(
  id: 'l-hoboken',
  restaurantId: 'r-tonys',
  name: 'Hoboken',
  line1: '100 Washington St',
  city: 'Hoboken',
  state: 'NJ',
  zip: '07030',
  lat: 40.74,
  lng: -74.03,
  ratingAvg: 4.7,
  ratingCount: 1200,
);

const tonys = Restaurant(
  id: 'r-tonys',
  name: "Tony's Pizza",
  slug: 'tonys-pizza',
  cuisine: ['Pizza'],
  priceLevel: 2,
  locations: [location],
);

const menu = Menu(
  id: 'menu-1',
  name: 'All day',
  categories: [
    MenuCategory(id: 'c-pizza', name: 'Pizza', items: [pizza]),
    MenuCategory(id: 'c-sides', name: 'Sides', items: [knots]),
  ],
);

const spot = DiscoveredLocation(
  locationId: 'l-hoboken',
  restaurantId: 'r-tonys',
  distanceMiles: 0.4,
  etaMin: 25,
  etaMax: 35,
  isOpen: true,
  zoneId: 'z1',
  deliveryFeeCents: 199,
  deliveryMinCents: 1500,
);

/// Fake repositories returning the fixtures above.
({MockRestaurantRepository restaurants, MockDiscoveryRepository discovery})
fakeRepos() {
  registerFallbackValue(FulfillmentMode.delivery);
  final restaurants = MockRestaurantRepository();
  final discovery = MockDiscoveryRepository();
  when(restaurants.listRestaurants).thenAnswer((_) async => const Ok([tonys]));
  when(
    () => restaurants.getMenus(
      restaurantId: any(named: 'restaurantId'),
      locationId: any(named: 'locationId'),
    ),
  ).thenAnswer((_) async => const Ok([menu]));
  when(
    () => restaurants.liveChanges(
      restaurantId: any(named: 'restaurantId'),
      locationId: any(named: 'locationId'),
    ),
  ).thenAnswer((_) => const Stream.empty());
  when(
    () => discovery.discover(
      lat: any(named: 'lat'),
      lng: any(named: 'lng'),
      mode: any(named: 'mode'),
    ),
  ).thenAnswer((_) async => const Ok([spot]));
  when(discovery.offers).thenAnswer((_) async => const Ok([]));
  when(() => discovery.activeMenuIds(any()))
      .thenAnswer((_) async => const Ok({'menu-1'}));
  when(() => discovery.status(any())).thenAnswer(
    (_) async => Ok(
      LocationStatus(isOpen: true, closesAt: now.add(const Duration(hours: 5))),
    ),
  );
  when(() => discovery.loyaltyProgram(any()))
      .thenAnswer((_) async => const Ok(null));
  when(() => discovery.upsellItemIds(any()))
      .thenAnswer((_) async => const Ok(['i-knots']));
  return (restaurants: restaurants, discovery: discovery);
}

/// Provider overrides for widget/unit tests.
Future<List<Override>> testOverrides({
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final repos = fakeRepos();
  return [
    prefsProvider.overrideWithValue(p),
    clockProvider.overrideWithValue(() => now),
    restaurantRepositoryProvider.overrideWithValue(repos.restaurants),
    discoveryRepositoryProvider.overrideWithValue(repos.discovery),
  ];
}

/// Saved fulfillment with a Hoboken address.
final savedAddress = <String, Object>{
  'fulfillment.v1': jsonEncode({
    'mode': 'delivery',
    'address': {
      'line1': '221 Washington St',
      'city': 'Hoboken',
      'state': 'NJ',
      'zip': '07030',
      'lat': 40.7406,
      'lng': -74.0303,
    },
  }),
};

ProviderContainer containerWith(List<Override> overrides) =>
    ProviderContainer(overrides: overrides);

DiscoveredLocation spotWith({required bool open, double miles = 1}) =>
    DiscoveredLocation(
      locationId: 'l-hoboken',
      restaurantId: 'r-tonys',
      distanceMiles: miles,
      etaMin: 25,
      etaMax: 35,
      isOpen: open,
    );

/// Lays the test out on an iPhone-sized screen (390×844 pt @3x).
void usePhone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Pip idles (bob, blink) forever unless reduced motion is on, which
  // would never let pumpAndSettle settle.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}
