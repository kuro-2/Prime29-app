import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show OAuthProvider;

part 'auth_controller.g.dart';

/// OAuth client ids for native Google sign-in (set via --dart-define).
const _googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
const _googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

bool get googleSignInConfigured => _googleWebClientId.isNotEmpty;

/// Sign-in flows (PRD §4.1): Apple, Google, phone OTP, email OTP, and a
/// demo password login outside production. Each returns a [Result].
@riverpod
class AuthController extends _$AuthController {
  @override
  bool build() => false; // busy

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<Result<void>> _run(Future<Result<void>> Function() action) async {
    state = true;
    try {
      return await action();
    } finally {
      if (ref.mounted) state = false;
    }
  }

  Future<Result<void>> signInWithApple() => _run(() async {
    try {
      final raw = _nonce();
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: sha256.convert(utf8.encode(raw)).toString(),
      );
      final token = credential.identityToken;
      if (token == null) {
        return const Err(AuthFailure("Apple didn't return a sign-in token."));
      }
      return await _repo.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: token,
        nonce: raw,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return const Ok(null);
      return Err(AuthFailure('Apple sign-in failed.', cause: e));
    }
  });

  Future<Result<void>> signInWithGoogle() => _run(() async {
    if (!googleSignInConfigured) {
      return const Err(AuthFailure('Google sign-in is not set up yet.'));
    }
    try {
      final google = GoogleSignIn.instance;
      await google.initialize(
        clientId: _googleIosClientId.isEmpty ? null : _googleIosClientId,
        serverClientId: _googleWebClientId,
      );
      final account = await google.authenticate();
      final token = account.authentication.idToken;
      if (token == null) {
        return const Err(AuthFailure("Google didn't return a sign-in token."));
      }
      return await _repo.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: token,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return const Ok(null);
      return Err(AuthFailure('Google sign-in failed.', cause: e));
    }
  });

  Future<Result<void>> sendPhoneCode(String e164) =>
      _run(() => _repo.sendPhoneCode(e164));

  Future<Result<void>> verifyPhoneCode(String e164, String code) =>
      _run(() => _repo.verifyPhoneCode(e164, code));

  Future<Result<void>> sendEmailCode(String email) =>
      _run(() => _repo.sendEmailCode(email));

  Future<Result<void>> verifyEmailCode(String email, String code) =>
      _run(() => _repo.verifyEmailCode(email, code));

  Future<Result<void>> signInWithPassword(String email, String password) =>
      _run(() => _repo.signInWithPassword(email, password));

  Future<Result<void>> signOut() => _run(_repo.signOut);

  static String _nonce([int length = 32]) {
    const chars =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }
}

/// "(201) 555-0123" → "+12015550123"; null when not a US number.
String? toE164(String input) {
  final digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 10) return '+1$digits';
  if (digits.length == 11 && digits.startsWith('1')) return '+$digits';
  return null;
}
