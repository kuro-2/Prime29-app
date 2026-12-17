import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

Widget _wrap(Widget child, {bool reduceMotion = false, double scale = 1}) {
  return MaterialApp(
    theme: Prime29Theme.light(),
    home: MediaQuery(
      data: MediaQueryData(
        disableAnimations: reduceMotion,
        textScaler: TextScaler.linear(scale),
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('Prime29Theme', () {
    testWidgets('exposes every token extension via context', (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(ctx.tokens.tomato, Prime29Colors.light.tomato);
      expect(ctx.space.s4, 16);
      expect(ctx.space.screenPhone, 20);
      expect(ctx.radius.m, 16);
      expect(ctx.motion.base.duration, const Duration(milliseconds: 240));
      expect(ctx.text.price.fontFeatures, isNotEmpty);
    });

    test('dark theme uses dark paper', () {
      final dark = Prime29Theme.dark();
      expect(dark.scaffoldBackgroundColor, const Color(0xFF171717));
    });
  });

  group('PrimaryButton', () {
    testWidgets('calls onPressed and exposes label', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          PrimaryButton(
            label: 'Add to cart',
            trailing: r'$18.49',
            onPressed: () => taps++,
          ),
        ),
      );
      await tester.tap(find.text('ADD TO CART'));
      expect(taps, 1);
      expect(find.text(r'$18.49'), findsOneWidget);
    });

    testWidgets('loading hides the label and blocks taps', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          PrimaryButton(
            label: 'Place order',
            loading: true,
            onPressed: () => taps++,
          ),
        ),
      );
      expect(find.text('PLACE ORDER'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(PrimaryButton));
      expect(taps, 0);
    });

    testWidgets('does not overflow at 200% text', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 320,
            child: PrimaryButton(
              label: 'Go to checkout',
              trailing: r'$132.18',
              onPressed: () {},
            ),
          ),
          scale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('QuantityStepper', () {
    testWidgets('respects min and max', (tester) async {
      var value = 1;
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => QuantityStepper(
              value: value,
              max: 2,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Decrease quantity'));
      expect(value, 1);
      await tester.tap(find.bySemanticsLabel('Increase quantity'));
      await tester.pump();
      expect(value, 2);
      await tester.tap(find.bySemanticsLabel('Increase quantity'));
      await tester.pump();
      expect(value, 2);
    });
  });

  group('SegmentedSwitch', () {
    testWidgets('changes value and marks selection', (tester) async {
      var mode = 'delivery';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => SizedBox(
              width: 300,
              child: SegmentedSwitch<String>(
                value: mode,
                onChanged: (v) => setState(() => mode = v),
                options: const [
                  SegmentOption(value: 'delivery', label: 'Delivery'),
                  SegmentOption(value: 'pickup', label: 'Pickup'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Pickup'));
      await tester.pumpAndSettle();
      expect(mode, 'pickup');
    });
  });

  group('ShakeOnError', () {
    testWidgets('does not move under reduce motion', (tester) async {
      final controller = ShakeController();
      await tester.pumpWidget(
        _wrap(
          ShakeOnError(controller: controller, child: const Text('Size')),
          reduceMotion: true,
        ),
      );
      controller.shake();
      await tester.pump(const Duration(milliseconds: 60));
      final transform = tester.widget<Transform>(
        find
            .ancestor(of: find.text('Size'), matching: find.byType(Transform))
            .first,
      );
      expect(transform.transform.getTranslation().x, 0);
    });
  });

  group('RollingNumber', () {
    testWidgets('settles on the final formatted value', (tester) async {
      await tester.pumpWidget(
        _wrap(RollingNumber(value: 2740, format: (v) => 'v$v')),
      );
      await tester.pumpWidget(
        _wrap(RollingNumber(value: 3000, format: (v) => 'v$v')),
      );
      await tester.pumpAndSettle();
      expect(find.text('v3000'), findsOneWidget);
    });
  });

  group('UsPhoneFormatter', () {
    test('masks US numbers and drops a leading 1', () {
      final f = UsPhoneFormatter();
      String fmt(String s) => f
          .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: s))
          .text;
      expect(fmt('5551234567'), '(555) 123-4567');
      expect(fmt('15551234567'), '(555) 123-4567');
      expect(fmt('555'), '(555');
      expect(PhoneField.digitsOf('(555) 123-4567'), '5551234567');
      expect(PhoneField.digitsOf('(555) 123'), isNull);
    });
  });

  group('LoyaltyCard.formatPoints', () {
    test('adds thousands separators', () {
      expect(LoyaltyCard.formatPoints(1240), '1,240');
      expect(LoyaltyCard.formatPoints(1000000), '1,000,000');
      expect(LoyaltyCard.formatPoints(999), '999');
    });
  });
}
