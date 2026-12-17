import 'package:customer/features/orders/application/order_providers.dart';
import 'package:customer/features/orders/presentation/order_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

import 'helpers.dart';

OrderDetail detail(OrderStatus status, {FulfillmentMode? mode, int? rated}) =>
    OrderDetail(
      order: Order(
        id: 'o-1',
        shortCode: 'AB12',
        restaurantId: 'r-tonys',
        locationId: 'l-hoboken',
        mode: mode ?? FulfillmentMode.delivery,
        status: status,
        createdAt: DateTime(2030, 7, 2, 18),
        promisedAt: DateTime(2030, 7, 2, 18, 40),
        completedAt: DateTime(2030, 7, 2, 18, 38),
        totalCents: 2659,
        pointsEarned: 219,
        addressSnapshot: const {'line1': '221 Washington St'},
        orderItems: const [
          OrderItem(
            id: 'oi',
            nameSnapshot: 'Garlic Knots',
            unitPriceCents: 649,
            quantity: 2,
            lineTotalCents: 1298,
            itemId: 'i-knots',
          ),
        ],
      ),
      place: const OrderPlace(
        restaurantName: "Tony's Pizza",
        restaurantSlug: 'tonys-pizza',
        locationName: 'Hoboken',
        line1: '1 Main St',
        city: 'Hoboken',
        lat: 40.7,
        lng: -74,
      ),
      rated: rated,
    );

Future<void> pump(WidgetTester tester, OrderDetail d) async {
  usePhone(tester);
  final overrides = await testOverrides();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...overrides,
        liveOrderProvider.overrideWith((ref, id) => Stream.value(d)),
        ticker.overrideWith((ref) => Stream.value(now)),
      ],
      child: MaterialApp(
        theme: Prime29Theme.light(),
        home: const OrderScreen(orderId: 'o-1'),
      ),
    ),
  );
  // The live step pulses forever, so pump past the entrance motion instead
  // of waiting to settle.
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  testWidgets('delivery in progress: headline, ETA and cancel hidden', (
    tester,
  ) async {
    await pump(tester, detail(OrderStatus.outForDelivery));
    // Headline and the current step label.
    expect(find.text('On its way'), findsNWidgets(2));
    expect(find.text('Arriving 6:40 PM'), findsOneWidget);
    expect(find.text('in 40 min'), findsOneWidget);
    expect(find.text('Cancel order'), findsNothing);
    expect(find.text("I'M HERE"), findsNothing);
  });

  testWidgets('curbside before ready offers "I\'m here" and cancel', (
    tester,
  ) async {
    await pump(
      tester,
      detail(OrderStatus.placed, mode: FulfillmentMode.curbside),
    );
    expect(find.text("We've got your order"), findsOneWidget);
    expect(find.text("I'M HERE"), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cancel order'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Cancel order'), findsOneWidget);
  });

  testWidgets('delivered and unrated shows points and the rating card', (
    tester,
  ) async {
    await pump(tester, detail(OrderStatus.delivered));
    expect(find.text('Enjoy your meal'), findsOneWidget);
    expect(find.text('Delivered 6:38 PM'), findsOneWidget);
    expect(find.text('How was your food?'), findsOneWidget);
    expect(find.textContaining('219'), findsWidgets);
  });
}
