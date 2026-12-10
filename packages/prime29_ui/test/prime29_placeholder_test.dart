import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

void main() {
  testWidgets('Prime29Placeholder shows title and subtitle', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Prime29Placeholder(title: 'Prime29', subtitle: 'Coming soon'),
      ),
    );
    expect(find.text('Prime29'), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
  });
}
