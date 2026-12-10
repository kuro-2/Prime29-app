import 'package:customer/features/rewards/domain/rewards_copy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_data/prime29_data.dart';

void main() {
  const tiers = [
    LoyaltyTier(id: 'm', name: 'Member', thresholdPoints: 0),
    LoyaltyTier(id: 's', name: 'Silver', thresholdPoints: 1500),
  ];
  LoyaltyMembership m({int available = 1240, String tier = 'm'}) =>
      LoyaltyMembership(
        accountId: 'a',
        programId: 'p',
        restaurantId: 'r',
        restaurantName: "Tony's",
        programName: 'Club',
        pointsPerDollar: 10,
        referralCode: 'ABCD1234',
        available: available,
        pending: 0,
        reserved: 0,
        earned12m: 1240,
        tierId: tier,
        tiers: tiers,
        rewards: const [
          LoyaltyReward(
            id: 'r',
            name: r'$10 off',
            pointsCost: 1500,
            type: 'amount_off',
            value: 1000,
          ),
        ],
      );

  test('progress copy', () {
    expect(tierLine(m()), '1,240 / 1,500 to Silver');
    expect(tierLine(m(tier: 's')), 'Silver · top tier');
    expect(nextRewardLine(m()), r'260 pts to $10 off');
    expect(nextRewardLine(m(available: 2000)), 'You can redeem any reward');
  });

  test('reward and activity copy', () {
    expect(
      rewardDetail(
        const LoyaltyReward(
          id: 'x',
          name: 'x',
          pointsCost: 1,
          type: 'amount_off',
          value: 550,
          minSubtotalCents: 2000,
        ),
      ),
      r'$5.50 off your order · orders over $20',
    );
    expect(signedPoints(150), '+150');
    expect(signedPoints(-1200), '−1,200');
    expect(
      activityTitle(
        LedgerEntry(
          id: 'e',
          type: 'adjust',
          points: 50,
          status: 'available',
          reason: 'Cold pizza',
          createdAt: DateTime(2030),
        ),
      ),
      'From the restaurant: Cold pizza',
    );
  });
}
