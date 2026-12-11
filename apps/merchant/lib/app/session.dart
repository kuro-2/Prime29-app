import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, User;

/// Local storage. Overridden in `bootstrap` (and in tests).
final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('prefsProvider must be overridden'),
);

/// Clock, overridable in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final authStateProvider = StreamProvider<AuthState?>((ref) {
  try {
    return ref.watch(supabaseClientProvider).auth.onAuthStateChange;
  } on Object {
    return const Stream.empty();
  }
});

/// The signed-in team member's account (null when signed out).
final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateProvider);
  try {
    return ref.watch(supabaseClientProvider).auth.currentUser;
  } on Object {
    return null;
  }
});

/// Every restaurant/location this account works at.
final workplacesProvider = FutureProvider<List<WorkPlace>>((ref) async {
  if (ref.watch(currentUserProvider) == null) return const [];
  // Join any team invites sent to this (verified) email first.
  await ref.watch(opsRepositoryProvider).acceptInvites();
  final res = await ref.watch(merchantRepositoryProvider).memberships();
  return res.orThrow;
});

/// The location the tablet is working on (remembered per device).
class SelectedLocation extends Notifier<String?> {
  static const _key = 'merchant.location.v1';

  @override
  String? build() => ref.watch(prefsProvider).getString(_key);

  Future<void> select(String locationId) async {
    state = locationId;
    await ref.read(prefsProvider).setString(_key, locationId);
  }
}

final selectedLocationIdProvider = NotifierProvider<SelectedLocation, String?>(
  SelectedLocation.new,
);

/// The current workplace: the remembered location if still allowed,
/// otherwise the first one. Null while loading or with no restaurant.
final workplaceProvider = Provider<WorkPlace?>((ref) {
  final all = ref.watch(workplacesProvider).value ?? const <WorkPlace>[];
  if (all.isEmpty) return null;
  final id = ref.watch(selectedLocationIdProvider);
  return all.firstWhere((w) => w.locationId == id, orElse: () => all.first);
});

/// Who is using a shared tablet right now (staff PIN switch). The server
/// always enforces the signed-in account's role; the PIN can only narrow
/// what the UI offers and names the person in order notes.
class ActingAs extends Notifier<({String name, MemberRole role})?> {
  @override
  ({String name, MemberRole role})? build() => null;

  // A method (not a setter) reads better at call sites: actingAs.set(x).
  // ignore: use_setters_to_change_properties
  void set(({String name, MemberRole role})? who) => state = who;
}

final actingAsProvider =
    NotifierProvider<ActingAs, ({String name, MemberRole role})?>(ActingAs.new);

/// The role the UI should honour: the lower of the account and the PIN.
final effectiveRoleProvider = Provider<MemberRole>((ref) {
  final account = ref.watch(workplaceProvider)?.role ?? MemberRole.staff;
  final pin = ref.watch(actingAsProvider)?.role;
  if (pin == null) return account;
  return pin.index < account.index ? pin : account;
});

bool canManage(MemberRole role) => role.atLeast(MemberRole.manager);
