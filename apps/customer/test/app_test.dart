import 'package:customer/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('first launch opens Home on the reel, no sign-up wall', (
    tester,
  ) async {
    usePhone(tester);
    final overrides = await testOverrides();
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const CustomerApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('NOW SHOWING'), findsOneWidget);
    expect(find.textContaining('Prime29'), findsWidgets);
    expect(find.text('RESERVE'), findsWidgets);
    expect(find.text('ORDER'), findsWidgets);
    expect(find.text('The Cut'), findsWidgets);
  });

  testWidgets('Order tab shows the restaurants and the menu', (tester) async {
    usePhone(tester);
    final overrides = await testOverrides(prefs: savedAddress);
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const CustomerApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order').last);
    await tester.pumpAndSettle();
    expect(find.text("Tony's Pizza"), findsWidgets);
    expect(find.text('Carry Out'), findsWidgets);
    expect(find.text('Gift Card'), findsOneWidget);
  });

  testWidgets('The Cut is members only for guests', (tester) async {
    usePhone(tester);
    final overrides = await testOverrides();
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const CustomerApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('The Cut').last);
    await tester.pumpAndSettle();
    expect(find.text('Members only'), findsOneWidget);
    expect(find.text('Activate it'), findsOneWidget);
  });
}
