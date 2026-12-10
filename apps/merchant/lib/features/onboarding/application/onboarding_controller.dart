import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/onboarding/presentation/hours_editor.dart';
import 'package:prime29_data/prime29_data.dart';

/// Address entered in the wizard (already geocoded).
typedef StoreAddress = ({
  String line1,
  String? line2,
  String city,
  String state,
  String zip,
  double lat,
  double lng,
});

/// Onboarding writes. Each returns a friendly error, or null when saved.
class OnboardingController {
  new(this._ref);

  final Ref _ref;

  MerchantRepository get _repo => _ref.read(merchantRepositoryProvider);

  String? get restaurantId => _ref.read(workplaceProvider)?.restaurantId;
  String? get locationId => _ref.read(workplaceProvider)?.locationId;

  Future<String?> saveBusiness({
    required String name,
    required List<String> cuisine,
    required int priceLevel,
    String? description,
  }) async {
    final id = restaurantId;
    if (id == null) {
      final res = await _repo.createRestaurant(
        name: name,
        cuisine: cuisine,
        priceLevel: priceLevel,
      );
      if (res.failureOrNull case final f?) return f.message;
      await _refresh();
      if (description != null && description.isNotEmpty) {
        await _repo.updateRestaurant(res.valueOrNull!, {
          'description': description,
        });
      }
      return null;
    }
    final res = await _repo.updateRestaurant(id, {
      'name': name,
      'cuisine': cuisine,
      'price_level': priceLevel,
      'description': ?description,
    });
    return res.failureOrNull?.message;
  }

  Future<String?> saveLocation({
    required String name,
    required String phone,
    required StoreAddress address,
    String timezone = 'America/New_York',
  }) async {
    final rid = restaurantId;
    if (rid == null) return 'Add your business details first.';
    final fields = {
      'name': name,
      'phone': phone,
      'line1': address.line1,
      'line2': address.line2,
      'city': address.city,
      'state': address.state.toUpperCase(),
      'zip': address.zip,
      'lat': address.lat,
      'lng': address.lng,
      'timezone': timezone,
    };
    final lid = locationId;
    if (lid != null) {
      return (await _repo.updateLocation(lid, fields)).failureOrNull?.message;
    }
    final res = await _repo.createLocation({'restaurant_id': rid, ...fields});
    if (res.failureOrNull case final f?) return f.message;
    await _ref
        .read(selectedLocationIdProvider.notifier)
        .select(res.valueOrNull!);
    await _refresh();
    return null;
  }

  Future<String?> saveHours(List<OpenRange> hours) async {
    final lid = locationId;
    if (lid == null) return 'Add your store address first.';
    return (await _repo.saveHours(lid, hours)).failureOrNull?.message;
  }

  Future<String?> saveFulfillment({
    required bool delivery,
    required bool pickup,
    required bool curbside,
    required int prepMinutes,
  }) async {
    final lid = locationId;
    if (lid == null) return 'Add your store address first.';
    if (!delivery && !pickup && !curbside) {
      return 'Turn on at least one way to get orders.';
    }
    return (await _repo.updateLocation(lid, {
      'accepts_delivery': delivery,
      'accepts_pickup': pickup,
      'accepts_curbside': curbside,
      'default_prep_minutes': prepMinutes,
    })).failureOrNull?.message;
  }

  Future<String?> saveZone({
    required double miles,
    required int feeCents,
    required int minOrderCents,
    String? zoneId,
  }) async {
    final lid = locationId;
    if (lid == null) return 'Add your store address first.';
    return (await _repo.saveRadiusZone(
      locationId: lid,
      miles: miles,
      feeCents: feeCents,
      minOrderCents: minOrderCents,
      zoneId: zoneId,
    )).failureOrNull?.message;
  }

  /// Stripe Express onboarding URL (owners).
  Future<({String? url, String? error})> payoutsLink() async {
    final rid = restaurantId;
    if (rid == null) return (url: null, error: 'Add your business first.');
    final res = await _repo.payoutsLink(rid);
    return (url: res.valueOrNull, error: res.failureOrNull?.message);
  }

  Future<void> _refresh() async {
    _ref.invalidate(workplacesProvider);
    await _ref.read(workplacesProvider.future);
  }
}

final onboardingControllerProvider = Provider<OnboardingController>(
  OnboardingController.new,
);
