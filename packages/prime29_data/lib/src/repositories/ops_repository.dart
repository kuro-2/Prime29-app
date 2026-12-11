import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/repositories/loyalty_repository.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

DateTime? _date(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;
int _int(Object? v) => (v as num? ?? 0).toInt();
List<Map<String, dynamic>> _list(Object? v) => [
  for (final e in v as List? ?? const []) (e as Map).cast<String, dynamic>(),
];
MemberRole _role(Object? v) => MemberRole.values.firstWhere(
  (r) => r.name == v,
  orElse: () => MemberRole.staff,
);
String _date10(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

// ================================================================ CRM

class CustomerSummary {
  const new({
    required this.userId,
    required this.ordersCount,
    required this.lifetimeCents,
    this.name,
    this.email,
    this.phone,
    this.lastOrderAt,
    this.tier,
    this.points = 0,
    this.member = false,
    this.marketingEmail = false,
    this.marketingSms = false,
  });

  factory fromRow(Map<String, dynamic> r) => CustomerSummary(
    userId: r['user_id'] as String,
    name: r['name'] as String?,
    email: r['email'] as String?,
    phone: r['phone'] as String?,
    ordersCount: _int(r['orders_count']),
    lifetimeCents: _int(r['lifetime_cents']),
    lastOrderAt: _date(r['last_order_at']),
    tier: r['tier'] as String?,
    points: _int(r['points']),
    member: r['member'] as bool? ?? false,
    marketingEmail: r['marketing_email'] as bool? ?? false,
    marketingSms: r['marketing_sms'] as bool? ?? false,
  );

  final String userId;
  final String? name;
  final String? email;
  final String? phone;
  final int ordersCount;
  final int lifetimeCents;
  final DateTime? lastOrderAt;
  final String? tier;
  final int points;
  final bool member;
  final bool marketingEmail;
  final bool marketingSms;

  String get label => name?.trim().isNotEmpty ?? false
      ? name!.trim()
      : email ?? phone ?? 'Guest';
}

class CustomerOrder {
  const new({
    required this.id,
    required this.shortCode,
    required this.createdAt,
    required this.status,
    required this.mode,
    required this.totalCents,
    this.refundedCents = 0,
    this.pointsEarned = 0,
  });

  factory fromRow(Map<String, dynamic> r) => CustomerOrder(
    id: r['id'] as String,
    shortCode: r['short_code'] as String,
    createdAt: _date(r['created_at']) ?? DateTime(2000),
    status: r['status'] as String,
    mode: r['mode'] as String,
    totalCents: _int(r['total_cents']),
    refundedCents: _int(r['refunded_cents']),
    pointsEarned: _int(r['points_earned']),
  );

  final String id;
  final String shortCode;
  final DateTime createdAt;
  final String status;
  final String mode;
  final int totalCents;
  final int refundedCents;
  final int pointsEarned;
}

class CustomerNote {
  const new({
    required this.id,
    required this.note,
    required this.createdAt,
    this.author,
  });

  factory fromRow(Map<String, dynamic> r) => CustomerNote(
    id: r['id'] as String,
    note: r['note'] as String,
    createdAt: _date(r['created_at']) ?? DateTime(2000),
    author: r['author'] as String?,
  );

  final String id;
  final String note;
  final DateTime createdAt;
  final String? author;
}

class CustomerDetail {
  const new({
    required this.userId,
    this.name,
    this.email,
    this.phone,
    this.marketingEmail = false,
    this.marketingSms = false,
    this.customerSince,
    this.accountId,
    this.points = 0,
    this.tier,
    this.flaggedAt,
    this.orders = const [],
    this.ledger = const [],
    this.notes = const [],
    this.tickets = const [],
  });

  factory fromJson(Map<String, dynamic> j) {
    final account = (j['account'] as Map?)?.cast<String, dynamic>();
    return CustomerDetail(
      userId: j['user_id'] as String,
      name: j['name'] as String?,
      email: j['email'] as String?,
      phone: j['phone'] as String?,
      marketingEmail: j['marketing_email'] as bool? ?? false,
      marketingSms: j['marketing_sms'] as bool? ?? false,
      customerSince: _date(j['customer_since']),
      accountId: account?['id'] as String?,
      points: _int(account?['available']),
      tier: account?['tier'] as String?,
      flaggedAt: _date(account?['flagged_at']),
      orders: [for (final o in _list(j['orders'])) CustomerOrder.fromRow(o)],
      ledger: [for (final l in _list(j['ledger'])) LedgerEntry.fromRow(l)],
      notes: [for (final n in _list(j['notes'])) CustomerNote.fromRow(n)],
      tickets: [
        for (final t in _list(j['tickets']))
          SupportTicket.fromRow({...t, 'user_id': j['user_id']}),
      ],
    );
  }

  final String userId;
  final String? name;
  final String? email;
  final String? phone;
  final bool marketingEmail;
  final bool marketingSms;
  final DateTime? customerSince;
  final String? accountId;
  final int points;
  final String? tier;
  final DateTime? flaggedAt;
  final List<CustomerOrder> orders;
  final List<LedgerEntry> ledger;
  final List<CustomerNote> notes;
  final List<SupportTicket> tickets;

  String get label => name?.trim().isNotEmpty ?? false
      ? name!.trim()
      : email ?? phone ?? 'Guest';
}

// ================================================================ reviews

class Review {
  const new({
    required this.id,
    required this.orderId,
    required this.stars,
    required this.createdAt,
    this.shortCode,
    this.firstName,
    this.locationName,
    this.mode,
    this.thumbUp,
    this.comment,
    this.photoPath,
  });

  factory fromRow(Map<String, dynamic> r) => Review(
    id: r['id'] as String,
    orderId: r['order_id'] as String,
    shortCode: r['short_code'] as String?,
    firstName: r['first_name'] as String?,
    locationName: r['location_name'] as String?,
    mode: r['mode'] as String?,
    stars: _int(r['food_stars']),
    thumbUp: r['delivery_thumb'] as bool?,
    comment: r['comment'] as String?,
    photoPath: r['photo_path'] as String?,
    createdAt: _date(r['created_at']) ?? DateTime(2000),
  );

  final String id;
  final String orderId;
  final String? shortCode;
  final String? firstName;
  final String? locationName;
  final String? mode;
  final int stars;
  final bool? thumbUp;
  final String? comment;
  final String? photoPath;
  final DateTime createdAt;
}

class ReviewSummary {
  const new({
    required this.count,
    this.average,
    this.byStar = const {},
    this.thumbsUp = 0,
    this.thumbsTotal = 0,
    this.withComment = 0,
  });

  factory fromJson(Map<String, dynamic> j) => ReviewSummary(
    count: _int(j['count']),
    average: (j['average'] as num?)?.toDouble(),
    byStar: {
      for (final e in (j['by_star'] as Map? ?? const {}).entries)
        int.parse('${e.key}'): _int(e.value),
    },
    thumbsUp: _int(j['thumbs_up']),
    thumbsTotal: _int(j['thumbs_total']),
    withComment: _int(j['with_comment']),
  );

  final int count;
  final double? average;
  final Map<int, int> byStar;
  final int thumbsUp;
  final int thumbsTotal;
  final int withComment;

  /// 0–1, or null without delivery ratings.
  double? get thumbsShare => thumbsTotal == 0 ? null : thumbsUp / thumbsTotal;
}

// ================================================================ support

enum TicketStatus { open, resolved, closed }

class SupportTicket {
  const new({
    required this.id,
    required this.userId,
    required this.type,
    required this.message,
    required this.status,
    required this.createdAt,
    this.orderId,
    this.shortCode,
    this.customerName,
    this.reply,
    this.refundCents = 0,
    this.pointsGiven = 0,
    this.orderTotalCents,
    this.orderRefundedCents = 0,
    this.paymentStatus,
    this.loyaltyAccountId,
    this.escalatedAt,
    this.escalationNote,
    this.restaurantId,
    this.restaurantName,
  });

  factory fromRow(Map<String, dynamic> r) => SupportTicket(
    id: r['id'] as String,
    userId: r['user_id'] as String? ?? '',
    type: r['type'] as String,
    message: r['message'] as String,
    status: TicketStatus.values.firstWhere(
      (s) => s.name == r['status'],
      orElse: () => TicketStatus.open,
    ),
    createdAt: _date(r['created_at']) ?? DateTime(2000),
    orderId: r['order_id'] as String?,
    shortCode: r['short_code'] as String?,
    customerName: r['customer_name'] as String?,
    reply: r['reply'] as String?,
    refundCents: _int(r['refund_cents']),
    pointsGiven: _int(r['points_given']),
    orderTotalCents: r['order_total_cents'] == null
        ? null
        : _int(r['order_total_cents']),
    orderRefundedCents: _int(r['order_refunded_cents']),
    paymentStatus: r['payment_status'] as String?,
    loyaltyAccountId: r['loyalty_account_id'] as String?,
    escalatedAt: _date(r['escalated_at']),
    escalationNote: r['escalation_note'] as String?,
    restaurantId: r['restaurant_id'] as String?,
    restaurantName: r['restaurant_name'] as String?,
  );

  final String id;
  final String userId;

  /// missing_item | wrong_item | late | quality | other
  final String type;
  final String message;
  final TicketStatus status;
  final DateTime createdAt;
  final String? orderId;
  final String? shortCode;
  final String? customerName;
  final String? reply;
  final int refundCents;
  final int pointsGiven;
  final int? orderTotalCents;
  final int orderRefundedCents;
  final String? paymentStatus;
  final String? loyaltyAccountId;
  final DateTime? escalatedAt;
  final String? escalationNote;
  final String? restaurantId;
  final String? restaurantName;

  /// Most that can still go back to the card.
  int get refundableCents {
    final total = orderTotalCents;
    if (total == null) return 0;
    if (paymentStatus != 'succeeded' && paymentStatus != 'partially_refunded') {
      return 0;
    }
    return (total - orderRefundedCents).clamp(0, total);
  }

  String get typeLabel => switch (type) {
    'missing_item' => 'Missing item',
    'wrong_item' => 'Wrong item',
    'late' => 'Late order',
    'quality' => 'Food quality',
    _ => 'Other',
  };
}

// ================================================================ reports

class ReportPeriod {
  const new({
    this.salesCents = 0,
    this.grossCents = 0,
    this.refundedCents = 0,
    this.tipsCents = 0,
    this.taxCents = 0,
    this.orders = 0,
    this.aovCents = 0,
    this.avgPrepMinutes,
    this.cancelled = 0,
    this.placed = 0,
    this.newCustomers = 0,
    this.returningCustomers = 0,
    this.loyaltyOrders = 0,
    this.promoCostCents = 0,
    this.rewardCostCents = 0,
    this.modes = const {},
  });

  factory fromJson(Map<String, dynamic> j) => ReportPeriod(
    salesCents: _int(j['sales_cents']),
    grossCents: _int(j['gross_cents']),
    refundedCents: _int(j['refunded_cents']),
    tipsCents: _int(j['tips_cents']),
    taxCents: _int(j['tax_cents']),
    orders: _int(j['orders']),
    aovCents: _int(j['aov_cents']),
    avgPrepMinutes: (j['avg_prep_minutes'] as num?)?.toDouble(),
    cancelled: _int(j['cancelled']),
    placed: _int(j['placed']),
    newCustomers: _int(j['new_customers']),
    returningCustomers: _int(j['returning_customers']),
    loyaltyOrders: _int(j['loyalty_orders']),
    promoCostCents: _int(j['promo_cost_cents']),
    rewardCostCents: _int(j['reward_cost_cents']),
    modes: {
      for (final e in (j['modes'] as Map? ?? const {}).entries)
        '${e.key}': _int(e.value),
    },
  );

  /// Food sales after discounts (what the restaurant earns before fees).
  final int salesCents;
  final int grossCents;
  final int refundedCents;
  final int tipsCents;
  final int taxCents;
  final int orders;
  final int aovCents;
  final double? avgPrepMinutes;
  final int cancelled;
  final int placed;
  final int newCustomers;
  final int returningCustomers;
  final int loyaltyOrders;
  final int promoCostCents;
  final int rewardCostCents;
  final Map<String, int> modes;

  double? get cancellationRate => placed == 0 ? null : cancelled / placed;
  double? get loyaltyShare => orders == 0 ? null : loyaltyOrders / orders;
  double? get newShare {
    final all = newCustomers + returningCustomers;
    return all == 0 ? null : newCustomers / all;
  }
}

typedef HourBucket = ({int hour, int orders, int salesCents});
typedef DayBucket = ({
  DateTime day,
  int orders,
  int salesCents,
  int loyaltyOrders,
});
typedef TopItem = ({String name, int quantity, int revenueCents});

class ReportDashboard {
  const new({
    required this.current,
    required this.previous,
    this.timezone = 'America/New_York',
    this.byHour = const [],
    this.byDay = const [],
    this.topItems = const [],
    this.loyalty,
  });

  factory fromJson(Map<String, dynamic> j) => ReportDashboard(
    timezone: j['timezone'] as String? ?? 'America/New_York',
    current: ReportPeriod.fromJson(
      (j['current'] as Map? ?? const {}).cast<String, dynamic>(),
    ),
    previous: ReportPeriod.fromJson(
      (j['previous'] as Map? ?? const {}).cast<String, dynamic>(),
    ),
    byHour: [
      for (final h in _list(j['by_hour']))
        (
          hour: _int(h['hour']),
          orders: _int(h['orders']),
          salesCents: _int(h['sales_cents']),
        ),
    ],
    byDay: [
      for (final d in _list(j['by_day']))
        (
          day: DateTime.parse(d['day'] as String),
          orders: _int(d['orders']),
          salesCents: _int(d['sales_cents']),
          loyaltyOrders: _int(d['loyalty_orders']),
        ),
    ],
    topItems: [
      for (final t in _list(j['top_items']))
        (
          name: t['name'] as String,
          quantity: _int(t['quantity']),
          revenueCents: _int(t['revenue_cents']),
        ),
    ],
    loyalty: j['loyalty'] is Map
        ? LoyaltyLiability.fromJson(
            (j['loyalty'] as Map).cast<String, dynamic>(),
          )
        : null,
  );

  final String timezone;
  final ReportPeriod current;
  final ReportPeriod previous;
  final List<HourBucket> byHour;
  final List<DayBucket> byDay;
  final List<TopItem> topItems;
  final LoyaltyLiability? loyalty;
}

// ================================================================ staff

class StaffMember {
  const new({
    required this.memberId,
    required this.userId,
    required this.role,
    this.name,
    this.email,
    this.locationIds,
    this.active = true,
    this.hasPin = false,
    this.joinedAt,
  });

  factory fromRow(Map<String, dynamic> r) => StaffMember(
    memberId: r['member_id'] as String,
    userId: r['user_id'] as String,
    name: r['name'] as String?,
    email: r['email'] as String?,
    role: _role(r['role']),
    locationIds: (r['location_ids'] as List?)?.cast<String>(),
    active: r['active'] as bool? ?? true,
    hasPin: r['has_pin'] as bool? ?? false,
    joinedAt: _date(r['joined_at']),
  );

  final String memberId;
  final String userId;
  final String? name;
  final String? email;
  final MemberRole role;

  /// null = every location.
  final List<String>? locationIds;
  final bool active;
  final bool hasPin;
  final DateTime? joinedAt;

  String get label =>
      name?.trim().isNotEmpty ?? false ? name!.trim() : email ?? 'Team member';
}

class StaffInvite {
  const new({
    required this.id,
    required this.email,
    required this.role,
    required this.expiresAt,
    this.locationIds,
  });

  factory fromRow(Map<String, dynamic> r) => StaffInvite(
    id: r['id'] as String,
    email: r['email'] as String,
    role: _role(r['role']),
    locationIds: (r['location_ids'] as List?)?.cast<String>(),
    expiresAt: _date(r['expires_at']) ?? DateTime(2000),
  );

  final String id;
  final String email;
  final MemberRole role;
  final List<String>? locationIds;
  final DateTime expiresAt;
}

class AuditEntry {
  const new({
    required this.id,
    required this.action,
    required this.entity,
    required this.actorName,
    required this.createdAt,
    this.entityId,
    this.before,
    this.after,
  });

  factory fromRow(Map<String, dynamic> r) => AuditEntry(
    id: r['id'] as String,
    action: r['action'] as String,
    entity: r['entity'] as String,
    entityId: r['entity_id'] as String?,
    actorName: r['actor_name'] as String? ?? 'Someone',
    before: (r['before'] as Map?)?.cast<String, dynamic>(),
    after: (r['after'] as Map?)?.cast<String, dynamic>(),
    createdAt: _date(r['created_at']) ?? DateTime(2000),
  );

  final String id;
  final String action;
  final String entity;
  final String? entityId;
  final String actorName;
  final Map<String, dynamic>? before;
  final Map<String, dynamic>? after;
  final DateTime createdAt;
}

class Payout {
  const new({
    required this.id,
    required this.amountCents,
    required this.status,
    required this.arrivalDate,
  });

  factory fromJson(Map<String, dynamic> j) => Payout(
    id: j['id'] as String,
    amountCents: _int(j['amount_cents']),
    status: j['status'] as String,
    arrivalDate: _date(j['arrival_date']) ?? DateTime(2000),
  );

  final String id;
  final int amountCents;

  /// paid | pending | in_transit | canceled | failed
  final String status;
  final DateTime arrivalDate;
}

// ================================================================ repo

/// Merchant back-office reads and actions (P9). Every aggregate is an RPC.
class OpsRepository {
  new(this._db);

  final SupabaseClient _db;

  Future<List<Map<String, dynamic>>> _rows(
    String fn,
    Map<String, Object?> params,
  ) async {
    final res = await _db.rpc<dynamic>(fn, params: params);
    return _list(res);
  }

  // ---------------------------------------------------------- customers
  Future<Result<List<CustomerSummary>>> customers(
    String restaurantId, {
    String? search,
    int limit = 50,
    int offset = 0,
  }) => guard(() async {
    final rows = await _rows('restaurant_customers', {
      'p_restaurant': restaurantId,
      'p_search': search,
      'p_limit': limit,
      'p_offset': offset,
    });
    return [for (final r in rows) CustomerSummary.fromRow(r)];
  });

  Future<Result<CustomerDetail>> customer(String restaurantId, String userId) =>
      guard(() async {
        final res = await _db.rpc<dynamic>(
          'restaurant_customer',
          params: {'p_restaurant': restaurantId, 'p_user': userId},
        );
        if (res is! Map) throw const NotFoundFailure();
        return CustomerDetail.fromJson(res.cast<String, dynamic>());
      });

  Future<Result<void>> addNote(
    String restaurantId,
    String userId,
    String note,
  ) => guard(() async {
    await _db.from('customer_notes').insert({
      'restaurant_id': restaurantId,
      'user_id': userId,
      'note': note.trim(),
      'author_id': _db.auth.currentUser?.id,
    });
  });

  Future<Result<void>> deleteNote(String id) => guard(() async {
    await _db.from('customer_notes').delete().eq('id', id);
  });

  // ---------------------------------------------------------- reviews
  Future<Result<List<Review>>> reviews(
    String restaurantId, {
    String? locationId,
    List<int>? stars,
    bool onlyComments = false,
    int limit = 50,
    int offset = 0,
  }) => guard(() async {
    final rows = await _rows('restaurant_reviews', {
      'p_restaurant': restaurantId,
      'p_location': locationId,
      'p_stars': stars,
      'p_only_comments': onlyComments,
      'p_limit': limit,
      'p_offset': offset,
    });
    return [for (final r in rows) Review.fromRow(r)];
  });

  Future<Result<ReviewSummary>> reviewSummary(
    String restaurantId, {
    String? locationId,
    int days = 90,
  }) => guard(() async {
    final res = await _db.rpc<dynamic>(
      'review_summary',
      params: {
        'p_restaurant': restaurantId,
        'p_location': locationId,
        'p_days': days,
      },
    );
    return ReviewSummary.fromJson((res as Map).cast<String, dynamic>());
  });

  // ---------------------------------------------------------- support
  Future<Result<List<SupportTicket>>> tickets(
    String restaurantId, {
    TicketStatus? status,
  }) => guard(() async {
    final rows = await _rows('restaurant_tickets', {
      'p_restaurant': restaurantId,
      'p_status': status?.name,
    });
    return [for (final r in rows) SupportTicket.fromRow(r)];
  });

  Future<Result<void>> resolveTicket(
    String ticketId, {
    required String reply,
    int points = 0,
    TicketStatus status = TicketStatus.resolved,
  }) => guard(() async {
    await _db.rpc<void>(
      'resolve_ticket',
      params: {
        'p_ticket': ticketId,
        'p_reply': reply,
        'p_points': points,
        'p_status': status.name,
      },
    );
  });

  Future<Result<void>> escalateTicket(String ticketId, String note) =>
      guard(() async {
        await _db.rpc<void>(
          'escalate_ticket',
          params: {'p_ticket': ticketId, 'p_note': note},
        );
      });

  // ---------------------------------------------------------- reports
  Future<Result<ReportDashboard>> dashboard(
    String restaurantId, {
    required DateTime from,
    required DateTime to,
    String? locationId,
  }) => guard(() async {
    final res = await _db.rpc<dynamic>(
      'report_dashboard',
      params: {
        'p_restaurant': restaurantId,
        'p_location': locationId,
        'p_from': _date10(from),
        'p_to': _date10(to),
      },
    );
    return ReportDashboard.fromJson((res as Map).cast<String, dynamic>());
  });

  /// Raw rows for the CSV export.
  Future<Result<List<Map<String, dynamic>>>> reportOrders(
    String restaurantId, {
    required DateTime from,
    required DateTime to,
    String? locationId,
  }) => guard(
    () => _rows('report_orders', {
      'p_restaurant': restaurantId,
      'p_location': locationId,
      'p_from': _date10(from),
      'p_to': _date10(to),
    }),
  );

  // ---------------------------------------------------------- staff
  Future<Result<List<StaffMember>>> staff(String restaurantId) =>
      guard(() async {
        final rows = await _rows('list_staff', {'p_restaurant': restaurantId});
        return [for (final r in rows) StaffMember.fromRow(r)];
      });

  Future<Result<List<StaffInvite>>> invites(String restaurantId) =>
      guard(() async {
        final rows = await _db
            .from('staff_invites')
            .select()
            .eq('restaurant_id', restaurantId)
            .isFilter('accepted_at', null)
            .order('created_at', ascending: false);
        return [for (final r in rows) StaffInvite.fromRow(r)];
      });

  Future<Result<void>> invite(
    String restaurantId, {
    required String email,
    required MemberRole role,
    List<String>? locationIds,
  }) => guard(() async {
    await _db.rpc<dynamic>(
      'invite_staff',
      params: {
        'p_restaurant': restaurantId,
        'p_email': email.trim(),
        'p_role': role.name,
        'p_location_ids': locationIds,
      },
    );
  });

  Future<Result<void>> revokeInvite(String id) => guard(() async {
    await _db.from('staff_invites').delete().eq('id', id);
  });

  /// Joins every pending invite for the signed-in user's email.
  Future<Result<int>> acceptInvites() => guard(() async {
    final n = await _db.rpc<dynamic>('accept_staff_invites');
    return (n as num? ?? 0).toInt();
  });

  Future<Result<void>> updateMember(
    String memberId, {
    required MemberRole role,
    required bool active,
    List<String>? locationIds,
  }) => guard(() async {
    await _db.rpc<void>(
      'update_member',
      params: {
        'p_member': memberId,
        'p_role': role.name,
        'p_location_ids': locationIds,
        'p_active': active,
      },
    );
  });

  Future<Result<void>> setMemberPin(String memberId, String pin) =>
      guard(() async {
        await _db.rpc<void>(
          'set_member_pin',
          params: {'p_member': memberId, 'p_pin': pin},
        );
      });

  Future<Result<List<AuditEntry>>> audit(
    String restaurantId, {
    DateTime? before,
    String? prefix,
    int limit = 50,
  }) => guard(() async {
    final rows = await _rows('audit_feed', {
      'p_restaurant': restaurantId,
      'p_before': before?.toUtc().toIso8601String(),
      'p_limit': limit,
      'p_prefix': prefix,
    });
    return [for (final r in rows) AuditEntry.fromRow(r)];
  });
}
