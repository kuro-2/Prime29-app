import 'dart:async';
import 'dart:convert';

import 'package:customer/app/providers.dart';
import 'package:geolocator/geolocator.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'fulfillment_controller.g.dart';

/// Delivery | Pickup + where + when (PRD §4.2). Curbside is chosen at
/// checkout for pickup orders.
class FulfillmentState {
  const new({
    this.mode = FulfillmentMode.delivery,
    this.address,
    this.addressLabel,
    this.scheduledFor,
  });
  factory fromJson(Map<String, dynamic> j) => FulfillmentState(
    mode: FulfillmentMode.values.byName(j['mode'] as String? ?? 'delivery'),
    address: j['address'] == null
        ? null
        : ResolvedAddress.fromJson((j['address'] as Map).cast()),
    addressLabel: j['label'] as String?,
    scheduledFor: j['scheduled_for'] == null
        ? null
        : DateTime.parse(j['scheduled_for'] as String),
  );

  final FulfillmentMode mode;
  final ResolvedAddress? address;

  /// "Home", "Work" or null for an unsaved address.
  final String? addressLabel;

  /// null = ASAP.
  final DateTime? scheduledFor;

  bool get hasAddress => address != null;
  bool get isDelivery => mode == FulfillmentMode.delivery;

  FulfillmentState copyWith({
    FulfillmentMode? mode,
    ResolvedAddress? address,
    String? addressLabel,
    DateTime? scheduledFor,
    bool asap = false,
  }) => FulfillmentState(
    mode: mode ?? this.mode,
    address: address ?? this.address,
    addressLabel: address != null ? addressLabel : this.addressLabel,
    scheduledFor: asap ? null : (scheduledFor ?? this.scheduledFor),
  );

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'address': ?address?.toJson(),
    'label': ?addressLabel,
    'scheduled_for': ?scheduledFor?.toIso8601String(),
  };
}

/// Demo addresses used when no Google Maps key is configured (dev only):
/// each sits inside the seeded delivery zones.
const demoAddresses = [
  ResolvedAddress(
    line1: '221 Washington St',
    city: 'Hoboken',
    state: 'NJ',
    zip: '07030',
    lat: 40.7406,
    lng: -74.0303,
  ),
  ResolvedAddress(
    line1: '120 N 6th St',
    city: 'Brooklyn',
    state: 'NY',
    zip: '11249',
    lat: 40.7190,
    lng: -73.9597,
  ),
  ResolvedAddress(
    line1: '600 Congress Ave',
    city: 'Austin',
    state: 'TX',
    zip: '78701',
    lat: 30.2687,
    lng: -97.7425,
  ),
];

/// Why "Use my location" did not produce an address.
enum LocateFailure { serviceOff, denied, deniedForever, lookupFailed }

@Riverpod(keepAlive: true)
class Fulfillment extends _$Fulfillment {
  static const _key = 'fulfillment.v1';

  @override
  FulfillmentState build() {
    final raw = ref.watch(prefsProvider).getString(_key);
    if (raw == null) return const FulfillmentState();
    try {
      final restored = FulfillmentState.fromJson(
        (jsonDecode(raw) as Map).cast(),
      );
      // A scheduled time in the past falls back to ASAP.
      final when = restored.scheduledFor;
      if (when != null && when.isBefore(ref.read(clockProvider)())) {
        return restored.copyWith(asap: true);
      }
      return restored;
    } on Object {
      return const FulfillmentState();
    }
  }

  void _save(FulfillmentState next) {
    state = next;
    unawaited(
      ref.read(prefsProvider).setString(_key, jsonEncode(next.toJson())),
    );
  }

  void setMode(FulfillmentMode mode) => _save(state.copyWith(mode: mode));

  void setAddress(ResolvedAddress address, {String? label}) =>
      _save(state.copyWith(address: address, addressLabel: label));

  void setTime(DateTime? when) => _save(
    when == null
        ? state.copyWith(asap: true)
        : state.copyWith(scheduledFor: when),
  );

  /// Asks for location permission (after the in-app pre-prompt) and turns
  /// the position into an address. Returns null on success.
  Future<LocateFailure?> useMyLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocateFailure.serviceOff;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return LocateFailure.deniedForever;
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      return LocateFailure.denied;
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    final places = ref.read(placesClientProvider);
    if (!places.isConfigured) {
      // Dev without a Maps key: use the nearest demo address.
      final nearest = [...demoAddresses]
        ..sort(
          (a, b) =>
              Geolocator.distanceBetween(
                pos.latitude,
                pos.longitude,
                a.lat,
                a.lng,
              ).compareTo(
                Geolocator.distanceBetween(
                  pos.latitude,
                  pos.longitude,
                  b.lat,
                  b.lng,
                ),
              ),
        );
      setAddress(nearest.first);
      return null;
    }
    final result = await places.reverseGeocode(pos.latitude, pos.longitude);
    return await result.when(
      ok: (address) async {
        setAddress(address);
        return null;
      },
      err: (_) async => LocateFailure.lookupFailed,
    );
  }
}
