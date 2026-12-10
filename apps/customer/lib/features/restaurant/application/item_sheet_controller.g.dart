// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'item_sheet_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One sheet per item (and per cart line when editing).

@ProviderFor(ItemSheetController)
final itemSheetControllerProvider = ItemSheetControllerFamily._();

/// One sheet per item (and per cart line when editing).
final class ItemSheetControllerProvider
    extends $NotifierProvider<ItemSheetController, ItemSheetState> {
  /// One sheet per item (and per cart line when editing).
  ItemSheetControllerProvider._({
    required ItemSheetControllerFamily super.from,
    required (MenuItem, {CartLine? editing}) super.argument,
  }) : super(
         retry: null,
         name: r'itemSheetControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$itemSheetControllerHash();

  @override
  String toString() {
    return r'itemSheetControllerProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  ItemSheetController create() => ItemSheetController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ItemSheetState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ItemSheetState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ItemSheetControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$itemSheetControllerHash() =>
    r'0e4586f01566ba27f69bb549fadd70fdc7ece3c6';

/// One sheet per item (and per cart line when editing).

final class ItemSheetControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          ItemSheetController,
          ItemSheetState,
          ItemSheetState,
          ItemSheetState,
          (MenuItem, {CartLine? editing})
        > {
  ItemSheetControllerFamily._()
    : super(
        retry: null,
        name: r'itemSheetControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One sheet per item (and per cart line when editing).

  ItemSheetControllerProvider call(MenuItem item, {CartLine? editing}) =>
      ItemSheetControllerProvider._(
        argument: (item, editing: editing),
        from: this,
      );

  @override
  String toString() => r'itemSheetControllerProvider';
}

/// One sheet per item (and per cart line when editing).

abstract class _$ItemSheetController extends $Notifier<ItemSheetState> {
  late final _$args = ref.$arg as (MenuItem, {CartLine? editing});
  MenuItem get item => _$args.$1;
  CartLine? get editing => _$args.editing;

  ItemSheetState build(MenuItem item, {CartLine? editing});
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ItemSheetState, ItemSheetState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ItemSheetState, ItemSheetState>,
              ItemSheetState,
              Object?,
              Object?
            >;
    return element.handleCreate(
      ref,
      () => build(_$args.$1, editing: _$args.editing),
    );
  }
}
