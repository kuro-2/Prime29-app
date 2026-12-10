import 'package:prime29_data/prime29_data.dart';

/// "1,240" (en_US grouping).
String points(int n) {
  final digits = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

/// "+150" / "−50".
String signedPoints(int n) => n >= 0 ? '+${points(n)}' : '−${points(-n)}';

/// One activity line's title (DESIGN.md → Voice: short, specific).
String activityTitle(LedgerEntry e) => switch (e.type) {
  'earn_pending' => 'Pending — unlocks when your order is done',
  'earn_confirm' => e.reason ?? 'Order',
  'earn_void' => e.reason ?? 'Points reversed',
  'redeem_capture' => e.reason ?? 'Reward used',
  'expire' => e.reason ?? 'Points expired',
  'adjust' => 'From the restaurant: ${e.reason ?? 'adjustment'}',
  'bonus' => e.reason ?? 'Bonus points',
  'referral' => e.reason ?? 'Referral bonus',
  'birthday' => e.reason ?? 'Birthday gift',
  _ => e.reason ?? 'Points',
};

/// Tier progress, e.g. "1,240 / 1,500 to Silver".
String tierLine(LoyaltyMembership m) => switch (m.nextTier) {
  null => '${m.tier?.name ?? 'Member'} · top tier',
  final next =>
    '${points(m.earned12m)} / ${points(next.thresholdPoints)} to ${next.name}',
};

/// What the progress ring is counting toward.
String nextRewardLine(LoyaltyMembership m) => switch (m.nextReward) {
  null when m.rewards.isEmpty => 'Rewards coming soon',
  null => 'You can redeem any reward',
  final r => '${points(r.pointsCost - m.spendable)} pts to ${r.name}',
};

String _dollars(int cents) =>
    '\$${(cents / 100).toStringAsFixed(cents % 100 == 0 ? 0 : 2)}';

/// Plain-English summary of what a reward does.
String rewardDetail(LoyaltyReward r) {
  final what = switch (r.type) {
    'amount_off' => '${_dollars(r.value)} off your order',
    'percent_off' => '${r.value}% off your order',
    'free_delivery' => 'Free delivery',
    _ => r.description ?? 'A free item',
  };
  return r.minSubtotalCents > 0
      ? '$what · orders over ${_dollars(r.minSubtotalCents)}'
      : what;
}
