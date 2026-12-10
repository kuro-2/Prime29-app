import 'dart:async';
import 'dart:io' show SocketException;

import 'package:prime29_core/prime29_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Maps backend exceptions to friendly [AppFailure]s.
AppFailure mapFailure(Object error) => switch (error) {
  final AppFailure f => f,
  SocketException() || TimeoutException() => NetworkFailure(cause: error),
  AuthException(:final message) => AuthFailure(
    _authMessage(message),
    cause: error,
  ),
  PostgrestException(:final code) when code == '42501' =>
    const PermissionFailure(),
  PostgrestException(:final code) when code == 'PGRST116' =>
    const NotFoundFailure(),
  PostgrestException(:final code) when code == '23505' =>
    const ValidationFailure(alreadyExistsMessage),
  PostgrestException(:final code, :final message) when code == '22023' =>
    ValidationFailure(message),
  _ => UnknownFailure(cause: error),
};

String _authMessage(String raw) {
  final m = raw.toLowerCase();
  if (m.contains('invalid login') || m.contains('invalid credentials')) {
    return "That email and password don't match. Try again.";
  }
  if (m.contains('otp') || m.contains('token has expired')) {
    return 'That code has expired or is wrong. Send a new one.';
  }
  if (m.contains('rate limit')) {
    return 'Too many tries. Wait a minute and try again.';
  }
  return "We couldn't sign you in. Please try again.";
}

/// Runs [body] and wraps the outcome in a [Result].
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Ok(await body());
  } on Object catch (e) {
    return Err(mapFailure(e));
  }
}

/// Shown for unique-constraint conflicts (Postgres 23505).
const alreadyExistsMessage = 'That already exists. Try a different name.';
