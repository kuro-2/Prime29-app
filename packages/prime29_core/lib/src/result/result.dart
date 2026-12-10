/// Why an operation failed, phrased for the UI layer (DESIGN.md → Voice).
sealed class AppFailure implements Exception {
  const new(this.message, {this.cause});

  /// Friendly, human message safe to show as-is.
  final String message;
  final Object? cause;

  @override
  String toString() => 'AppFailure: $message';
}

final class NetworkFailure extends AppFailure {
  const new({super.cause})
    : super("We couldn't connect. Check your connection and try again.");
}

final class AuthFailure extends AppFailure {
  const new(super.message, {super.cause});
}

final class NotFoundFailure extends AppFailure {
  const new([super.message = "We couldn't find that."]);
}

final class PermissionFailure extends AppFailure {
  const new([super.message = "You don't have access to do that."]);
}

final class ValidationFailure extends AppFailure {
  const new(super.message);
}

final class UnknownFailure extends AppFailure {
  const new({super.cause})
    : super('Something went wrong on our side. Please try again.');
}

/// Typed result of a repository call.
sealed class Result<T> {
  const new();

  R when<R>({
    required R Function(T value) ok,
    required R Function(AppFailure failure) err,
  }) => switch (this) {
    Ok<T>(:final value) => ok(value),
    Err<T>(:final failure) => err(failure),
  };

  T? get valueOrNull => switch (this) {
    Ok<T>(:final value) => value,
    Err<T>() => null,
  };

  /// The failure, or null on success.
  AppFailure? get failureOrNull => switch (this) {
    Ok<T>() => null,
    Err<T>(:final failure) => failure,
  };

  bool get isOk => this is Ok<T>;

  /// The value, or throws the [AppFailure] (for providers / AsyncValue).
  T get orThrow => switch (this) {
    Ok<T>(:final value) => value,
    Err<T>(:final failure) => throw failure,
  };
}

final class Ok<T> extends Result<T> {
  const new(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const new(this.failure);
  final AppFailure failure;
}
