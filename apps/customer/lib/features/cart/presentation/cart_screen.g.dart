// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_screen.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Restaurant page data for the cart's restaurant (for edit, upsells, fees).

@ProviderFor(cartPage)
final cartPageProvider = CartPageProvider._();

/// Restaurant page data for the cart's restaurant (for edit, upsells, fees).

final class CartPageProvider
    extends
        $FunctionalProvider<
          AsyncValue<RestaurantPageData?>,
          RestaurantPageData?,
          FutureOr<RestaurantPageData?>
        >
    with
        $FutureModifier<RestaurantPageData?>,
        $FutureProvider<RestaurantPageData?> {
  /// Restaurant page data for the cart's restaurant (for edit, upsells, fees).
  CartPageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cartPageProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cartPageHash();

  @$internal
  @override
  $FutureProviderElement<RestaurantPageData?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RestaurantPageData?> create(Ref ref) {
    return cartPage(ref);
  }
}

String _$cartPageHash() => r'41728b64d42c8c1e9407e68319441667e7ae2ae6';
