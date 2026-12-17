import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prime29_data/src/analytics/analytics.dart';
import 'package:prime29_data/src/maps/maps_loader.dart';
import 'package:prime29_data/src/repositories/admin_repository.dart';
import 'package:prime29_data/src/repositories/app_repository.dart';
import 'package:prime29_data/src/repositories/auth_repository.dart';
import 'package:prime29_data/src/repositories/checkout_repository.dart';
import 'package:prime29_data/src/repositories/discovery_repository.dart';
import 'package:prime29_data/src/repositories/experience_repository.dart';
import 'package:prime29_data/src/repositories/loyalty_repository.dart';
import 'package:prime29_data/src/repositories/merchant_repository.dart';
import 'package:prime29_data/src/repositories/ops_repository.dart';
import 'package:prime29_data/src/repositories/orders_repository.dart';
import 'package:prime29_data/src/repositories/places_client.dart';
import 'package:prime29_data/src/repositories/restaurant_repository.dart';
import 'package:prime29_data/src/supabase/supabase_bootstrap.dart';

final restaurantRepositoryProvider = Provider<RestaurantRepository>(
  (ref) => RestaurantRepository(ref.watch(supabaseClientProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);

final experienceRepositoryProvider = Provider<ExperienceRepository>(
  (ref) => ExperienceRepository(ref.watch(supabaseClientProvider)),
);

final discoveryRepositoryProvider = Provider<DiscoveryRepository>(
  (ref) => DiscoveryRepository(ref.watch(supabaseClientProvider)),
);

/// Whether Google Maps can render (key configured; on web, script loaded).
final mapsReadyProvider = FutureProvider<bool>(
  (ref) =>
      ensureMapsLoaded(const String.fromEnvironment('GOOGLE_MAPS_API_KEY')),
);

/// Places client using the app's Maps key (unconfigured when empty).
final placesClientProvider = Provider<PlacesClient>(
  (ref) => PlacesClient(const String.fromEnvironment('GOOGLE_MAPS_API_KEY')),
);

/// Public URL for a `restaurant-media` storage path (or an absolute URL).
String? mediaUrl(String? path, {int? width}) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http')) return path;
  const base = String.fromEnvironment('SUPABASE_URL');
  if (base.isEmpty) return null;
  final w = width == null ? '' : '?width=$width&resize=cover';
  final mode = width == null ? 'object' : 'render/image';
  return '$base/storage/v1/$mode/public/restaurant-media/$path$w';
}

final checkoutRepositoryProvider = Provider<CheckoutRepository>(
  (ref) => CheckoutRepository(ref.watch(supabaseClientProvider)),
);

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(ref.watch(supabaseClientProvider)),
);

final merchantRepositoryProvider = Provider<MerchantRepository>(
  (ref) => MerchantRepository(ref.watch(supabaseClientProvider)),
);

final loyaltyRepositoryProvider = Provider<LoyaltyRepository>(
  (ref) => LoyaltyRepository(ref.watch(supabaseClientProvider)),
);

final opsRepositoryProvider = Provider<OpsRepository>(
  (ref) => OpsRepository(ref.watch(supabaseClientProvider)),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(supabaseClientProvider)),
);

final appRepositoryProvider = Provider<AppRepository>(
  (ref) => AppRepository(ref.watch(supabaseClientProvider)),
);

/// Product analytics. The apps override this with a keyed instance in
/// bootstrap; the default never sends anything (tests, missing key).
final analyticsProvider = Provider<Analytics>((ref) => Analytics(apiKey: ''));
