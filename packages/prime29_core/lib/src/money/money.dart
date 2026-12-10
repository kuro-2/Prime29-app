import 'package:intl/intl.dart';
import 'package:meta/meta.dart';

/// US dollars as integer cents. Never use `double` for money (CLAUDE.md §4).
///
/// Client-side arithmetic is for *estimates* only; the `quote_order` Edge
/// Function is the authority on every final amount.
@immutable
class Money implements Comparable<Money> {
  const new(this.cents);

  const new zero() : cents = 0;

  /// Parses user input like "12.5", "$12.50" or "12". Returns null if invalid.
  static Money? tryParse(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s$,]'), '');
    final match = RegExp(r'^(-)?(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
    if (match == null) return null;
    final dollars = int.parse(match.group(2)!);
    final fraction = (match.group(3) ?? '').padRight(2, '0');
    final cents = dollars * 100 + int.parse(fraction.isEmpty ? '0' : fraction);
    return Money(match.group(1) == null ? cents : -cents);
  }

  final int cents;

  static final _format = NumberFormat.simpleCurrency(locale: 'en_US');
  static final _wholeFormat = NumberFormat.simpleCurrency(
    locale: 'en_US',
    decimalDigits: 0,
  );

  bool get isZero => cents == 0;
  bool get isNegative => cents < 0;
  bool get isPositive => cents > 0;

  Money operator +(Money other) => Money(cents + other.cents);
  Money operator -(Money other) => Money(cents - other.cents);
  Money operator -() => Money(-cents);

  /// Multiplies by an integer quantity.
  Money times(int quantity) => Money(cents * quantity);

  /// Applies basis points (1 bp = 0.01%) with half-up rounding to the cent.
  Money percentBps(int bps) => Money(_roundHalfUp(cents * bps, 10000));

  /// Clamps into `[min, max]`.
  Money clamp(Money min, Money max) => Money(cents.clamp(min.cents, max.cents));

  bool operator <(Money other) => cents < other.cents;
  bool operator <=(Money other) => cents <= other.cents;
  bool operator >(Money other) => cents > other.cents;
  bool operator >=(Money other) => cents >= other.cents;

  /// "$18.49"
  String format() => _format.format(cents / 100);

  /// "$18" when whole dollars, otherwise "$18.49".
  String formatCompact() =>
      cents % 100 == 0 ? _wholeFormat.format(cents / 100) : format();

  /// Screen-reader text: "18 dollars 49" (DESIGN.md §11).
  String get semanticLabel {
    final abs = cents.abs();
    final dollars = abs ~/ 100;
    final rest = abs % 100;
    final sign = cents < 0 ? 'minus ' : '';
    final d = dollars == 1 ? 'dollar' : 'dollars';
    if (rest == 0) return '$sign$dollars $d';
    if (dollars == 0) return '$sign$rest cents';
    return '$sign$dollars $d $rest';
  }

  static int _roundHalfUp(int numerator, int denominator) {
    final negative = (numerator < 0) != (denominator < 0);
    final n = numerator.abs();
    final d = denominator.abs();
    final q = (n * 2 + d) ~/ (d * 2);
    return negative ? -q : q;
  }

  @override
  int compareTo(Money other) => cents.compareTo(other.cents);

  @override
  bool operator ==(Object other) => other is Money && other.cents == cents;

  @override
  int get hashCode => cents.hashCode;

  @override
  String toString() => format();
}

extension MoneySum on Iterable<Money> {
  Money sum() => fold(const Money.zero(), (a, b) => a + b);
}
