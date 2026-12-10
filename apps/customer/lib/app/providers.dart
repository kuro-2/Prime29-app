import 'package:prime29_data/prime29_data.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, User;

part 'providers.g.dart';

/// Local storage. Overridden in `bootstrap` (and in tests).
@Riverpod(keepAlive: true)
SharedPreferences prefs(Ref ref) =>
    throw UnimplementedError('prefsProvider must be overridden');

/// Supabase auth events (empty when Supabase is not configured).
@Riverpod(keepAlive: true)
Stream<AuthState?> authState(Ref ref) {
  try {
    return ref.watch(supabaseClientProvider).auth.onAuthStateChange;
  } on Object {
    return const Stream.empty();
  }
}

/// The signed-in user, or null for guests.
@Riverpod(keepAlive: true)
User? currentUser(Ref ref) {
  ref.watch(authStateProvider);
  try {
    return ref.watch(supabaseClientProvider).auth.currentUser;
  } on Object {
    return null;
  }
}

/// Clock, overridable in tests.
@Riverpod(keepAlive: true)
DateTime Function() clock(Ref ref) => DateTime.now;
