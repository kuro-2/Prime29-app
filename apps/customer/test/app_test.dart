import 'package:customer/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Scrollable;

import 'helpers.dart';

void main() {
  testWidgets('first launch shows the welcome screen, no sign-up wall', (
    tester,
  ) async {
    usePhone(tester);
    final overrides = await testOverrides();
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const CustomerApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Good food, your way.'), findsOneWidget);
    expect(find.text('Use my location'), findsOneWidget);
    expect(find.text('Enter an address'), findsOneWidget);
  });

  testWidgets('with an address, Home lists restaurants that deliver there', (
    tester,
  ) async {
    usePhone(tester);
    final overrides = await testOverrides(prefs: savedAddress);
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const CustomerApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hey! What are we craving today?'), findsOneWidget);
    expect(find.text("Tony's Pizza"), findsOneWidget);
    expect(find.textContaining(r'$1.99 delivery'), findsOneWidget);
  });

  testWidgets('restaurant page shows Popular first and the open status', (
    tester,
  ) async {
    usePhone(tester);
    final overrides = await testOverrides(prefs: savedAddress);
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const CustomerApp()),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text("Tony's Pizza"),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text("Tony's Pizza"));
    await tester.pumpAndSettle();
    expect(find.text('Open until 11:00 PM'), findsOneWidget);
    expect(find.text('Popular'), findsWidgets);
    expect(find.textContaining('Delivery 25–35 min'), findsOneWidget);
  });
}
