import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/checkout/application/checkout_controller.dart';
import 'package:customer/features/checkout/application/payment_gateway.dart';
import 'package:customer/features/checkout/presentation/checkout_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

import 'helpers.dart';

class MockCheckoutRepository extends Mock implements CheckoutRepository;

class FakePaymentGateway implements PaymentGateway {
  PaymentResult next = const PaymentSucceeded();
  int calls = 0;

  @override
  Future<PaymentResult> pay(PaymentParams params) async {
    calls++;
    return next;
  }
}

Quote quoteWith({
  int total = 2345,
  int tip = 300,
  List<QuoteBlocker>? blockers,
}) => Quote.fromJson({
  'lines': [
    {
      'item_id': 'i-knots',
      'name': 'Garlic Knots',
      'quantity': 2,
      'unit_price_cents': 649,
      'line_total_cents': 1298,
      'modifiers': <Object>[],
    },
  ],
  'blockers': [
    for (final b in blockers ?? const <QuoteBlocker>[])
      {'code': b.code, 'message': b.message},
  ],
  'notices': <String>[],
  'subtotal_cents': 1298,
  'discount_cents': 0,
  'promo_discount_cents': 0,
  'reward_discount_cents': 0,
  'delivery_fee_cents': 199,
  'service_fee_cents': 130,
  'small_order_fee_cents': 0,
  'other_fees_cents': 0,
  'tax_cents': 100,
  'tip_cents': tip,
  'total_cents': total,
  'tip_base_cents': 1298,
  'tipping_allowed': true,
  'points_to_earn': 120,
  'eta': {'min': 30, 'max': 40},
  'promised_at': '2030-07-02T22:40:00Z',
  'tax_source': 'estimate',
  'promotion': null,
  'reward': null,
});

Future<(ProviderContainer, MockCheckoutRepository, FakePaymentGateway)>
setup() async {
  final repo = MockCheckoutRepository();
  final gateway = FakePaymentGateway();
  registerFallbackValue(
    const QuoteRequest(
      cart: Cart(restaurantId: 'r', restaurantName: 'r', locationId: 'l'),
    ),
  );
  registerFallbackValue(
    const PlaceOrderRequest(
      quote: QuoteRequest(
        cart: Cart(restaurantId: 'r', restaurantName: 'r', locationId: 'l'),
      ),
      quoteToken: 't',
      idempotencyKey: 'k',
      customerName: 'n',
    ),
  );
  when(() => repo.quote(any()))
      .thenAnswer((_) async => Ok(QuoteResponse(quoteWith(), 'token-1')));
  final c = ProviderContainer(
    overrides: [
      ...await testOverrides(prefs: savedAddress),
      checkoutRepositoryProvider.overrideWithValue(repo),
      paymentGatewayProvider.overrideWithValue(gateway),
    ],
  );
  c
      .read(cartControllerProvider.notifier)
      .add(
        restaurantId: 'r-tonys',
        restaurantName: "Tony's Pizza",
        locationId: 'l-hoboken',
        mode: FulfillmentMode.delivery,
        line: const CartLine(
          lineId: 'a',
          itemId: 'i-knots',
          name: 'Garlic Knots',
          unitEstimateCents: 649,
          quantity: 2,
        ),
      );
  return (c, repo, gateway);
}

const details = CheckoutDetails(name: 'Sam Rivera');

void main() {
  test(
    'loads the server quote; tip change re-quotes with the new tip',
    () async {
      final (c, repo, _) = await setup();
      addTearDown(c.dispose);
      final sub = c.listen(checkoutControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      expect(c.read(checkoutControllerProvider).quote?.totalCents, 2345);
      expect(c.read(checkoutControllerProvider).canPlace, isTrue);

      await c.read(checkoutControllerProvider.notifier).setTip(3);
      final sent =
          verify(() => repo.quote(captureAny())).captured.last as QuoteRequest;
      expect(sent.toJson()['tip'], {'percent_bps': 2500});
      expect(sent.toJson()['address'], isA<Map<String, Object?>>());
    },
  );

  test('price change asks for review; then pays and clears the cart', () async {
    final (c, repo, gateway) = await setup();
    addTearDown(c.dispose);
    final sub = c.listen(checkoutControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();

    var calls = 0;
    when(() => repo.placeOrder(any())).thenAnswer((_) async {
      calls++;
      if (calls == 1) {
        return Ok(
          PriceChanged(
            quote: quoteWith(total: 2445),
            token: 'token-2',
            previousTotalCents: 2345,
          ),
        );
      }
      return const Ok(
        OrderCreated(
          orderId: 'o-1',
          shortCode: 'AB12',
          payment: PaymentParams(clientSecret: 'pi_secret', customerId: 'cus'),
        ),
      );
    });
    final controller = c.read(checkoutControllerProvider.notifier);
    final key = c.read(checkoutControllerProvider).idempotencyKey;

    final first = await controller.place(details);
    expect(first, isA<NeedsReview>());
    expect((first as NeedsReview).newTotalCents, 2445);
    expect(c.read(checkoutControllerProvider).token, 'token-2');

    final second = await controller.place(details);
    expect(second, isA<Placed>());
    expect(gateway.calls, 1);
    expect(c.read(cartControllerProvider), isNull);
    final sent = verify(() => repo.placeOrder(captureAny())).captured
        .cast<PlaceOrderRequest>();
    expect(sent.map((r) => r.idempotencyKey).toSet(), {key});
    expect(sent.last.quoteToken, 'token-2');
  });

  test(
    'cancelled payment keeps the cart; validation stops bad input',
    () async {
      final (c, repo, gateway) = await setup();
      addTearDown(c.dispose);
      final sub = c.listen(checkoutControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      when(() => repo.placeOrder(any())).thenAnswer(
        (_) async => const Ok(
          OrderCreated(
            orderId: 'o-1',
            shortCode: 'AB12',
            payment: PaymentParams(clientSecret: 'pi_secret'),
          ),
        ),
      );
      gateway.next = const PaymentCancelled();
      final controller = c.read(checkoutControllerProvider.notifier);
      expect(await controller.place(details), isA<PaymentDismissed>());
      expect(c.read(cartControllerProvider), isNotNull);

      final bad = await controller.place(
        const CheckoutDetails(name: ' ', phone: '123'),
      );
      expect(bad, isA<PlaceProblem>());
    },
  );

  testWidgets('screen shows the server total and blockers', (tester) async {
    usePhone(tester);
    final (c, repo, _) = await setup();
    addTearDown(c.dispose);
    when(() => repo.quote(any())).thenAnswer(
      (_) async => Ok(
        QuoteResponse(
          quoteWith(
            blockers: const [
              QuoteBlocker(code: 'closed', message: "Tony's Pizza is closed."),
            ],
          ),
          null,
        ),
      ),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: Prime29Theme.light(),
          home: const CheckoutScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Tony's Pizza is closed."), findsOneWidget);
    expect(find.text('Sam Rivera'), findsNothing);
    final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(button.onPressed, isNull);
    expect(button.trailing, r'$23.45');
  });
}
