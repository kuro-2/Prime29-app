import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/onboarding/presentation/hours_editor.dart';
import 'package:merchant/features/settings/domain/zone_geometry.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

/// The selected store's settings row (with hours, fees, special hours).
final FutureProvider<Map<String, dynamic>?> storeSettingsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
      final id = ref.watch(workplaceProvider)?.locationId;
      if (id == null) return null;
      final res = await ref.watch(merchantRepositoryProvider).location(id);
      return res.valueOrNull;
    });

/// Delivery zones with outlines (for the map editor).
final FutureProvider<List<DeliveryZoneRow>> zonesProvider =
    FutureProvider.autoDispose<List<DeliveryZoneRow>>((ref) async {
      final id = ref.watch(workplaceProvider)?.locationId;
      if (id == null) return const [];
      final res = await ref.watch(merchantRepositoryProvider).zones(id);
      return res.valueOrNull ?? const [];
    });

/// Fee row as the operator sets it (PRD §5.5).
typedef FeeSetting = ({
  String type, // service | small_order | packaging
  bool active,
  String mode, // flat | percent | percent_capped
  int? flatCents,
  int? pctBps,
  int? capCents,
  int? thresholdCents,
});

/// What a zone editor saves.
typedef ZoneDraft = ({
  String? id,
  String name,
  bool isRadius,
  double miles,
  List<LatLngPoint> points,
  int feeCents,
  int minOrderCents,
  int extraMinutes,
  String provider,
});

/// Fees validation shared by the form and tests.
String? feeProblem(FeeSetting f) {
  if (!f.active) return null;
  if (f.mode == 'flat' && (f.flatCents == null || f.flatCents! < 0)) {
    return 'Enter the fee amount.';
  }
  if (f.mode != 'flat') {
    final bps = f.pctBps;
    if (bps == null || bps <= 0 || bps > 3000) {
      return 'Percent fees must be between 0.01% and 30%.';
    }
    if (f.mode == 'percent_capped' &&
        (f.capCents == null || f.capCents! <= 0)) {
      return 'Enter the cap.';
    }
  }
  if (f.type == 'small_order' &&
      (f.thresholdCents == null || f.thresholdCents! <= 0)) {
    return 'Enter the order size below which the fee applies.';
  }
  return null;
}

/// Store settings writes; each returns a friendly error or null.
class SettingsController {
  new(this._ref);

  final Ref _ref;

  MerchantRepository get _repo => _ref.read(merchantRepositoryProvider);
  String? get _location => _ref.read(workplaceProvider)?.locationId;

  void _refresh() {
    _ref
      ..invalidate(storeSettingsProvider)
      ..invalidate(zonesProvider);
  }

  Future<String?> _done(Future<Result<Object?>> f) async {
    final res = await f;
    _refresh();
    return res.failureOrNull?.message;
  }

  /// Fulfillment, scheduling, throttling and tipping columns.
  Future<String?> update(Map<String, Object?> fields) async {
    final id = _location;
    if (id == null) return 'Pick a store first.';
    if (fields['accepts_delivery'] == false &&
        fields['accepts_pickup'] == false &&
        fields['accepts_curbside'] == false) {
      return 'Keep at least one way to order on.';
    }
    return await _done(_repo.updateLocation(id, fields));
  }

  Future<String?> saveHours(List<OpenRange> hours) async {
    final id = _location;
    if (id == null) return 'Pick a store first.';
    return await _done(_repo.saveHours(id, hours));
  }

  /// Holiday / special day: closed all day, or open [opens]–[closes].
  Future<String?> saveSpecialDay({
    required DateTime date,
    required bool closed,
    String? opens,
    String? closes,
    String? note,
    String? id,
  }) async {
    final location = _location;
    if (location == null) return 'Pick a store first.';
    if (!closed && (opens == null || closes == null)) {
      return 'Set opening and closing times, or mark the day closed.';
    }
    final day =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    return await _done(
      _repo.save('special_hours', {
        'id': ?id,
        'location_id': location,
        'date': day,
        'closed': closed,
        'opens': closed ? null : opens,
        'closes': closed ? null : closes,
        'note': note,
      }),
    );
  }

  Future<String?> deleteSpecialDay(String id) =>
      _done(_repo.delete('special_hours', id));

  Future<String?> saveFee(FeeSetting fee, {String? id}) async {
    final location = _location;
    if (location == null) return 'Pick a store first.';
    if (feeProblem(fee) case final p?) return p;
    return await _done(
      _repo.save('fees', {
        'id': ?id,
        'location_id': location,
        'type': fee.type,
        'active': fee.active,
        'mode': fee.mode,
        'flat_cents': fee.mode == 'flat' ? fee.flatCents : null,
        'pct_bps': fee.mode == 'flat' ? null : fee.pctBps,
        'cap_cents': fee.mode == 'percent_capped' ? fee.capCents : null,
        'threshold_cents': fee.type == 'small_order'
            ? fee.thresholdCents
            : null,
      }),
    );
  }

  Future<String?> saveZone(ZoneDraft z) async {
    final location = _location;
    if (location == null) return 'Pick a store first.';
    if (z.feeCents < 0 || z.minOrderCents < 0 || z.extraMinutes < 0) {
      return "Fees and minutes can't be negative.";
    }
    if (z.isRadius) {
      if (z.miles <= 0 || z.miles > 15) {
        return 'Pick a radius between 0.5 and 15 miles.';
      }
      final res = await _repo.saveRadiusZone(
        locationId: location,
        miles: z.miles,
        feeCents: z.feeCents,
        minOrderCents: z.minOrderCents,
        extraMinutes: z.extraMinutes,
        zoneId: z.id,
      );
      if (res.failureOrNull case final f?) return f.message;
      // Radius zones keep name/provider via a plain update.
      return await _done(
        _repo.save('delivery_zones', {
          'id': res.valueOrNull,
          'name': z.name,
          'provider': z.provider,
        }),
      );
    }
    if (zoneProblem(z.points) case final p?) return p;
    return await _done(
      _repo.savePolygonZone(
        locationId: location,
        points: openRing(z.points),
        feeCents: z.feeCents,
        minOrderCents: z.minOrderCents,
        extraMinutes: z.extraMinutes,
        provider: z.provider,
        name: z.name,
        zoneId: z.id,
      ),
    );
  }

  Future<String?> setZoneActive(String id, {required bool active}) =>
      _done(_repo.save('delivery_zones', {'id': id, 'active': active}));

  Future<String?> deleteZone(String id) =>
      _done(_repo.delete('delivery_zones', id));
}

final settingsControllerProvider = Provider<SettingsController>(
  SettingsController.new,
);
