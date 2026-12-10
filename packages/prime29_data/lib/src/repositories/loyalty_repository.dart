import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

DateTime? _date(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;
int _int(Object? v) => (v as num? ?? 0).toInt();

/// A tier of a loyalty program.
class LoyaltyTier {
  const new({
    required this.id,
    required this.name,
    required this.thresholdPoints,
    this.multiplier = 1,
    this.benefits = const [],
    this.position = 0,
  });

  factory fromRow(Map<String, dynamic> r) => LoyaltyTier(
    id: r['id'] as String,
    name: r['name'] as String,
    thresholdPoints: _int(r['threshold_points']),
    multiplier: (r['multiplier'] as num? ?? 1).toDouble(),
    benefits: [for (final b in r['benefits'] as List? ?? const []) '$b'],
    position: _int(r['position']),
  );

  final String id;
  final String name;
  final int thresholdPoints;
  final double multiplier;
  final List<String> benefits;
  final int position;
}

/// A catalog reward.
class LoyaltyReward {
  const new({
    required this.id,
    required this.name,
    required this.pointsCost,
    required this.type,
    this.description,
    this.value = 0,
    this.itemId,
    this.minSubtotalCents = 0,
    this.tierId,
    this.active = true,
  });

  factory fromRow(Map<String, dynamic> r) => LoyaltyReward(
    id: r['id'] as String,
    name: r['name'] as String,
    description: r['description'] as String?,
    pointsCost: _int(r['points_cost']),
    type: r['type'] as String,
    value: _int(r['value']),
    itemId: r['item_id'] as String?,
    minSubtotalCents: _int(r['min_subtotal_cents']),
    tierId: r['tier_id'] as String?,
    active: r['active'] as bool? ?? true,
  );

  final String id;
  final String name;
  final String? description;
  final int pointsCost;

  /// free_item, amount_off, percent_off, free_delivery.
  final String type;

  /// Cents for amount_off, percent for percent_off.
  final int value;
  final String? itemId;
  final int minSubtotalCents;
  final String? tierId;
  final bool active;
}

/// One visible line of a member's activity.
class LedgerEntry {
  const new({
    required this.id,
    required this.type,
    required this.points,
    required this.status,
    required this.createdAt,
    this.reason,
    this.orderId,
    this.expiresAt,
  });

  factory fromRow(Map<String, dynamic> r) => LedgerEntry(
    id: r['id'] as String,
    type: r['type'] as String,
    points: _int(r['points']),
    status: r['status'] as String,
    reason: r['reason'] as String?,
    orderId: r['order_id'] as String?,
    createdAt: _date(r['created_at']) ?? DateTime(2000),
    expiresAt: _date(r['expires_at']),
  );

  final String id;
  final String type;
  final int points;
  final String status;
  final String? reason;
  final String? orderId;
  final DateTime createdAt;
  final DateTime? expiresAt;

  /// The ledger keeps paired bookkeeping rows (pending ↔ available,
  /// reserved ↔ available). Customers see what changed their points:
  /// available movements, plus pending earns.
  bool get visible =>
      status == 'available' || (type == 'earn_pending' && status == 'pending');

  bool get isPending => status == 'pending';
}

/// The signed-in customer's membership in one restaurant's program.
class LoyaltyMembership {
  const new({
    required this.accountId,
    required this.programId,
    required this.restaurantId,
    required this.restaurantName,
    required this.programName,
    required this.pointsPerDollar,
    required this.referralCode,
    required this.available,
    required this.pending,
    required this.reserved,
    required this.earned12m,
    this.restaurantSlug,
    this.logoUrl,
    this.brandColor,
    this.tierId,
    this.tierGraceUntil,
    this.referredBy,
    this.flagged = false,
    this.referralPointsReferrer = 0,
    this.referralPointsReferee = 0,
    this.referralMinOrderCents = 0,
    this.tiers = const [],
    this.rewards = const [],
  });

  final String accountId;
  final String programId;
  final String restaurantId;
  final String restaurantName;
  final String? restaurantSlug;
  final String? logoUrl;
  final String? brandColor;
  final String programName;
  final double pointsPerDollar;
  final String referralCode;
  final String? referredBy;
  final String? tierId;
  final DateTime? tierGraceUntil;
  final bool flagged;
  final int referralPointsReferrer;
  final int referralPointsReferee;
  final int referralMinOrderCents;

  /// Sorted by threshold.
  final List<LoyaltyTier> tiers;

  /// Active rewards, cheapest first.
  final List<LoyaltyReward> rewards;
  final int available;
  final int pending;
  final int reserved;

  /// Points earned over the last 12 months (tier qualification).
  final int earned12m;

  /// Points that can be spent now.
  int get spendable => available - reserved;

  LoyaltyTier? get tier => tiers.where((t) => t.id == tierId).firstOrNull;

  LoyaltyTier? get nextTier {
    final current = tier?.thresholdPoints ?? -1;
    return tiers.where((t) => t.thresholdPoints > current).firstOrNull;
  }

  /// 0–1 toward [nextTier] (1 at the top tier).
  double get tierProgress {
    final next = nextTier;
    if (next == null || next.thresholdPoints == 0) return 1;
    return (earned12m / next.thresholdPoints).clamp(0, 1).toDouble();
  }

  bool unlocked(LoyaltyReward r) {
    if (r.tierId == null) return true;
    final needed = tiers.where((t) => t.id == r.tierId).firstOrNull;
    return needed == null ||
        (tier?.thresholdPoints ?? -1) >= needed.thresholdPoints;
  }

  bool canRedeem(LoyaltyReward r) =>
      !flagged && unlocked(r) && spendable >= r.pointsCost;

  /// The cheapest reward still out of reach (for the progress ring).
  LoyaltyReward? get nextReward =>
      rewards.where((r) => r.pointsCost > spendable).firstOrNull;

  double get rewardProgress {
    final next = nextReward;
    if (next == null) return 1;
    return (spendable / next.pointsCost).clamp(0, 1).toDouble();
  }
}

/// A member row for the merchant (loyalty_members()).
class LoyaltyMember {
  const new({
    required this.accountId,
    required this.available,
    required this.pending,
    this.name,
    this.email,
    this.phone,
    this.tier,
    this.lastActivityAt,
    this.flaggedAt,
    this.flagReason,
  });

  factory fromRow(Map<String, dynamic> r) => LoyaltyMember(
    accountId: r['account_id'] as String,
    name: r['name'] as String?,
    email: r['email'] as String?,
    phone: r['phone'] as String?,
    tier: r['tier'] as String?,
    available: _int(r['available']),
    pending: _int(r['pending']),
    lastActivityAt: _date(r['last_activity_at']),
    flaggedAt: _date(r['flagged_at']),
    flagReason: r['flag_reason'] as String?,
  );

  final String accountId;
  final String? name;
  final String? email;
  final String? phone;
  final String? tier;
  final int available;
  final int pending;
  final DateTime? lastActivityAt;
  final DateTime? flaggedAt;
  final String? flagReason;

  String get label => name ?? email ?? phone ?? 'Guest';
}

/// Outstanding points and what they're worth (loyalty_liability()).
class LoyaltyLiability {
  const new({
    required this.members,
    required this.available,
    required this.pending,
    required this.valueCents,
    required this.earned30d,
    required this.redeemed30d,
    required this.flagged,
    this.expiring30d,
    this.tiers = const [],
  });

  factory fromJson(Map<String, dynamic> j) => LoyaltyLiability(
    members: _int(j['members']),
    available: _int(j['available']),
    pending: _int(j['pending']),
    valueCents: _int(j['value_cents']),
    earned30d: _int(j['earned_30d']),
    redeemed30d: _int(j['redeemed_30d']),
    flagged: _int(j['flagged']),
    expiring30d: j['expiring_30d'] == null ? null : _int(j['expiring_30d']),
    tiers: [
      for (final t
          in (j['tiers'] as List? ?? const []).cast<Map<String, dynamic>>())
        (name: t['name'] as String, members: _int(t['members'])),
    ],
  );

  final int members;
  final int available;
  final int pending;
  final int valueCents;
  final int earned30d;
  final int redeemed30d;
  final int flagged;
  final int? expiring30d;
  final List<({String name, int members})> tiers;
}

class LoyaltyRepository {
  new(this._db);

  final SupabaseClient _db;

  /// The signed-in customer's programs with balances, tiers and rewards.
  Future<Result<List<LoyaltyMembership>>> myMemberships() => guard(() async {
    final user = _db.auth.currentUser;
    if (user == null) return const <LoyaltyMembership>[];
    final rows = await _db
        .from('loyalty_accounts')
        .select(
          '*, loyalty_programs!inner(*, '
          'restaurants(name, slug, logo_url, brand_color), '
          'loyalty_tiers(*), rewards(*))',
        )
        .eq('user_id', user.id)
        .order('last_activity_at', ascending: false);
    if (rows.isEmpty) return const <LoyaltyMembership>[];
    final balances = await _db.from('loyalty_balances').select().inFilter(
      'account_id',
      [for (final r in rows) r['id']],
    );
    final byId = {for (final b in balances) b['account_id'] as String: b};
    return [
      for (final r in rows)
        if ((r['loyalty_programs'] as Map)['active'] == true)
          _membership(r, byId[r['id']]),
    ];
  });

  LoyaltyMembership _membership(
    Map<String, dynamic> r,
    Map<String, dynamic>? b,
  ) {
    final p = (r['loyalty_programs'] as Map).cast<String, dynamic>();
    final rest = (p['restaurants'] as Map? ?? const {}).cast<String, dynamic>();
    final tiers = [
      for (final t
          in (p['loyalty_tiers'] as List? ?? const [])
              .cast<Map<String, dynamic>>())
        LoyaltyTier.fromRow(t),
    ]..sort((a, b) => a.thresholdPoints.compareTo(b.thresholdPoints));
    final rewards = [
      for (final w
          in (p['rewards'] as List? ?? const []).cast<Map<String, dynamic>>())
        if (w['active'] == true) LoyaltyReward.fromRow(w),
    ]..sort((a, b) => a.pointsCost.compareTo(b.pointsCost));
    return LoyaltyMembership(
      accountId: r['id'] as String,
      programId: p['id'] as String,
      restaurantId: p['restaurant_id'] as String,
      restaurantName: rest['name'] as String? ?? 'Restaurant',
      restaurantSlug: rest['slug'] as String?,
      logoUrl: rest['logo_url'] as String?,
      brandColor: rest['brand_color'] as String?,
      programName: p['name'] as String? ?? 'Rewards',
      pointsPerDollar: (p['points_per_dollar'] as num? ?? 0).toDouble(),
      referralCode: r['referral_code'] as String,
      referredBy: r['referred_by'] as String?,
      tierId: r['tier_id'] as String?,
      tierGraceUntil: _date(r['tier_grace_until']),
      flagged: r['flagged_at'] != null,
      referralPointsReferrer: _int(p['referral_points_referrer']),
      referralPointsReferee: _int(p['referral_points_referee']),
      referralMinOrderCents: _int(p['referral_min_order_cents']),
      tiers: tiers,
      rewards: rewards,
      available: _int(b?['available']),
      pending: _int(b?['pending']),
      reserved: _int(b?['reserved']),
      earned12m: _int(b?['earned_12m']),
    );
  }

  /// Activity for one account, newest first (customer-visible lines only).
  Future<Result<List<LedgerEntry>>> activity(String accountId) =>
      guard(() async {
        final rows = await _db
            .from('loyalty_ledger')
            .select()
            .eq('account_id', accountId)
            .order('created_at', ascending: false)
            .limit(100);
        return [
          for (final r in rows)
            if (LedgerEntry.fromRow(r) case final e when e.visible) e,
        ];
      });

  Future<Result<void>> applyReferralCode(String programId, String code) =>
      guard(
        () => _db.rpc<void>(
          'apply_referral_code',
          params: {'p_program': programId, 'p_code': code},
        ),
      );

  // ------------------------------------------------------------ merchant

  Future<Result<String>> applyTemplate(String restaurantId, String template) =>
      guard(
        () async => await _db.rpc<dynamic>(
          'apply_loyalty_template',
          params: {'p_restaurant': restaurantId, 'p_template': template},
        ) as String,
      );

  Future<Result<LoyaltyLiability?>> liability(String restaurantId) =>
      guard(() async {
        final res = await _db.rpc<dynamic>(
          'loyalty_liability',
          params: {'p_restaurant': restaurantId},
        );
        return res == null
            ? null
            : LoyaltyLiability.fromJson((res as Map).cast<String, dynamic>());
      });

  Future<Result<List<LoyaltyMember>>> members(
    String restaurantId, {
    String? search,
  }) => guard(() async {
    final rows = await _db.rpc<List<dynamic>>(
      'loyalty_members',
      params: {'p_restaurant': restaurantId, 'p_search': search},
    );
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        LoyaltyMember.fromRow(r),
    ];
  });

  /// Adds or removes points; returns the new balance.
  Future<Result<int>> adjust(String accountId, int points, String reason) =>
      guard(() async {
        final res = await _db.rpc<dynamic>(
          'loyalty_adjust',
          params: {
            'p_account': accountId,
            'p_points': points,
            'p_reason': reason,
          },
        );
        return (res as num).toInt();
      });

  Future<Result<void>> clearFlag(String accountId) => guard(
    () => _db.rpc<void>('loyalty_clear_flag', params: {'p_account': accountId}),
  );
}
