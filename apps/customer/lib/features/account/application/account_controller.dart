import 'dart:convert';

import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

/// Where the legal pages live (hosted on the marketing site).
const privacyPolicyUrl = 'https://prime29.com/legal/privacy';
const termsUrl = 'https://prime29.com/legal/terms';

/// Friendly copy for `account_deletion_blockers` codes.
String deletionBlockerText(String code) => switch (code) {
  'active_order' =>
    "You have an order in progress. You can delete your account once it's "
        'done.',
  'sole_owner' =>
    "You're the only owner of a restaurant on Prime29. Make someone else an "
        'owner first, or contact us.',
  _ => "We can't delete your account right now.",
};

/// File name for the CCPA export, e.g. `prime29-data-2026-12-11.json`.
String exportFileName(DateTime now) =>
    'prime29-data-${now.toIso8601String().substring(0, 10)}.json';

/// Pretty JSON so the export is readable in any text editor.
String exportJson(Map<String, dynamic> data) =>
    const JsonEncoder.withIndent('  ').convert(data);

class AccountController {
  new(this._ref);

  final Ref _ref;

  /// Saves one consent/profile change. Returns an error message or null.
  Future<String?> update(Profile Function(Profile) change) async {
    final repo = _ref.read(authRepositoryProvider);
    final current = (await repo.currentProfile()).valueOrNull;
    if (current == null) return 'Sign in first.';
    final res = await repo.updateProfile(change(current));
    _ref.invalidate(myProfileProvider);
    return res.failureOrNull?.message;
  }

  Future<Result<String>> exportData() async {
    final res = await _ref.read(authRepositoryProvider).exportMyData();
    return switch (res) {
      Ok(:final value) => Ok(exportJson(value)),
      Err(:final failure) => Err(failure),
    };
  }

  /// Null when the account can be deleted; otherwise why not.
  Future<String?> deletionProblem() async {
    final res = await _ref.read(authRepositoryProvider).deletionBlockers();
    if (res.failureOrNull case final f?) return f.message;
    final blockers = res.valueOrNull ?? const [];
    return blockers.isEmpty ? null : deletionBlockerText(blockers.first);
  }

  /// Returns an error message or null (then the user is signed out).
  Future<String?> deleteAccount() async {
    final res = await _ref.read(authRepositoryProvider).deleteAccount();
    return res.failureOrNull?.message;
  }
}

final accountControllerProvider = Provider<AccountController>(
  AccountController.new,
);
