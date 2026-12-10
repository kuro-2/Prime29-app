import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:prime29_core/src/models/enums.dart';

part 'menu.freezed.dart';
part 'menu.g.dart';

/// A restaurant's full menu tree as the customer app renders it.
@freezed
abstract class Menu with _$Menu {
  const factory({
    required String id,
    required String name,
    @Default(0) int position,
    @Default(<MenuSchedule>[]) List<MenuSchedule> menuSchedules,
    @Default(<MenuCategory>[]) List<MenuCategory> categories,
  }) = _Menu;

  factory fromJson(Map<String, dynamic> json) => _$MenuFromJson(json);
}

@freezed
abstract class MenuSchedule with _$MenuSchedule {
  const factory({
    required int weekday,
    required String starts,
    required String ends,
  }) = _MenuSchedule;

  factory fromJson(Map<String, dynamic> json) => _$MenuScheduleFromJson(json);
}

@freezed
abstract class MenuCategory with _$MenuCategory {
  const factory({
    required String id,
    required String name,
    String? description,
    @Default(0) int position,
    @Default(<MenuItem>[]) List<MenuItem> items,
  }) = _MenuCategory;

  factory fromJson(Map<String, dynamic> json) => _$MenuCategoryFromJson(json);
}

@freezed
abstract class MenuItem with _$MenuItem {
  const factory({
    required String id,
    required String restaurantId,
    required String name,
    required int basePriceCents,
    String? categoryId,
    String? description,
    String? imagePath,
    int? calories,
    int? caloriesMax,
    @Default(<String>[]) List<String> allergens,
    @Default(<String>[]) List<String> dietary,
    @Default(<String>[]) List<String> badges,
    @Default(<FulfillmentMode>[
      FulfillmentMode.delivery,
      FulfillmentMode.pickup,
      FulfillmentMode.curbside,
    ])
    List<FulfillmentMode> modes,
    @Default(0) int position,
    @Default(true) bool active,
    @Default(true) bool allowNotes,
    @Default(<ModifierGroup>[]) List<ModifierGroup> modifierGroups,

    /// Location override (resolved by the repository): price, sold-out.
    int? locationPriceCents,
    DateTime? soldOutUntil,
    @Default(false) bool hidden,
  }) = _MenuItem;

  const new _();

  factory fromJson(Map<String, dynamic> json) => _$MenuItemFromJson(json);

  /// Display price (estimate only — the server prices orders).
  int get priceCents => locationPriceCents ?? basePriceCents;

  bool isSoldOut(DateTime now) =>
      soldOutUntil != null && soldOutUntil!.isAfter(now);

  /// "from $" pricing when a required group has paid options.
  bool get hasVariablePrice => modifierGroups.any(
    (g) => g.required && g.modifiers.any((m) => m.priceCents > 0),
  );
}

@freezed
abstract class ModifierGroup with _$ModifierGroup {
  const factory({
    required String id,
    required String name,
    @Default(ModifierSelection.single) ModifierSelection selection,
    @Default(0) int minSelect,
    int? maxSelect,
    @Default(false) bool required,
    @Default(false) bool allowPlacement,
    @Default(0) int freeQuantity,
    @Default(0) int position,
    @Default(<Modifier>[]) List<Modifier> modifiers,
  }) = _ModifierGroup;

  factory fromJson(Map<String, dynamic> json) => _$ModifierGroupFromJson(json);
}

@freezed
abstract class Modifier with _$Modifier {
  const factory({
    required String id,
    required String name,
    @Default(0) int priceCents,
    int? calories,
    @Default(false) bool isDefault,
    @Default(0) int position,
    @Default(true) bool active,
    DateTime? soldOutUntil,
  }) = _Modifier;

  factory fromJson(Map<String, dynamic> json) => _$ModifierFromJson(json);
}
