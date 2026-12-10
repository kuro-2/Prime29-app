// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The one-restaurant cart (PRD §4.5): persisted locally and, when signed
/// in, synced to `carts` (debounced). Prices are estimates only.

@ProviderFor(CartController)
final cartControllerProvider = CartControllerProvider._();

/// The one-restaurant cart (PRD §4.5): persisted locally and, when signed
/// in, synced to `carts` (debounced). Prices are estimates only.
final class CartControllerProvider
    extends $NotifierProvider<CartController, Cart?> {
  /// The one-restaurant cart (PRD §4.5): persisted locally and, when signed
  /// in, synced to `carts` (debounced). Prices are estimates only.
  CartControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cartControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cartControllerHash();

  @$internal
  @override
  CartController create() => CartController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Cart? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Cart?>(value),
    );
  }
}

String _$cartControllerHash() => r'e29d4891f44f01ed0030d53232e3b2078e66d5ba';

/// The one-restaurant cart (PRD §4.5): persisted locally and, when signed
/// in, synced to `carts` (debounced). Prices are estimates only.

abstract class _$CartController extends $Notifier<Cart?> {
  Cart? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Cart?, Cart?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Cart?, Cart?>,
              Cart?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
