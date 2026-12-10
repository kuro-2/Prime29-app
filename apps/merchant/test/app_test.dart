import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/app/app.dart';

void main() {
  testWidgets('MerchantApp launches to the placeholder home', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MerchantApp()));
    await tester.pumpAndSettle();
    expect(find.text('Prime29'), findsOneWidget);
  });
}
