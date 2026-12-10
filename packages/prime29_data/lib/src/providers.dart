import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prime29_data/src/repositories/auth_repository.dart';
import 'package:prime29_data/src/repositories/restaurant_repository.dart';
import 'package:prime29_data/src/supabase/supabase_bootstrap.dart';

final restaurantRepositoryProvider = Provider<RestaurantRepository>(
  (ref) => RestaurantRepository(ref.watch(supabaseClientProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);
