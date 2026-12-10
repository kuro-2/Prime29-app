// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Sign-in flows (PRD §4.1): Apple, Google, phone OTP, email OTP, and a
/// demo password login outside production. Each returns a [Result].

@ProviderFor(AuthController)
final authControllerProvider = AuthControllerProvider._();

/// Sign-in flows (PRD §4.1): Apple, Google, phone OTP, email OTP, and a
/// demo password login outside production. Each returns a [Result].
final class AuthControllerProvider
    extends $NotifierProvider<AuthController, bool> {
  /// Sign-in flows (PRD §4.1): Apple, Google, phone OTP, email OTP, and a
  /// demo password login outside production. Each returns a [Result].
  AuthControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authControllerHash();

  @$internal
  @override
  AuthController create() => AuthController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$authControllerHash() => r'33016e2fe6f18f04a77cc7d01d621c2044116c9d';

/// Sign-in flows (PRD §4.1): Apple, Google, phone OTP, email OTP, and a
/// demo password login outside production. Each returns a [Result].

abstract class _$AuthController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
