import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/features/loyalty/domain/loyalty_drafts.dart';

void main() {
  test('earn preview mirrors the server rule', () {
    const p = ProgramDraft(minOrderToEarnCents: 1000);
    expect(p.earnFor(2500), 250);
    expect(p.earnFor(2500, multiplier: 1.25), 312);
    expect(p.earnFor(999), 0);
    expect(const ProgramDraft(pointsPerDollar: 15).earnFor(1999), 299);
  });

  test('plain-English summary', () {
    const p = ProgramDraft(referralPointsReferrer: 250);
    final s = p.summary(const [
      RewardDraft(name: r'$10 off', pointsCost: 900, value: 1000),
      RewardDraft(name: r'$5 off'),
      RewardDraft(name: 'Hidden', pointsCost: 100, active: false),
    ]);
    expect(
      s,
      r'Customers earn 10 points per $1. 500 points = $5 off. '
      'Points expire after 12 months without an order. '
      'Referrals earn 250 points.',
    );
    expect(
      const ProgramDraft(
        expiryPolicy: 'rolling',
        expiryMonths: 6,
      ).summary(const []),
      contains('expire 6 months after they are earned'),
    );
  });

  test('validation', () {
    expect(const ProgramDraft().problem, isNull);
    expect(const ProgramDraft(pointsPerDollar: 0).problem, isNotNull);
    expect(const ProgramDraft(earnCapPerDay: 50).problem, isNotNull);
    expect(const ProgramDraft(name: ' ').problem, isNotNull);
    expect(const TierDraft(name: 'Gold', multiplier: 0.5).problem, isNotNull);
    expect(const RewardDraft(name: 'x', type: 'free_item').problem, isNotNull);
    expect(
      const RewardDraft(name: 'x', type: 'percent_off', value: 120).problem,
      isNotNull,
    );
    final start = DateTime(2030);
    expect(
      BonusEventDraft(name: 'x', startsAt: start, endsAt: start).problem,
      isNotNull,
    );
    expect(
      BonusEventDraft(
        name: 'Double',
        startsAt: start,
        endsAt: start.add(const Duration(days: 1)),
      ).problem,
      isNull,
    );
  });

  test('rows send only what the type uses', () {
    final row = const RewardDraft(
      name: 'Free delivery',
      type: 'free_delivery',
      itemId: 'i',
    ).toRow('p');
    expect(row['value'], 0);
    expect(row['item_id'], isNull);
    expect(groupDigits(1234567), '1,234,567');
  });
}
