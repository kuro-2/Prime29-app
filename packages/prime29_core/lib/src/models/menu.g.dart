// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'menu.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Menu _$MenuFromJson(Map<String, dynamic> json) => _Menu(
  id: json['id'] as String,
  name: json['name'] as String,
  position: (json['position'] as num?)?.toInt() ?? 0,
  menuSchedules:
      (json['menu_schedules'] as List<dynamic>?)
          ?.map((e) => MenuSchedule.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <MenuSchedule>[],
  categories:
      (json['categories'] as List<dynamic>?)
          ?.map((e) => MenuCategory.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <MenuCategory>[],
);

Map<String, dynamic> _$MenuToJson(_Menu instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'position': instance.position,
  'menu_schedules': instance.menuSchedules.map((e) => e.toJson()).toList(),
  'categories': instance.categories.map((e) => e.toJson()).toList(),
};

_MenuSchedule _$MenuScheduleFromJson(Map<String, dynamic> json) =>
    _MenuSchedule(
      weekday: (json['weekday'] as num).toInt(),
      starts: json['starts'] as String,
      ends: json['ends'] as String,
    );

Map<String, dynamic> _$MenuScheduleToJson(_MenuSchedule instance) =>
    <String, dynamic>{
      'weekday': instance.weekday,
      'starts': instance.starts,
      'ends': instance.ends,
    };

_MenuCategory _$MenuCategoryFromJson(Map<String, dynamic> json) =>
    _MenuCategory(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      position: (json['position'] as num?)?.toInt() ?? 0,
      items:
          (json['items'] as List<dynamic>?)
              ?.map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <MenuItem>[],
    );

Map<String, dynamic> _$MenuCategoryToJson(_MenuCategory instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': ?instance.description,
      'position': instance.position,
      'items': instance.items.map((e) => e.toJson()).toList(),
    };

_MenuItem _$MenuItemFromJson(Map<String, dynamic> json) => _MenuItem(
  id: json['id'] as String,
  restaurantId: json['restaurant_id'] as String,
  name: json['name'] as String,
  basePriceCents: (json['base_price_cents'] as num).toInt(),
  categoryId: json['category_id'] as String?,
  description: json['description'] as String?,
  imagePath: json['image_path'] as String?,
  calories: (json['calories'] as num?)?.toInt(),
  caloriesMax: (json['calories_max'] as num?)?.toInt(),
  allergens:
      (json['allergens'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  dietary:
      (json['dietary'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  badges:
      (json['badges'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  modes:
      (json['modes'] as List<dynamic>?)
          ?.map((e) => $enumDecode(_$FulfillmentModeEnumMap, e))
          .toList() ??
      const <FulfillmentMode>[
        FulfillmentMode.delivery,
        FulfillmentMode.pickup,
        FulfillmentMode.curbside,
      ],
  position: (json['position'] as num?)?.toInt() ?? 0,
  active: json['active'] as bool? ?? true,
  allowNotes: json['allow_notes'] as bool? ?? true,
  modifierGroups:
      (json['modifier_groups'] as List<dynamic>?)
          ?.map((e) => ModifierGroup.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ModifierGroup>[],
  locationPriceCents: (json['location_price_cents'] as num?)?.toInt(),
  soldOutUntil: json['sold_out_until'] == null
      ? null
      : DateTime.parse(json['sold_out_until'] as String),
  hidden: json['hidden'] as bool? ?? false,
);

Map<String, dynamic> _$MenuItemToJson(_MenuItem instance) => <String, dynamic>{
  'id': instance.id,
  'restaurant_id': instance.restaurantId,
  'name': instance.name,
  'base_price_cents': instance.basePriceCents,
  'category_id': ?instance.categoryId,
  'description': ?instance.description,
  'image_path': ?instance.imagePath,
  'calories': ?instance.calories,
  'calories_max': ?instance.caloriesMax,
  'allergens': instance.allergens,
  'dietary': instance.dietary,
  'badges': instance.badges,
  'modes': instance.modes.map((e) => _$FulfillmentModeEnumMap[e]!).toList(),
  'position': instance.position,
  'active': instance.active,
  'allow_notes': instance.allowNotes,
  'modifier_groups': instance.modifierGroups.map((e) => e.toJson()).toList(),
  'location_price_cents': ?instance.locationPriceCents,
  'sold_out_until': ?instance.soldOutUntil?.toIso8601String(),
  'hidden': instance.hidden,
};

const _$FulfillmentModeEnumMap = {
  FulfillmentMode.delivery: 'delivery',
  FulfillmentMode.pickup: 'pickup',
  FulfillmentMode.curbside: 'curbside',
};

_ModifierGroup _$ModifierGroupFromJson(Map<String, dynamic> json) =>
    _ModifierGroup(
      id: json['id'] as String,
      name: json['name'] as String,
      selection:
          $enumDecodeNullable(_$ModifierSelectionEnumMap, json['selection']) ??
          ModifierSelection.single,
      minSelect: (json['min_select'] as num?)?.toInt() ?? 0,
      maxSelect: (json['max_select'] as num?)?.toInt(),
      required: json['required'] as bool? ?? false,
      allowPlacement: json['allow_placement'] as bool? ?? false,
      freeQuantity: (json['free_quantity'] as num?)?.toInt() ?? 0,
      position: (json['position'] as num?)?.toInt() ?? 0,
      modifiers:
          (json['modifiers'] as List<dynamic>?)
              ?.map((e) => Modifier.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <Modifier>[],
    );

Map<String, dynamic> _$ModifierGroupToJson(_ModifierGroup instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'selection': _$ModifierSelectionEnumMap[instance.selection]!,
      'min_select': instance.minSelect,
      'max_select': ?instance.maxSelect,
      'required': instance.required,
      'allow_placement': instance.allowPlacement,
      'free_quantity': instance.freeQuantity,
      'position': instance.position,
      'modifiers': instance.modifiers.map((e) => e.toJson()).toList(),
    };

const _$ModifierSelectionEnumMap = {
  ModifierSelection.single: 'single',
  ModifierSelection.multi: 'multi',
};

_Modifier _$ModifierFromJson(Map<String, dynamic> json) => _Modifier(
  id: json['id'] as String,
  name: json['name'] as String,
  priceCents: (json['price_cents'] as num?)?.toInt() ?? 0,
  calories: (json['calories'] as num?)?.toInt(),
  isDefault: json['is_default'] as bool? ?? false,
  position: (json['position'] as num?)?.toInt() ?? 0,
  active: json['active'] as bool? ?? true,
  soldOutUntil: json['sold_out_until'] == null
      ? null
      : DateTime.parse(json['sold_out_until'] as String),
);

Map<String, dynamic> _$ModifierToJson(_Modifier instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'price_cents': instance.priceCents,
  'calories': ?instance.calories,
  'is_default': instance.isDefault,
  'position': instance.position,
  'active': instance.active,
  'sold_out_until': ?instance.soldOutUntil?.toIso8601String(),
};
