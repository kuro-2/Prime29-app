import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_data/prime29_data.dart';

void main() {
  const tiers = [
    LoyaltyTier(id: 'm', name: 'Member', thresholdPoints: 0),
    LoyaltyTier(id: 's', name: 'Silver', thresholdPoints: 1500),
    LoyaltyTier(id: 'g', name: 'Gold', thresholdPoints: 4000),
  ];
  const rewards = [
    LoyaltyReward(
      id: 'r1',
      name: r'$5 off',
      pointsCost: 500,
      type: 'amount_off',
    ),
    LoyaltyReward(
      id: 'r2',
      name: 'Gold pie',
      pointsCost: 600,
      type: 'free_item',
      tierId: 'g',
    ),
    LoyaltyReward(
      id: 'r3',
      name: r'$10 off',
      pointsCost: 900,
      type: 'amount_off',
    ),
  ];
  LoyaltyMembership m({
    int available = 700,
    int reserved = 0,
    bool flagged = false,
  }) => LoyaltyMembership(
    accountId: 'a',
    programId: 'p',
    restaurantId: 'r',
    restaurantName: "Tony's",
    programName: 'Club',
    pointsPerDollar: 10,
    referralCode: 'ABCD1234',
    available: available,
    pending: 0,
    reserved: reserved,
    earned12m: 750,
    tierId: 'm',
    flagged: flagged,
    tiers: tiers,
    rewards: rewards,
  );

  test('tier and progress', () {
    expect(m().tier!.name, 'Member');
    expect(m().nextTier!.name, 'Silver');
    expect(m().tierProgress, 0.5);
  });

  test(
    'redeemable rewards honour points, tier lock, reservations and flags',
    () {
      expect(m().canRedeem(rewards[0]), isTrue);
      expect(m().canRedeem(rewards[1]), isFalse, reason: 'Gold only');
      expect(m(reserved: 300).canRedeem(rewards[0]), isFalse);
      expect(m(flagged: true).canRedeem(rewards[0]), isFalse);
      expect(m().nextReward!.name, r'$10 off');
      expect(m().rewardProgress, closeTo(700 / 900, 1e-9));
    },
  );

  test('activity hides bookkeeping rows', () {
    LedgerEntry e(String type, String status) => LedgerEntry(
      id: 'x',
      type: type,
      points: 10,
      status: status,
      createdAt: DateTime(2030),
    );
    expect(e('earn_pending', 'pending').visible, isTrue);
    expect(e('earn_confirm', 'available').visible, isTrue);
    expect(e('earn_confirm', 'pending').visible, isFalse);
    expect(e('redeem_reserve', 'reserved').visible, isFalse);
    expect(e('redeem_capture', 'available').visible, isTrue);
  });

  test('liability parses', () {
    final l = LoyaltyLiability.fromJson({
      'members': 3,
      'available': 1200,
      'pending': 50,
      'value_cents': 120,
      'earned_30d': 900,
      'redeemed_30d': 500,
      'flagged': 1,
      'expiring_30d': null,
      'tiers': [
        {'name': 'Member', 'members': 3},
      ],
    });
    expect(l.valueCents, 120);
    expect(l.expiring30d, isNull);
    expect(l.tiers.single.members, 3);
  });
}
