import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/features/orders/presentation/board_alarm.dart';
import 'package:merchant/features/orders/presentation/board_screen.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

import 'helpers.dart';

final newOrder = Order(
  id: 'o-new',
  shortCode: 'A7K2',
  restaurantId: 'r-tonys',
  locationId: 'l-hoboken',
  mode: FulfillmentMode.pickup,
  status: OrderStatus.placed,
  createdAt: DateTime(2030, 7, 2, 18, 28),
  promisedAt: DateTime(2030, 7, 2, 18, 50),
  totalCents: 3218,
  instructions: 'Peanut allergy',
  customerSnapshot: const {'name': 'Maria Lopez', 'phone': '+12015550101'},
  orderItems: const [
    OrderItem(
      id: 'oi',
      nameSnapshot: 'Build Your Own',
      unitPriceCents: 1749,
      quantity: 1,
      lineTotalCents: 1749,
      modifiers: [
        OrderItemModifier(
          group: 'Toppings',
          name: 'Mushrooms',
          placement: 'left',
        ),
      ],
    ),
  ],
);

final Order cooking = newOrder.copyWith(
  id: 'o-prep',
  shortCode: 'B3Q9',
  status: OrderStatus.preparing,
  instructions: null,
  customerSnapshot: const {'name': 'Sam'},
);

Future<void> pumpBoard(
  WidgetTester tester, {
  required MockMerchantRepository repo,
  required FakeChime chime,
}) async {
  useIpadLandscape(tester);
  final overrides = await merchantOverrides(
    repo: repo,
    chime: chime,
    orders: [newOrder, cooking],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: Prime29Theme.light(),
        home: Scaffold(
          body: BoardAlarm(
            onBoard: true,
            onView: (_) {},
            child: const BoardScreen(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() => registerFallbackValue(MerchantAction.accept));

  testWidgets('iPad board: columns, chime until opened, accept with prep', (
    tester,
  ) async {
    final repo = MockMerchantRepository();
    final chime = FakeChime();
    when(
      () => repo.act(
        any(),
        any(),
        prepMinutes: any(named: 'prepMinutes'),
        reason: any(named: 'reason'),
        amountCents: any(named: 'amountCents'),
      ),
    ).thenAnswer((_) async => const Ok(null));

    await pumpBoard(tester, repo: repo, chime: chime);

    expect(find.text('#A7K2'), findsOneWidget);
    expect(find.text('#B3Q9'), findsOneWidget);
    expect(find.text('Maria'), findsOneWidget);
    expect(chime.playing, isTrue, reason: 'new order chimes');

    await tester.tap(find.text('#A7K2'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(chime.playing, isFalse, reason: 'opening acknowledges it');

    // Detail panel: big code, halves, allergy highlight, prep chips.
    expect(find.text('Left half: Mushrooms'), findsOneWidget);
    expect(find.text('Allergy: Peanut allergy'), findsOneWidget);
    await tester.tap(find.text('30 min'));
    await tester.pump();
    await tester.tap(find.text('Accept · 30 min'));
    await tester.pump();
    verify(
      () => repo.act(
        'o-new',
        MerchantAction.accept,
        prepMinutes: 30,
        reason: any(named: 'reason'),
        amountCents: any(named: 'amountCents'),
      ),
    ).called(1);
  });
}
