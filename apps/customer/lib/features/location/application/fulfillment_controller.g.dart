// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fulfillment_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(Fulfillment)
final fulfillmentProvider = FulfillmentProvider._();

final class FulfillmentProvider
    extends $NotifierProvider<Fulfillment, FulfillmentState> {
  FulfillmentProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fulfillmentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fulfillmentHash();

  @$internal
  @override
  Fulfillment create() => Fulfillment();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FulfillmentState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FulfillmentState>(value),
    );
  }
}

String _$fulfillmentHash() => r'7a13bb3d63717c8d538ae897bbbd720bdf317015';

abstract class _$Fulfillment extends $Notifier<FulfillmentState> {
  FulfillmentState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FulfillmentState, FulfillmentState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FulfillmentState, FulfillmentState>,
              FulfillmentState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
