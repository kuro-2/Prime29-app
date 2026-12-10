import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:merchant/app/session.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

/// Toast health for the selected location (null = not a manager / none).
final FutureProvider<ToastHealth?> toastHealthProvider =
    FutureProvider.autoDispose<ToastHealth?>((ref) async {
      final location = ref.watch(workplaceProvider)?.locationId;
      if (location == null) return null;
      final res = await ref
          .watch(merchantRepositoryProvider)
          .toastHealth(location);
      if (res.failureOrNull case final f?) throw f;
      return res.valueOrNull;
    });

/// A Toast config entity for the mapping dropdowns.
typedef ToastOption = ({String guid, String name});

/// What Toast offers for mapping (dining options, payment types…).
class ToastConfig {
  const new({
    this.dining = const [],
    this.payments = const [],
    this.discounts = const [],
    this.charges = const [],
    this.revenue = const [],
  });

  factory fromJson(Map<String, dynamic> j) {
    List<ToastOption> list(String key) => [
      for (final e
          in (j[key] as List? ?? const []).cast<Map<String, dynamic>>())
        (guid: e['guid'] as String, name: e['name'] as String? ?? ''),
    ];
    return ToastConfig(
      dining: list('dining'),
      payments: list('payments'),
      discounts: list('discounts'),
      charges: list('charges'),
      revenue: list('revenue'),
    );
  }

  final List<ToastOption> dining;
  final List<ToastOption> payments;
  final List<ToastOption> discounts;
  final List<ToastOption> charges;
  final List<ToastOption> revenue;
}

/// The mapping fields, in the order the screen shows them:
/// (column, label, which Toast list).
const toastMappingFields = <(String, String, String)>[
  ('dining_option_delivery', 'Delivery dining option', 'dining'),
  ('dining_option_takeout', 'Pickup dining option', 'dining'),
  ('dining_option_curbside', 'Curbside dining option (optional)', 'dining'),
  ('revenue_center_guid', 'Revenue center (optional)', 'revenue'),
  ('alt_payment_type_guid', 'Payment type ("Prime29 App")', 'payments'),
  ('discount_promo_guid', 'Discount for promotions', 'discounts'),
  ('discount_reward_guid', 'Discount for rewards', 'discounts'),
  ('service_charge_delivery_guid', 'Delivery fee charge', 'charges'),
  ('service_charge_service_guid', 'Service fee charge', 'charges'),
  ('service_charge_other_guid', 'Other fees charge (optional)', 'charges'),
];

List<ToastOption> optionsFor(ToastConfig c, String list) => switch (list) {
  'dining' => c.dining,
  'payments' => c.payments,
  'discounts' => c.discounts,
  'charges' => c.charges,
  _ => c.revenue,
};

final RegExp _guid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// Friendly problem with a typed restaurant GUID, or null.
String? guidProblem(String v) => _guid.hasMatch(v.trim())
    ? null
    : 'Paste the restaurant GUID from Toast Web (36 characters).';

class ToastController {
  new(this._ref);

  final Ref _ref;

  MerchantRepository get _repo => _ref.read(merchantRepositoryProvider);
  String? get _location => _ref.read(workplaceProvider)?.locationId;

  Future<String?> _run(
    Future<Result<Object?>> Function(String location) body,
  ) async {
    final location = _location;
    if (location == null) return 'Pick a store first.';
    final res = await body(location);
    _ref.invalidate(toastHealthProvider);
    return res.failureOrNull?.message;
  }

  /// Links the store; returns an error or null.
  Future<String?> link(String guid) async {
    if (guidProblem(guid) case final p?) return p;
    return await _run(
      (l) => _repo.toastConnect('link', l, {
        'restaurant_guid': guid.trim().toLowerCase(),
      }),
    );
  }

  Future<Result<ToastConfig>> config() async {
    final location = _location;
    if (location == null) {
      return const Err(ValidationFailure('Pick a store first.'));
    }
    final res = await _repo.toastConnect('config', location);
    return switch (res) {
      Ok(:final value) => Ok(ToastConfig.fromJson(value)),
      Err(:final failure) => Err(failure),
    };
  }

  Future<String?> saveMapping(Map<String, String?> mapping) =>
      _run((l) => _repo.toastConnect('map', l, {'mapping': mapping}));

  Future<String?> setStatus(String status, {String? kitchenSource}) => _run(
    (l) => _repo.toastConnect('status', l, {
      'status': status,
      'kitchen_source': ?kitchenSource,
    }),
  );

  Future<String?> unlink() => _run((l) => _repo.toastConnect('unlink', l));

  /// Imports menu + stock; returns a summary or an error.
  Future<({String? error, String? summary})> syncMenu() async {
    final location = _location;
    if (location == null) return (error: 'Pick a store first.', summary: null);
    final res = await _repo.syncToastMenu(location);
    _ref.invalidate(toastHealthProvider);
    return switch (res) {
      Ok(:final value) => (
        error: null,
        summary:
            'Menu synced: ${value['added'] ?? 0} added, '
            '${value['updated'] ?? 0} updated, '
            '${value['removed'] ?? 0} removed.',
      ),
      Err(:final failure) => (error: failure.message, summary: null),
    };
  }

  /// Queues the order again and runs the outbox now.
  Future<String?> retry(String orderId) async {
    final res = await _repo.retryPosSync(orderId);
    if (res.failureOrNull case final f?) return f.message;
    final location = _location;
    if (location != null) await _repo.pushToastNow(location);
    _ref.invalidate(toastHealthProvider);
    return null;
  }

  Future<String?> markManual(String orderId) async {
    final res = await _repo.markPosEnteredManually(orderId);
    _ref.invalidate(toastHealthProvider);
    return res.failureOrNull?.message;
  }
}

final toastControllerProvider = Provider<ToastController>(ToastController.new);
