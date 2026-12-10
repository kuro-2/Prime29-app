import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/app/app.dart';
import 'package:merchant/app/session.dart';

import 'helpers.dart';

void main() {
  testWidgets('signed out, the app opens on team sign-in', (tester) async {
    useIpadLandscape(tester);
    final overrides = await merchantOverrides(
      repo: MockMerchantRepository(),
      chime: FakeChime(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...overrides, currentUserProvider.overrideWithValue(null)],
        child: const MerchantApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Prime29 for restaurants'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
