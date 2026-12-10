// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'discovery_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(liveRestaurants)
final liveRestaurantsProvider = LiveRestaurantsProvider._();

final class LiveRestaurantsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Restaurant>>,
          List<Restaurant>,
          FutureOr<List<Restaurant>>
        >
    with $FutureModifier<List<Restaurant>>, $FutureProvider<List<Restaurant>> {
  LiveRestaurantsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'liveRestaurantsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$liveRestaurantsHash();

  @$internal
  @override
  $FutureProviderElement<List<Restaurant>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Restaurant>> create(Ref ref) {
    return liveRestaurants(ref);
  }
}

String _$liveRestaurantsHash() => r'9bc08cb4e83fc5ec0220ab9744ceb535de9f6aa9';

@ProviderFor(activeOffers)
final activeOffersProvider = ActiveOffersProvider._();

final class ActiveOffersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Offer>>,
          List<Offer>,
          FutureOr<List<Offer>>
        >
    with $FutureModifier<List<Offer>>, $FutureProvider<List<Offer>> {
  ActiveOffersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeOffersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeOffersHash();

  @$internal
  @override
  $FutureProviderElement<List<Offer>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Offer>> create(Ref ref) {
    return activeOffers(ref);
  }
}

String _$activeOffersHash() => r'2ec771203980f4ef010236c5f0a96d4274c29bf0';

/// Restaurants serving the current address in the current mode, open first.

@ProviderFor(nearby)
final nearbyProvider = NearbyProvider._();

/// Restaurants serving the current address in the current mode, open first.

final class NearbyProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RestaurantListing>>,
          List<RestaurantListing>,
          FutureOr<List<RestaurantListing>>
        >
    with
        $FutureModifier<List<RestaurantListing>>,
        $FutureProvider<List<RestaurantListing>> {
  /// Restaurants serving the current address in the current mode, open first.
  NearbyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nearbyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nearbyHash();

  @$internal
  @override
  $FutureProviderElement<List<RestaurantListing>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RestaurantListing>> create(Ref ref) {
    return nearby(ref);
  }
}

String _$nearbyHash() => r'32674245bc60fa5edc99d680612ece3809d373c2';

@ProviderFor(HomeSortChoice)
final homeSortChoiceProvider = HomeSortChoiceProvider._();

final class HomeSortChoiceProvider
    extends $NotifierProvider<HomeSortChoice, HomeSort> {
  HomeSortChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeSortChoiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeSortChoiceHash();

  @$internal
  @override
  HomeSortChoice create() => HomeSortChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeSort value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeSort>(value),
    );
  }
}

String _$homeSortChoiceHash() => r'4dcbca1dda647def76d0aaed52b17246317f6ab0';

abstract class _$HomeSortChoice extends $Notifier<HomeSort> {
  HomeSort build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HomeSort, HomeSort>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HomeSort, HomeSort>,
              HomeSort,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Customer's saved addresses (empty for guests).

@ProviderFor(savedAddresses)
final savedAddressesProvider = SavedAddressesProvider._();

/// Customer's saved addresses (empty for guests).

final class SavedAddressesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Address>>,
          List<Address>,
          FutureOr<List<Address>>
        >
    with $FutureModifier<List<Address>>, $FutureProvider<List<Address>> {
  /// Customer's saved addresses (empty for guests).
  SavedAddressesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedAddressesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedAddressesHash();

  @$internal
  @override
  $FutureProviderElement<List<Address>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Address>> create(Ref ref) {
    return savedAddresses(ref);
  }
}

String _$savedAddressesHash() => r'494e19fb430eb4b58da661d0db72aae94eec8c55';
