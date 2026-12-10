import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Initialises Supabase when the env file provides a URL and publishable key.
///
/// Returns `false` (and does nothing) when they are missing, so the apps can
/// still launch to a placeholder without a backend.
Future<bool> initSupabase(AppConfig config) async {
  if (!config.hasSupabase) return false;
  await Supabase.initialize(
    url: config.supabaseUrl,
    publishableKey: config.supabasePublishableKey,
  );
  return true;
}

/// The shared Supabase client. Only valid after [initSupabase] returned true.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);
