import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';

void main() {
  group('Money', () {
    test('formats en_US currency', () {
      expect(const Money(1849).format(), r'$18.49');
      expect(const Money(5).format(), r'$0.05');
      expect(const Money(123456).format(), r'$1,234.56');
      expect(const Money(-250).format(), r'-$2.50');
    });

    test('formatCompact drops .00', () {
      expect(const Money(1500).formatCompact(), r'$15');
      expect(const Money(1550).formatCompact(), r'$15.50');
    });

    test('arithmetic stays in integer cents', () {
      expect(const Money(1099) + const Money(1), const Money(1100));
      expect(const Money(1099) - const Money(100), const Money(999));
      expect(const Money(150).times(3), const Money(450));
      expect([const Money(1), const Money(2)].sum(), const Money(3));
    });

    test('percentBps rounds half up to the cent', () {
      expect(const Money(1000).percentBps(1800), const Money(180)); // 18%
      expect(const Money(1).percentBps(5000), const Money(1)); // 0.5 → 1
      expect(const Money(333).percentBps(1500), const Money(50)); // 49.95
      expect(const Money(-333).percentBps(1500), const Money(-50));
    });

    test('tryParse accepts common inputs', () {
      expect(Money.tryParse(r'$12.50'), const Money(1250));
      expect(Money.tryParse('12.5'), const Money(1250));
      expect(Money.tryParse('12'), const Money(1200));
      expect(Money.tryParse('1,200.05'), const Money(120005));
      expect(Money.tryParse('abc'), isNull);
      expect(Money.tryParse('1.234'), isNull);
    });

    test('semanticLabel reads naturally', () {
      expect(const Money(1499).semanticLabel, '14 dollars 99');
      expect(const Money(100).semanticLabel, '1 dollar');
      expect(const Money(45).semanticLabel, '45 cents');
    });

    test('comparison', () {
      expect(const Money(1) < const Money(2), isTrue);
      expect(
        const Money(5).clamp(const Money(0), const Money(3)),
        const Money(3),
      );
    });
  });
}
