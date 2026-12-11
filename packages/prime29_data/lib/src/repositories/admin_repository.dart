import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/repositories/ops_repository.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

DateTime? _date(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;
int _int(Object? v) => (v as num? ?? 0).toInt();
List<Map<String, dynamic>> _list(Object? v) => [
  for (final e in v as List? ?? const []) (e as Map).cast<String, dynamic>(),
];

class AdminRestaurant {
  const new({
    required this.id,
    required this.name,
    required this.slug,
    required this.status,
    required this.commissionBps,
    this.locations = 0,
    this.ownerEmail,
    this.stripeConnected = false,
    this.toastLocations = 0,
    this.orders30d = 0,
    this.gmv30dCents = 0,
    this.createdAt,
  });

  factory fromRow(Map<String, dynamic> r) => AdminRestaurant(
    id: r['id'] as String,
    name: r['name'] as String,
    slug: r['slug'] as String,
    status: r['status'] as String,
    commissionBps: _int(r['commission_bps']),
    locations: _int(r['locations']),
    ownerEmail: r['owner_email'] as String?,
    stripeConnected: r['stripe_connected'] as bool? ?? false,
    toastLocations: _int(r['toast_locations']),
    orders30d: _int(r['orders_30d']),
    gmv30dCents: _int(r['gmv_30d_cents']),
    createdAt: _date(r['created_at']),
  );

  final String id;
  final String name;
  final String slug;

  /// draft | pending | live | suspended
  final String status;
  final int commissionBps;
  final int locations;
  final String? ownerEmail;
  final bool stripeConnected;
  final int toastLocations;
  final int orders30d;
  final int gmv30dCents;
  final DateTime? createdAt;
}

class AdminOrder {
  const new({
    required this.id,
    required this.shortCode,
    required this.restaurantId,
    required this.restaurantName,
    required this.status,
    required this.paymentStatus,
    required this.mode,
    required this.totalCents,
    required this.createdAt,
    this.refundedCents = 0,
    this.customerName,
    this.posSyncStatus,
  });

  factory fromRow(Map<String, dynamic> r) => AdminOrder(
    id: r['id'] as String,
    shortCode: r['short_code'] as String,
    restaurantId: r['restaurant_id'] as String,
    restaurantName: r['restaurant_name'] as String,
    status: r['status'] as String,
    paymentStatus: r['payment_status'] as String,
    mode: r['mode'] as String,
    totalCents: _int(r['total_cents']),
    refundedCents: _int(r['refunded_cents']),
    customerName: r['customer_name'] as String?,
    createdAt: _date(r['created_at']) ?? DateTime(2000),
    posSyncStatus: r['pos_sync_status'] as String?,
  );

  final String id;
  final String shortCode;
  final String restaurantId;
  final String restaurantName;
  final String status;
  final String paymentStatus;
  final String mode;
  final int totalCents;
  final int refundedCents;
  final String? customerName;
  final DateTime createdAt;
  final String? posSyncStatus;

  int get refundableCents =>
      paymentStatus == 'succeeded' || paymentStatus == 'partially_refunded'
      ? totalCents - refundedCents
      : 0;
}

class ToastLocationHealth {
  const new({
    required this.locationId,
    required this.restaurantName,
    required this.locationName,
    required this.status,
    this.menuLastSyncedAt,
    this.lastOrderSyncedAt,
    this.lastWebhookAt,
    this.lastError,
    this.pendingJobs = 0,
    this.failedJobs = 0,
    this.deadJobs = 0,
    this.unsyncedOrders = 0,
  });

  factory fromRow(Map<String, dynamic> r) => ToastLocationHealth(
    locationId: r['location_id'] as String,
    restaurantName: r['restaurant_name'] as String,
    locationName: r['location_name'] as String,
    status: r['status'] as String,
    menuLastSyncedAt: _date(r['menu_last_synced_at']),
    lastOrderSyncedAt: _date(r['last_order_synced_at']),
    lastWebhookAt: _date(r['last_webhook_at']),
    lastError: r['last_error'] as String?,
    pendingJobs: _int(r['pending_jobs']),
    failedJobs: _int(r['failed_jobs']),
    deadJobs: _int(r['dead_jobs']),
    unsyncedOrders: _int(r['unsynced_orders']),
  );

  final String locationId;
  final String restaurantName;
  final String locationName;
  final String status;
  final DateTime? menuLastSyncedAt;
  final DateTime? lastOrderSyncedAt;
  final DateTime? lastWebhookAt;
  final String? lastError;
  final int pendingJobs;
  final int failedJobs;
  final int deadJobs;
  final int unsyncedOrders;

  /// Dead jobs or orders not in Toast need a person.
  bool get needsAttention =>
      deadJobs > 0 || unsyncedOrders > 0 || status == 'error';
}

class FeatureFlag {
  const new({
    required this.key,
    required this.enabled,
    this.description,
    this.payload = const {},
  });

  factory fromRow(Map<String, dynamic> r) => FeatureFlag(
    key: r['key'] as String,
    enabled: r['enabled'] as bool? ?? false,
    description: r['description'] as String?,
    payload: (r['payload'] as Map? ?? const {}).cast<String, dynamic>(),
  );

  final String key;
  final bool enabled;
  final String? description;
  final Map<String, dynamic> payload;
}

/// Platform admin area (PRD §9). Every call is re-checked in SQL.
class AdminRepository {
  new(this._db);

  final SupabaseClient _db;

  /// From the server-set `app_metadata` claim on the session.
  bool get isPlatformAdmin =>
      _db.auth.currentUser?.appMetadata['platform_admin'] == true;

  Future<Result<List<AdminRestaurant>>> restaurants({
    String? status,
    String? search,
  }) => guard(() async {
    final res = await _db.rpc<dynamic>(
      'admin_restaurants',
      params: {'p_status': status, 'p_search': search},
    );
    return [for (final r in _list(res)) AdminRestaurant.fromRow(r)];
  });

  Future<Result<void>> setStatus(String restaurantId, String status) =>
      guard(() async {
        await _db.rpc<void>(
          'set_restaurant_status',
          params: {'p_restaurant': restaurantId, 'p_status': status},
        );
      });

  Future<Result<void>> setCommission(String restaurantId, int bps) =>
      guard(() async {
        await _db.rpc<void>(
          'admin_set_commission',
          params: {'p_restaurant': restaurantId, 'p_bps': bps},
        );
      });

  Future<Result<List<AdminOrder>>> orders({
    String? search,
    String? status,
    int limit = 100,
    int offset = 0,
  }) => guard(() async {
    final res = await _db.rpc<dynamic>(
      'admin_orders',
      params: {
        'p_search': search,
        'p_status': status,
        'p_limit': limit,
        'p_offset': offset,
      },
    );
    return [for (final r in _list(res)) AdminOrder.fromRow(r)];
  });

  Future<Result<List<SupportTicket>>> escalations({bool openOnly = true}) =>
      guard(() async {
        final res = await _db.rpc<dynamic>(
          'admin_tickets',
          params: {'p_open_only': openOnly},
        );
        return [for (final r in _list(res)) SupportTicket.fromRow(r)];
      });

  Future<Result<List<ToastLocationHealth>>> toastOverview() => guard(() async {
    final res = await _db.rpc<dynamic>('admin_toast_overview');
    return [for (final r in _list(res)) ToastLocationHealth.fromRow(r)];
  });

  Future<Result<List<FeatureFlag>>> flags() => guard(() async {
    final rows = await _db.from('feature_flags').select().order('key');
    return [for (final r in rows) FeatureFlag.fromRow(r)];
  });

  Future<Result<void>> setFlag(
    String key, {
    required bool enabled,
    Map<String, dynamic>? payload,
  }) => guard(() async {
    await _db
        .from('feature_flags')
        .update({
          'enabled': enabled,
          'payload': ?payload,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('key', key);
  });
}
