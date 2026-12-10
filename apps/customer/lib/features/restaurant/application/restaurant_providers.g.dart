// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'restaurant_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(restaurantBySlug)
final restaurantBySlugProvider = RestaurantBySlugFamily._();

final class RestaurantBySlugProvider
    extends
        $FunctionalProvider<
          AsyncValue<Restaurant>,
          Restaurant,
          FutureOr<Restaurant>
        >
    with $FutureModifier<Restaurant>, $FutureProvider<Restaurant> {
  RestaurantBySlugProvider._({
    required RestaurantBySlugFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'restaurantBySlugProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$restaurantBySlugHash();

  @override
  String toString() {
    return r'restaurantBySlugProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Restaurant> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Restaurant> create(Ref ref) {
    final argument = this.argument as String;
    return restaurantBySlug(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RestaurantBySlugProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$restaurantBySlugHash() => r'd8522088ba0179fb93877dbc575bfae59894b307';

final class RestaurantBySlugFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Restaurant>, String> {
  RestaurantBySlugFamily._()
    : super(
        retry: null,
        name: r'restaurantBySlugProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  RestaurantBySlugProvider call(String slug) =>
      RestaurantBySlugProvider._(argument: slug, from: this);

  @override
  String toString() => r'restaurantBySlugProvider';
}

@ProviderFor(restaurantPage)
final restaurantPageProvider = RestaurantPageFamily._();

final class RestaurantPageProvider
    extends
        $FunctionalProvider<
          AsyncValue<RestaurantPageData>,
          RestaurantPageData,
          FutureOr<RestaurantPageData>
        >
    with
        $FutureModifier<RestaurantPageData>,
        $FutureProvider<RestaurantPageData> {
  RestaurantPageProvider._({
    required RestaurantPageFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'restaurantPageProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$restaurantPageHash();

  @override
  String toString() {
    return r'restaurantPageProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<RestaurantPageData> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RestaurantPageData> create(Ref ref) {
    final argument = this.argument as String;
    return restaurantPage(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RestaurantPageProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$restaurantPageHash() => r'4229d256cced52e0c164dd756072033a6aea0845';

final class RestaurantPageFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<RestaurantPageData>, String> {
  RestaurantPageFamily._()
    : super(
        retry: null,
        name: r'restaurantPageProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  RestaurantPageProvider call(String slug) =>
      RestaurantPageProvider._(argument: slug, from: this);

  @override
  String toString() => r'restaurantPageProvider';
}
