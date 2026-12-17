import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/restaurant/application/restaurant_providers.dart';
import 'package:customer/features/restaurant/presentation/item_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

import 'helpers.dart';

void main() {
  testWidgets('required group blocks add, then the item is added', (
    tester,
  ) async {
    usePhone(tester);
    final overrides = await testOverrides();
    final container = ProviderContainer(overrides: overrides);
    addTearDown(container.dispose);
    final data = RestaurantPageData(
      restaurant: tonys,
      location: location,
      status: const LocationStatus(isOpen: true),
      sections: buildSections(const [menu], {'menu-1'}, now),
      mode: FulfillmentMode.delivery,
      spot: spot,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: Prime29Theme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      showItemSheet(context, data: data, item: pizza),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Required · Choose 1'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Required · Choose 1'), findsOneWidget);
    await tester.tap(find.text('ADD TO ORDER'));
    await tester.pumpAndSettle();
    expect(find.text('Required · Choose 1 · Choose 1'), findsOneWidget);
    expect(container.read(cartControllerProvider), isNull);

    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();
    expect(find.text(r'$17.99'), findsOneWidget);
    await tester.tap(find.text('ADD TO ORDER'));
    await tester.pumpAndSettle();

    final cart = container.read(cartControllerProvider)!;
    expect(cart.lines.single.name, 'Margherita');
    expect(cart.lines.single.modifierSummary, 'Large');
    expect(cart.subtotalEstimateCents, 1799);
  });
}
