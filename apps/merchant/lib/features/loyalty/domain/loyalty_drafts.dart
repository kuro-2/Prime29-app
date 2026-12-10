import 'package:prime29_core/prime29_core.dart';

int _int(Object? v) => (v as num? ?? 0).toInt();

/// "1,240".
String groupDigits(int n) {
  final digits = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

/// Program settings as the form edits them.
class ProgramDraft {
  const new({
    this.id,
    this.name = 'Rewards',
    this.active = true,
    this.pointsPerDollar = 10,
    this.minOrderToEarnCents = 0,
    this.expiryPolicy = 'inactivity',
    this.expiryMonths = 12,
    this.birthdayRewardId,
    this.referralPointsReferrer = 0,
    this.referralPointsReferee = 0,
    this.referralMinOrderCents = 0,
    this.maxRewardsPerOrder = 1,
    this.stackWithPromos = false,
    this.pointValueMillicents = 100,
    this.earnCapPerDay = 0,
    this.firstOrderBonus = 0,
  });

  factory fromRow(Map<String, dynamic> r) => ProgramDraft(
    id: r['id'] as String?,
    name: r['name'] as String? ?? 'Rewards',
    active: r['active'] as bool? ?? true,
    pointsPerDollar: (r['points_per_dollar'] as num? ?? 10).toDouble(),
    minOrderToEarnCents: _int(r['min_order_to_earn_cents']),
    expiryPolicy: r['expiry_policy'] as String? ?? 'inactivity',
    expiryMonths: _int(r['expiry_months']),
    birthdayRewardId: r['birthday_reward_id'] as String?,
    referralPointsReferrer: _int(r['referral_points_referrer']),
    referralPointsReferee: _int(r['referral_points_referee']),
    referralMinOrderCents: _int(r['referral_min_order_cents']),
    maxRewardsPerOrder: _int(r['max_rewards_per_order']),
    stackWithPromos: r['stack_with_promos'] as bool? ?? false,
    pointValueMillicents: _int(r['point_value_millicents']),
    earnCapPerDay: _int(r['earn_cap_per_day']),
    firstOrderBonus: _int(r['first_order_bonus']),
  );

  final String? id;
  final String name;
  final bool active;
  final double pointsPerDollar;
  final int minOrderToEarnCents;

  /// inactivity | rolling.
  final String expiryPolicy;
  final int expiryMonths;
  final String? birthdayRewardId;
  final int referralPointsReferrer;
  final int referralPointsReferee;
  final int referralMinOrderCents;
  final int maxRewardsPerOrder;
  final bool stackWithPromos;

  /// What one point is worth to you, in 1/1000 of a cent (liability).
  final int pointValueMillicents;

  /// 0 = no daily cap.
  final int earnCapPerDay;
  final int firstOrderBonus;

  ProgramDraft copyWith({
    String? name,
    bool? active,
    double? pointsPerDollar,
    int? minOrderToEarnCents,
    String? expiryPolicy,
    int? expiryMonths,
    String? Function()? birthdayRewardId,
    int? referralPointsReferrer,
    int? referralPointsReferee,
    int? referralMinOrderCents,
    int? maxRewardsPerOrder,
    bool? stackWithPromos,
    int? pointValueMillicents,
    int? earnCapPerDay,
    int? firstOrderBonus,
  }) => ProgramDraft(
    id: id,
    name: name ?? this.name,
    active: active ?? this.active,
    pointsPerDollar: pointsPerDollar ?? this.pointsPerDollar,
    minOrderToEarnCents: minOrderToEarnCents ?? this.minOrderToEarnCents,
    expiryPolicy: expiryPolicy ?? this.expiryPolicy,
    expiryMonths: expiryMonths ?? this.expiryMonths,
    birthdayRewardId: birthdayRewardId == null
        ? this.birthdayRewardId
        : birthdayRewardId(),
    referralPointsReferrer:
        referralPointsReferrer ?? this.referralPointsReferrer,
    referralPointsReferee: referralPointsReferee ?? this.referralPointsReferee,
    referralMinOrderCents: referralMinOrderCents ?? this.referralMinOrderCents,
    maxRewardsPerOrder: maxRewardsPerOrder ?? this.maxRewardsPerOrder,
    stackWithPromos: stackWithPromos ?? this.stackWithPromos,
    pointValueMillicents: pointValueMillicents ?? this.pointValueMillicents,
    earnCapPerDay: earnCapPerDay ?? this.earnCapPerDay,
    firstOrderBonus: firstOrderBonus ?? this.firstOrderBonus,
  );

  /// Friendly validation message, or null.
  String? get problem {
    if (name.trim().isEmpty) return 'Give your program a name.';
    if (pointsPerDollar <= 0 || pointsPerDollar > 100) {
      return r'Points per $1 should be between 1 and 100.';
    }
    if (expiryMonths < 1 || expiryMonths > 60) {
      return 'Points should last between 1 and 60 months.';
    }
    if (maxRewardsPerOrder < 1) return 'Allow at least one reward per order.';
    if (referralPointsReferrer < 0 || referralPointsReferee < 0) {
      return "Referral points can't be negative.";
    }
    if (earnCapPerDay != 0 && earnCapPerDay < 100) {
      return 'A daily cap under 100 points would block normal orders.';
    }
    return null;
  }

  Map<String, Object?> toRow(String restaurantId) => {
    'id': ?id,
    'restaurant_id': restaurantId,
    'name': name.trim(),
    'active': active,
    'points_per_dollar': pointsPerDollar,
    'min_order_to_earn_cents': minOrderToEarnCents,
    'expiry_policy': expiryPolicy,
    'expiry_months': expiryMonths,
    'birthday_reward_id': birthdayRewardId,
    'referral_points_referrer': referralPointsReferrer,
    'referral_points_referee': referralPointsReferee,
    'referral_min_order_cents': referralMinOrderCents,
    'max_rewards_per_order': maxRewardsPerOrder,
    'stack_with_promos': stackWithPromos,
    'point_value_millicents': pointValueMillicents,
    'earn_cap_per_day': earnCapPerDay,
    'first_order_bonus': firstOrderBonus,
  };

  /// Points for an order (mirrors the server's base rule, for the preview).
  int earnFor(int subtotalCents, {double multiplier = 1}) {
    if (subtotalCents < minOrderToEarnCents || subtotalCents <= 0) return 0;
    final ppd = (pointsPerDollar * 100).round();
    final mult = (multiplier * 100).round();
    return subtotalCents * ppd * mult ~/ (100 * 100 * 100);
  }

  /// Plain English for the preview (DESIGN.md §9.4).
  String summary(List<RewardDraft> rewards) {
    final ppd = pointsPerDollar == pointsPerDollar.roundToDouble()
        ? pointsPerDollar.toStringAsFixed(0)
        : pointsPerDollar.toString();
    final parts = <String>['Customers earn $ppd points per \$1.'];
    final active = rewards.where((r) => r.active).toList()
      ..sort((a, b) => a.pointsCost.compareTo(b.pointsCost));
    if (active.isNotEmpty) {
      final r = active.first;
      parts.add('${groupDigits(r.pointsCost)} points = ${r.name}.');
    }
    parts.add(
      expiryPolicy == 'inactivity'
          ? 'Points expire after $expiryMonths months without an order.'
          : 'Points expire $expiryMonths months after they are earned.',
    );
    if (referralPointsReferrer > 0) {
      parts.add(
        'Referrals earn ${groupDigits(referralPointsReferrer)} points.',
      );
    }
    return parts.join(' ');
  }
}

class TierDraft {
  const new({
    this.id,
    this.name = '',
    this.thresholdPoints = 0,
    this.multiplier = 1,
    this.benefits = const [],
    this.position = 0,
  });

  factory fromRow(Map<String, dynamic> r) => TierDraft(
    id: r['id'] as String?,
    name: r['name'] as String? ?? '',
    thresholdPoints: _int(r['threshold_points']),
    multiplier: (r['multiplier'] as num? ?? 1).toDouble(),
    benefits: [for (final b in r['benefits'] as List? ?? const []) '$b'],
    position: _int(r['position']),
  );

  final String? id;
  final String name;
  final int thresholdPoints;
  final double multiplier;
  final List<String> benefits;
  final int position;

  String? get problem {
    if (name.trim().isEmpty) return 'Name the tier.';
    if (thresholdPoints < 0) return "Points to reach it can't be negative.";
    if (multiplier < 1 || multiplier > 5) {
      return 'The earn multiplier should be between 1× and 5×.';
    }
    return null;
  }

  Map<String, Object?> toRow(String programId) => {
    'id': ?id,
    'program_id': programId,
    'name': name.trim(),
    'threshold_points': thresholdPoints,
    'multiplier': multiplier,
    'benefits': benefits,
    'position': position,
  };
}

/// reward_type values with labels.
const rewardTypes = <(String, String)>[
  ('amount_off', r'$ off'),
  ('percent_off', '% off'),
  ('free_delivery', 'Free delivery'),
  ('free_item', 'Free item'),
];

class RewardDraft {
  const new({
    this.id,
    this.name = '',
    this.description,
    this.pointsCost = 500,
    this.type = 'amount_off',
    this.value = 500,
    this.itemId,
    this.minSubtotalCents = 0,
    this.tierId,
    this.active = true,
  });

  factory fromRow(Map<String, dynamic> r) => RewardDraft(
    id: r['id'] as String?,
    name: r['name'] as String? ?? '',
    description: r['description'] as String?,
    pointsCost: _int(r['points_cost']),
    type: r['type'] as String? ?? 'amount_off',
    value: _int(r['value']),
    itemId: r['item_id'] as String?,
    minSubtotalCents: _int(r['min_subtotal_cents']),
    tierId: r['tier_id'] as String?,
    active: r['active'] as bool? ?? true,
  );

  final String? id;
  final String name;
  final String? description;
  final int pointsCost;
  final String type;

  /// Cents for amount_off, whole percent for percent_off.
  final int value;
  final String? itemId;
  final int minSubtotalCents;
  final String? tierId;
  final bool active;

  RewardDraft copyWith({
    String? name,
    String? Function()? description,
    int? pointsCost,
    String? type,
    int? value,
    String? Function()? itemId,
    int? minSubtotalCents,
    String? Function()? tierId,
    bool? active,
  }) => RewardDraft(
    id: id,
    name: name ?? this.name,
    description: description == null ? this.description : description(),
    pointsCost: pointsCost ?? this.pointsCost,
    type: type ?? this.type,
    value: value ?? this.value,
    itemId: itemId == null ? this.itemId : itemId(),
    minSubtotalCents: minSubtotalCents ?? this.minSubtotalCents,
    tierId: tierId == null ? this.tierId : tierId(),
    active: active ?? this.active,
  );

  String? get problem {
    if (name.trim().isEmpty) return 'Name the reward.';
    if (pointsCost < 1) return 'A reward needs a points cost.';
    return switch (type) {
      'amount_off' when value < 1 => 'Enter how many dollars off.',
      'percent_off' when value < 1 || value > 100 =>
        'Percent off should be between 1 and 100.',
      'free_item' when itemId == null => 'Pick the free item.',
      _ => null,
    };
  }

  String get detail => switch (type) {
    'amount_off' => '${Money(value).format()} off',
    'percent_off' => '$value% off',
    'free_delivery' => 'Free delivery',
    _ => 'Free item',
  };

  Map<String, Object?> toRow(String programId) => {
    'id': ?id,
    'program_id': programId,
    'name': name.trim(),
    'description': description?.trim().isEmpty ?? true
        ? null
        : description!.trim(),
    'points_cost': pointsCost,
    'type': type,
    'value': type == 'amount_off' || type == 'percent_off' ? value : 0,
    'item_id': type == 'free_item' ? itemId : null,
    'min_subtotal_cents': minSubtotalCents,
    'tier_id': tierId,
    'active': active,
  };
}

class BonusEventDraft {
  const new({
    required this.startsAt,
    required this.endsAt,
    this.id,
    this.name = '',
    this.kind = 'multiplier',
    this.multiplier = 2,
    this.itemId,
    this.points = 0,
    this.active = true,
  });

  factory fromRow(Map<String, dynamic> r) => BonusEventDraft(
    id: r['id'] as String?,
    name: r['name'] as String? ?? '',
    kind: r['kind'] as String? ?? 'multiplier',
    multiplier: (r['multiplier'] as num? ?? 2).toDouble(),
    itemId: r['item_id'] as String?,
    points: _int(r['points']),
    startsAt: DateTime.parse(r['starts_at'] as String).toLocal(),
    endsAt: DateTime.parse(r['ends_at'] as String).toLocal(),
    active: r['active'] as bool? ?? true,
  );

  final String? id;
  final String name;

  /// multiplier (double points days) | item (bonus on an item).
  final String kind;
  final double multiplier;
  final String? itemId;
  final int points;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool active;

  BonusEventDraft copyWith({
    String? name,
    String? kind,
    double? multiplier,
    String? Function()? itemId,
    int? points,
    DateTime? startsAt,
    DateTime? endsAt,
    bool? active,
  }) => BonusEventDraft(
    id: id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    multiplier: multiplier ?? this.multiplier,
    itemId: itemId == null ? this.itemId : itemId(),
    points: points ?? this.points,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
    active: active ?? this.active,
  );

  String? get problem {
    if (name.trim().isEmpty) return 'Name the event.';
    if (!endsAt.isAfter(startsAt)) return 'The event must end after it starts.';
    if (kind == 'multiplier' && (multiplier <= 1 || multiplier > 10)) {
      return 'Use a multiplier between 1.1× and 10×.';
    }
    if (kind == 'item' && (itemId == null || points < 1)) {
      return 'Pick the item and how many bonus points it earns.';
    }
    return null;
  }

  Map<String, Object?> toRow(String programId) => {
    'id': ?id,
    'program_id': programId,
    'name': name.trim(),
    'kind': kind,
    'multiplier': kind == 'multiplier' ? multiplier : 1,
    'item_id': kind == 'item' ? itemId : null,
    'points': kind == 'item' ? points : 0,
    'starts_at': startsAt.toUtc().toIso8601String(),
    'ends_at': endsAt.toUtc().toIso8601String(),
    'active': active,
  };
}

/// Templates offered on first setup (apply_loyalty_template()).
const loyaltyTemplates = <(String, String, String)>[
  (
    'classic',
    'Classic',
    r'10 pts per $1 · Member, Silver, Gold · $5 off at 500 pts',
  ),
  (
    'generous',
    'Generous',
    r'15 pts per $1 · bigger tier boosts · $5 off at 400 pts',
  ),
  ('simple', 'Simple', r'10 pts per $1 · one tier · $5 off at 750 pts'),
];
