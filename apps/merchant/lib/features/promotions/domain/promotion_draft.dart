import 'package:prime29_core/prime29_core.dart';

/// Promotion types (PRD §5.6), as stored.
enum PromoType {
  percentOff('percent_off', '% off'),
  amountOff('amount_off', r'$ off'),
  freeItem('free_item', 'Free item'),
  bogo('bogo', 'Buy one, get one'),
  freeDelivery('free_delivery', 'Free delivery');

  new(this.wire, this.label);

  final String wire;
  final String label;

  static PromoType parse(String s) =>
      values.firstWhere((t) => t.wire == s, orElse: () => percentOff);
}

/// A happy-hour window: weekday 0 = Sunday, "HH:mm" local store time.
typedef PromoWindow = ({int weekday, String starts, String ends});

/// The promotion form's state. [value] is basis points for % off and cents
/// for $ off (unused for the other types).
class PromotionDraft {
  const new({
    this.id,
    this.name = '',
    this.code,
    this.type = PromoType.percentOff,
    this.value = 1000,
    this.minSubtotalCents = 0,
    this.itemIds = const [],
    this.categoryIds = const [],
    this.modes = const {'delivery', 'pickup', 'curbside'},
    this.startsAt,
    this.endsAt,
    this.schedule = const [],
    this.usageLimit,
    this.perCustomerLimit,
    this.firstOrderOnly = false,
    this.membersOnly = false,
    this.autoApply = false,
    this.active = true,
  });

  factory fromRow(Map<String, dynamic> r) => PromotionDraft(
    id: r['id'] as String?,
    name: r['name'] as String? ?? '',
    code: r['code'] as String?,
    type: PromoType.parse(r['type'] as String? ?? 'percent_off'),
    value: (r['value'] as num?)?.toInt() ?? 0,
    minSubtotalCents: (r['min_subtotal_cents'] as num?)?.toInt() ?? 0,
    itemIds: [...?(r['item_ids'] as List?)?.cast<String>()],
    categoryIds: [...?(r['category_ids'] as List?)?.cast<String>()],
    modes: {...?(r['modes'] as List?)?.cast<String>()},
    startsAt: r['starts_at'] == null
        ? null
        : DateTime.parse(r['starts_at'] as String),
    endsAt: r['ends_at'] == null
        ? null
        : DateTime.parse(r['ends_at'] as String),
    schedule: [
      for (final w in (r['schedule'] as List?) ?? const [])
        (
          weekday: ((w as Map)['weekday'] as num).toInt(),
          starts: (w['starts'] as String).substring(0, 5),
          ends: (w['ends'] as String).substring(0, 5),
        ),
    ],
    usageLimit: (r['usage_limit'] as num?)?.toInt(),
    perCustomerLimit: (r['per_customer_limit'] as num?)?.toInt(),
    firstOrderOnly: r['first_order_only'] as bool? ?? false,
    membersOnly: r['members_only'] as bool? ?? false,
    autoApply: r['auto_apply'] as bool? ?? false,
    active: r['active'] as bool? ?? true,
  );

  final String? id;
  final String name;

  /// Null = automatic (no code to type).
  final String? code;
  final PromoType type;
  final int value;
  final int minSubtotalCents;
  final List<String> itemIds;
  final List<String> categoryIds;
  final Set<String> modes;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final List<PromoWindow> schedule;
  final int? usageLimit;
  final int? perCustomerLimit;
  final bool firstOrderOnly;
  final bool membersOnly;
  final bool autoApply;
  final bool active;

  PromotionDraft copyWith({
    String? name,
    String? Function()? code,
    PromoType? type,
    int? value,
    int? minSubtotalCents,
    List<String>? itemIds,
    List<String>? categoryIds,
    Set<String>? modes,
    DateTime? Function()? startsAt,
    DateTime? Function()? endsAt,
    List<PromoWindow>? schedule,
    int? Function()? usageLimit,
    int? Function()? perCustomerLimit,
    bool? firstOrderOnly,
    bool? membersOnly,
    bool? autoApply,
    bool? active,
  }) => PromotionDraft(
    id: id,
    name: name ?? this.name,
    code: code == null ? this.code : code(),
    type: type ?? this.type,
    value: value ?? this.value,
    minSubtotalCents: minSubtotalCents ?? this.minSubtotalCents,
    itemIds: itemIds ?? this.itemIds,
    categoryIds: categoryIds ?? this.categoryIds,
    modes: modes ?? this.modes,
    startsAt: startsAt == null ? this.startsAt : startsAt(),
    endsAt: endsAt == null ? this.endsAt : endsAt(),
    schedule: schedule ?? this.schedule,
    usageLimit: usageLimit == null ? this.usageLimit : usageLimit(),
    perCustomerLimit: perCustomerLimit == null
        ? this.perCustomerLimit
        : perCustomerLimit(),
    firstOrderOnly: firstOrderOnly ?? this.firstOrderOnly,
    membersOnly: membersOnly ?? this.membersOnly,
    autoApply: autoApply ?? this.autoApply,
    active: active ?? this.active,
  );

  bool get needsItems => type == PromoType.freeItem || type == PromoType.bogo;

  /// "10% off", "$5 off orders over $25", "Free delivery".
  String get summary {
    final what = switch (type) {
      PromoType.percentOff => '${_pct(value)}% off',
      PromoType.amountOff => '${Money(value).formatCompact()} off',
      PromoType.freeItem => 'Free item',
      PromoType.bogo => 'Buy one, get one free',
      PromoType.freeDelivery => 'Free delivery',
    };
    return minSubtotalCents > 0
        ? '$what orders over ${Money(minSubtotalCents).formatCompact()}'
        : what;
  }

  static String _pct(int bps) =>
      bps % 100 == 0 ? '${bps ~/ 100}' : (bps / 100).toStringAsFixed(2);

  /// First problem that blocks saving, or null.
  String? get problem {
    if (name.trim().isEmpty) return 'Give the offer a name guests will see.';
    final c = code;
    if (!autoApply && (c == null || c.trim().isEmpty)) {
      return 'Add a code, or make the offer automatic.';
    }
    if (c != null &&
        c.isNotEmpty &&
        !RegExp(r'^[A-Za-z0-9_-]{3,20}$').hasMatch(c)) {
      return 'Codes are 3–20 letters or numbers, no spaces.';
    }
    if (type == PromoType.percentOff && (value < 100 || value > 10000)) {
      return 'Percent off must be between 1% and 100%.';
    }
    if (type == PromoType.amountOff && value <= 0) {
      return 'Enter how much to take off.';
    }
    if (needsItems && itemIds.isEmpty && categoryIds.isEmpty) {
      return 'Pick the items this offer applies to.';
    }
    if (modes.isEmpty) return 'Pick at least one way to order.';
    if (type == PromoType.freeDelivery && !modes.contains('delivery')) {
      return 'Free delivery needs delivery orders turned on.';
    }
    final s = startsAt;
    final e = endsAt;
    if (s != null && e != null && !e.isAfter(s)) {
      return 'The end date must be after the start.';
    }
    for (final w in schedule) {
      if (w.ends.compareTo(w.starts) <= 0) {
        return 'Each time window must end after it starts.';
      }
    }
    if (usageLimit case final u? when u <= 0) {
      return 'Usage limits must be at least 1.';
    }
    if (perCustomerLimit case final u? when u <= 0) {
      return 'Usage limits must be at least 1.';
    }
    return null;
  }

  Map<String, Object?> toRow(String restaurantId) => {
    'id': ?id,
    'restaurant_id': restaurantId,
    'name': name.trim(),
    'code': autoApply && (code?.trim().isEmpty ?? true)
        ? null
        : code?.trim().toUpperCase(),
    'type': type.wire,
    'value': switch (type) {
      PromoType.percentOff || PromoType.amountOff => value,
      _ => 0,
    },
    'min_subtotal_cents': minSubtotalCents,
    'item_ids': itemIds,
    'category_ids': categoryIds,
    'modes': modes.toList()..sort(),
    'starts_at': startsAt?.toUtc().toIso8601String(),
    'ends_at': endsAt?.toUtc().toIso8601String(),
    'schedule': schedule.isEmpty
        ? null
        : [
            for (final w in schedule)
              {'weekday': w.weekday, 'starts': w.starts, 'ends': w.ends},
          ],
    'usage_limit': usageLimit,
    'per_customer_limit': perCustomerLimit,
    'first_order_only': firstOrderOnly,
    'members_only': membersOnly,
    'auto_apply': autoApply,
    'active': active,
  };
}

/// Where a promotion stands right now (for the list).
enum PromoState { live, scheduled, ended, paused }

PromoState promoState(PromotionDraft p, DateTime now) {
  if (!p.active) return PromoState.paused;
  if (p.endsAt case final e? when !e.isAfter(now)) return PromoState.ended;
  if (p.startsAt case final s? when s.isAfter(now)) return PromoState.scheduled;
  return PromoState.live;
}
