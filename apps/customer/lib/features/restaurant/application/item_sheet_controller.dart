import 'package:customer/app/providers.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'item_sheet_controller.g.dart';

/// State of the item sheet: configuration, quantity, note.
class ItemSheetState {
  const new({
    required this.config,
    this.quantity = 1,
    this.notes = '',
    this.attempted = false,
  });

  final ItemConfig config;
  final int quantity;
  final String notes;

  /// True after the guest tapped "Add" with required groups missing, so the
  /// helpers turn chili.
  final bool attempted;

  int get totalEstimateCents => config.estimateFor(quantity);

  ItemSheetState copyWith({
    ItemConfig? config,
    int? quantity,
    String? notes,
    bool? attempted,
  }) => ItemSheetState(
    config: config ?? this.config,
    quantity: quantity ?? this.quantity,
    notes: notes ?? this.notes,
    attempted: attempted ?? this.attempted,
  );
}

/// One sheet per item (and per cart line when editing).
@riverpod
class ItemSheetController extends _$ItemSheetController {
  @override
  ItemSheetState build(MenuItem item, {CartLine? editing}) {
    final now = ref.read(clockProvider)();
    if (editing == null) {
      return ItemSheetState(config: ItemConfig.withDefaults(item, now: now));
    }
    // Rebuild the selections of the line being edited.
    final selections = <String, List<Selection>>{};
    for (final m in editing.modifiers) {
      (selections[m.groupId] ??= []).add(
        Selection(m.modifierId, placement: m.placement),
      );
    }
    return ItemSheetState(
      config: ItemConfig(item, selections),
      quantity: editing.quantity,
      notes: editing.notes ?? '',
    );
  }

  void toggle(ModifierGroup group, String modifierId) =>
      state = state.copyWith(config: state.config.toggle(group, modifierId));

  void place(String groupId, String modifierId, ToppingPlacement placement) =>
      state = state.copyWith(
        config: state.config.setPlacement(groupId, modifierId, placement),
      );

  void setQuantity(int quantity) =>
      state = state.copyWith(quantity: quantity.clamp(1, 99));

  void setNotes(String notes) => state = state.copyWith(notes: notes);

  /// Returns the first unmet group id (and marks the attempt), or null when
  /// the item can be added.
  String? validate() {
    final issues = state.config.issues;
    if (issues.isEmpty) return null;
    state = state.copyWith(attempted: true);
    return issues.first.groupId;
  }

  /// The cart line to add (call after [validate] returns null).
  CartLine toLine(String lineId) => lineFromConfig(
    state.config,
    lineId: lineId,
    quantity: state.quantity,
    notes: state.config.item.allowNotes ? state.notes : null,
  );
}
