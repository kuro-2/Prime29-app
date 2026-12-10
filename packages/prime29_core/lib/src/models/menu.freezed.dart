// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'menu.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Menu {

 String get id; String get name; int get position; List<MenuSchedule> get menuSchedules; List<MenuCategory> get categories;
/// Create a copy of Menu
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MenuCopyWith<Menu> get copyWith => _$MenuCopyWithImpl<Menu>(this as Menu, _$identity);

  /// Serializes this Menu to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Menu;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Menu&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.position, _this.position) || other.position == _this.position)&&const DeepCollectionEquality().equals(other.menuSchedules, _this.menuSchedules)&&const DeepCollectionEquality().equals(other.categories, _this.categories));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Menu;
  return Object.hash(runtimeType,_this.id,_this.name,_this.position,const DeepCollectionEquality().hash(_this.menuSchedules),const DeepCollectionEquality().hash(_this.categories));
}

@override
String toString() {
  final _this = this as Menu;
  return 'Menu(id: ${_this.id}, name: ${_this.name}, position: ${_this.position}, menuSchedules: ${_this.menuSchedules}, categories: ${_this.categories})';
}


}

/// @nodoc
abstract mixin class $MenuCopyWith<$Res>  {
  factory $MenuCopyWith(Menu value, $Res Function(Menu) _then) = _$MenuCopyWithImpl;
@useResult
$Res call({
 String id, String name, int position, List<MenuSchedule> menuSchedules, List<MenuCategory> categories
});




}
/// @nodoc
class _$MenuCopyWithImpl<$Res>
    implements $MenuCopyWith<$Res> {
  _$MenuCopyWithImpl(this._self, this._then);

  final Menu _self;
  final $Res Function(Menu) _then;

/// Create a copy of Menu
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? position = null,Object? menuSchedules = null,Object? categories = null,}) {
  return _then(Menu(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,menuSchedules: null == menuSchedules ? _self.menuSchedules : menuSchedules // ignore: cast_nullable_to_non_nullable
as List<MenuSchedule>,categories: null == categories ? _self.categories : categories // ignore: cast_nullable_to_non_nullable
as List<MenuCategory>,
  ));
}

}


/// Adds pattern-matching-related methods to [Menu].
extension MenuPatterns on Menu {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Menu value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Menu() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Menu value)  $default,){
final _that = this;
switch (_that) {
case _Menu():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Menu value)?  $default,){
final _that = this;
switch (_that) {
case _Menu() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int position,  List<MenuSchedule> menuSchedules,  List<MenuCategory> categories)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Menu() when $default != null:
return $default(_that.id,_that.name,_that.position,_that.menuSchedules,_that.categories);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int position,  List<MenuSchedule> menuSchedules,  List<MenuCategory> categories)  $default,) {final _that = this;
switch (_that) {
case _Menu():
return $default(_that.id,_that.name,_that.position,_that.menuSchedules,_that.categories);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int position,  List<MenuSchedule> menuSchedules,  List<MenuCategory> categories)?  $default,) {final _that = this;
switch (_that) {
case _Menu() when $default != null:
return $default(_that.id,_that.name,_that.position,_that.menuSchedules,_that.categories);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Menu implements Menu {
  const _Menu({required this.id, required this.name, this.position = 0,  List<MenuSchedule> menuSchedules = const <MenuSchedule>[],  List<MenuCategory> categories = const <MenuCategory>[]}): _menuSchedules = menuSchedules,_categories = categories;
  factory _Menu.fromJson(Map<String, dynamic> json) => _$MenuFromJson(json);

@override final  String id;
@override final  String name;
@override@JsonKey() final  int position;
 final  List<MenuSchedule> _menuSchedules;
@override@JsonKey() List<MenuSchedule> get menuSchedules {
  if (_menuSchedules is EqualUnmodifiableListView) return _menuSchedules;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_menuSchedules);
}

 final  List<MenuCategory> _categories;
@override@JsonKey() List<MenuCategory> get categories {
  if (_categories is EqualUnmodifiableListView) return _categories;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_categories);
}


/// Create a copy of Menu
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MenuCopyWith<_Menu> get copyWith => __$MenuCopyWithImpl<_Menu>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MenuToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Menu&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.position, position) || other.position == position)&&const DeepCollectionEquality().equals(other.menuSchedules, _menuSchedules)&&const DeepCollectionEquality().equals(other.categories, _categories));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,position,const DeepCollectionEquality().hash(_menuSchedules),const DeepCollectionEquality().hash(_categories));
}

@override
String toString() {
    return 'Menu(id: $id, name: $name, position: $position, menuSchedules: $menuSchedules, categories: $categories)';
}


}

/// @nodoc
abstract mixin class _$MenuCopyWith<$Res> implements $MenuCopyWith<$Res> {
  factory _$MenuCopyWith(_Menu value, $Res Function(_Menu) _then) = __$MenuCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int position, List<MenuSchedule> menuSchedules, List<MenuCategory> categories
});




}
/// @nodoc
class __$MenuCopyWithImpl<$Res>
    implements _$MenuCopyWith<$Res> {
  __$MenuCopyWithImpl(this._self, this._then);

  final _Menu _self;
  final $Res Function(_Menu) _then;

/// Create a copy of Menu
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? position = null,Object? menuSchedules = null,Object? categories = null,}) {
  return _then(_Menu(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,menuSchedules: null == menuSchedules ? _self._menuSchedules : menuSchedules // ignore: cast_nullable_to_non_nullable
as List<MenuSchedule>,categories: null == categories ? _self._categories : categories // ignore: cast_nullable_to_non_nullable
as List<MenuCategory>,
  ));
}


}


/// @nodoc
mixin _$MenuSchedule {

 int get weekday; String get starts; String get ends;
/// Create a copy of MenuSchedule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MenuScheduleCopyWith<MenuSchedule> get copyWith => _$MenuScheduleCopyWithImpl<MenuSchedule>(this as MenuSchedule, _$identity);

  /// Serializes this MenuSchedule to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as MenuSchedule;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MenuSchedule&&(identical(other.weekday, _this.weekday) || other.weekday == _this.weekday)&&(identical(other.starts, _this.starts) || other.starts == _this.starts)&&(identical(other.ends, _this.ends) || other.ends == _this.ends));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MenuSchedule;
  return Object.hash(runtimeType,_this.weekday,_this.starts,_this.ends);
}

@override
String toString() {
  final _this = this as MenuSchedule;
  return 'MenuSchedule(weekday: ${_this.weekday}, starts: ${_this.starts}, ends: ${_this.ends})';
}


}

/// @nodoc
abstract mixin class $MenuScheduleCopyWith<$Res>  {
  factory $MenuScheduleCopyWith(MenuSchedule value, $Res Function(MenuSchedule) _then) = _$MenuScheduleCopyWithImpl;
@useResult
$Res call({
 int weekday, String starts, String ends
});




}
/// @nodoc
class _$MenuScheduleCopyWithImpl<$Res>
    implements $MenuScheduleCopyWith<$Res> {
  _$MenuScheduleCopyWithImpl(this._self, this._then);

  final MenuSchedule _self;
  final $Res Function(MenuSchedule) _then;

/// Create a copy of MenuSchedule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? weekday = null,Object? starts = null,Object? ends = null,}) {
  return _then(MenuSchedule(
weekday: null == weekday ? _self.weekday : weekday // ignore: cast_nullable_to_non_nullable
as int,starts: null == starts ? _self.starts : starts // ignore: cast_nullable_to_non_nullable
as String,ends: null == ends ? _self.ends : ends // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [MenuSchedule].
extension MenuSchedulePatterns on MenuSchedule {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MenuSchedule value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MenuSchedule() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MenuSchedule value)  $default,){
final _that = this;
switch (_that) {
case _MenuSchedule():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MenuSchedule value)?  $default,){
final _that = this;
switch (_that) {
case _MenuSchedule() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int weekday,  String starts,  String ends)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MenuSchedule() when $default != null:
return $default(_that.weekday,_that.starts,_that.ends);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int weekday,  String starts,  String ends)  $default,) {final _that = this;
switch (_that) {
case _MenuSchedule():
return $default(_that.weekday,_that.starts,_that.ends);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int weekday,  String starts,  String ends)?  $default,) {final _that = this;
switch (_that) {
case _MenuSchedule() when $default != null:
return $default(_that.weekday,_that.starts,_that.ends);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MenuSchedule implements MenuSchedule {
  const _MenuSchedule({required this.weekday, required this.starts, required this.ends});
  factory _MenuSchedule.fromJson(Map<String, dynamic> json) => _$MenuScheduleFromJson(json);

@override final  int weekday;
@override final  String starts;
@override final  String ends;

/// Create a copy of MenuSchedule
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MenuScheduleCopyWith<_MenuSchedule> get copyWith => __$MenuScheduleCopyWithImpl<_MenuSchedule>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MenuScheduleToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MenuSchedule&&(identical(other.weekday, weekday) || other.weekday == weekday)&&(identical(other.starts, starts) || other.starts == starts)&&(identical(other.ends, ends) || other.ends == ends));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,weekday,starts,ends);
}

@override
String toString() {
    return 'MenuSchedule(weekday: $weekday, starts: $starts, ends: $ends)';
}


}

/// @nodoc
abstract mixin class _$MenuScheduleCopyWith<$Res> implements $MenuScheduleCopyWith<$Res> {
  factory _$MenuScheduleCopyWith(_MenuSchedule value, $Res Function(_MenuSchedule) _then) = __$MenuScheduleCopyWithImpl;
@override @useResult
$Res call({
 int weekday, String starts, String ends
});




}
/// @nodoc
class __$MenuScheduleCopyWithImpl<$Res>
    implements _$MenuScheduleCopyWith<$Res> {
  __$MenuScheduleCopyWithImpl(this._self, this._then);

  final _MenuSchedule _self;
  final $Res Function(_MenuSchedule) _then;

/// Create a copy of MenuSchedule
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? weekday = null,Object? starts = null,Object? ends = null,}) {
  return _then(_MenuSchedule(
weekday: null == weekday ? _self.weekday : weekday // ignore: cast_nullable_to_non_nullable
as int,starts: null == starts ? _self.starts : starts // ignore: cast_nullable_to_non_nullable
as String,ends: null == ends ? _self.ends : ends // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MenuCategory {

 String get id; String get name; String? get description; int get position; List<MenuItem> get items;
/// Create a copy of MenuCategory
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MenuCategoryCopyWith<MenuCategory> get copyWith => _$MenuCategoryCopyWithImpl<MenuCategory>(this as MenuCategory, _$identity);

  /// Serializes this MenuCategory to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as MenuCategory;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MenuCategory&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.position, _this.position) || other.position == _this.position)&&const DeepCollectionEquality().equals(other.items, _this.items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MenuCategory;
  return Object.hash(runtimeType,_this.id,_this.name,_this.description,_this.position,const DeepCollectionEquality().hash(_this.items));
}

@override
String toString() {
  final _this = this as MenuCategory;
  return 'MenuCategory(id: ${_this.id}, name: ${_this.name}, description: ${_this.description}, position: ${_this.position}, items: ${_this.items})';
}


}

/// @nodoc
abstract mixin class $MenuCategoryCopyWith<$Res>  {
  factory $MenuCategoryCopyWith(MenuCategory value, $Res Function(MenuCategory) _then) = _$MenuCategoryCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? description, int position, List<MenuItem> items
});




}
/// @nodoc
class _$MenuCategoryCopyWithImpl<$Res>
    implements $MenuCategoryCopyWith<$Res> {
  _$MenuCategoryCopyWithImpl(this._self, this._then);

  final MenuCategory _self;
  final $Res Function(MenuCategory) _then;

/// Create a copy of MenuCategory
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? position = null,Object? items = null,}) {
  return _then(MenuCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<MenuItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [MenuCategory].
extension MenuCategoryPatterns on MenuCategory {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MenuCategory value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MenuCategory() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MenuCategory value)  $default,){
final _that = this;
switch (_that) {
case _MenuCategory():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MenuCategory value)?  $default,){
final _that = this;
switch (_that) {
case _MenuCategory() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? description,  int position,  List<MenuItem> items)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MenuCategory() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.position,_that.items);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? description,  int position,  List<MenuItem> items)  $default,) {final _that = this;
switch (_that) {
case _MenuCategory():
return $default(_that.id,_that.name,_that.description,_that.position,_that.items);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? description,  int position,  List<MenuItem> items)?  $default,) {final _that = this;
switch (_that) {
case _MenuCategory() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.position,_that.items);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MenuCategory implements MenuCategory {
  const _MenuCategory({required this.id, required this.name, this.description, this.position = 0,  List<MenuItem> items = const <MenuItem>[]}): _items = items;
  factory _MenuCategory.fromJson(Map<String, dynamic> json) => _$MenuCategoryFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? description;
@override@JsonKey() final  int position;
 final  List<MenuItem> _items;
@override@JsonKey() List<MenuItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


/// Create a copy of MenuCategory
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MenuCategoryCopyWith<_MenuCategory> get copyWith => __$MenuCategoryCopyWithImpl<_MenuCategory>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MenuCategoryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MenuCategory&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.position, position) || other.position == position)&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,description,position,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'MenuCategory(id: $id, name: $name, description: $description, position: $position, items: $items)';
}


}

/// @nodoc
abstract mixin class _$MenuCategoryCopyWith<$Res> implements $MenuCategoryCopyWith<$Res> {
  factory _$MenuCategoryCopyWith(_MenuCategory value, $Res Function(_MenuCategory) _then) = __$MenuCategoryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? description, int position, List<MenuItem> items
});




}
/// @nodoc
class __$MenuCategoryCopyWithImpl<$Res>
    implements _$MenuCategoryCopyWith<$Res> {
  __$MenuCategoryCopyWithImpl(this._self, this._then);

  final _MenuCategory _self;
  final $Res Function(_MenuCategory) _then;

/// Create a copy of MenuCategory
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? position = null,Object? items = null,}) {
  return _then(_MenuCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<MenuItem>,
  ));
}


}


/// @nodoc
mixin _$MenuItem {

 String get id; String get restaurantId; String get name; int get basePriceCents; String? get categoryId; String? get description; String? get imagePath; int? get calories; int? get caloriesMax; List<String> get allergens; List<String> get dietary; List<String> get badges; List<FulfillmentMode> get modes; int get position; bool get active; bool get allowNotes; List<ModifierGroup> get modifierGroups;/// Location override (resolved by the repository): price, sold-out.
 int? get locationPriceCents; DateTime? get soldOutUntil; bool get hidden;
/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MenuItemCopyWith<MenuItem> get copyWith => _$MenuItemCopyWithImpl<MenuItem>(this as MenuItem, _$identity);

  /// Serializes this MenuItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as MenuItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MenuItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.restaurantId, _this.restaurantId) || other.restaurantId == _this.restaurantId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.basePriceCents, _this.basePriceCents) || other.basePriceCents == _this.basePriceCents)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.imagePath, _this.imagePath) || other.imagePath == _this.imagePath)&&(identical(other.calories, _this.calories) || other.calories == _this.calories)&&(identical(other.caloriesMax, _this.caloriesMax) || other.caloriesMax == _this.caloriesMax)&&const DeepCollectionEquality().equals(other.allergens, _this.allergens)&&const DeepCollectionEquality().equals(other.dietary, _this.dietary)&&const DeepCollectionEquality().equals(other.badges, _this.badges)&&const DeepCollectionEquality().equals(other.modes, _this.modes)&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.active, _this.active) || other.active == _this.active)&&(identical(other.allowNotes, _this.allowNotes) || other.allowNotes == _this.allowNotes)&&const DeepCollectionEquality().equals(other.modifierGroups, _this.modifierGroups)&&(identical(other.locationPriceCents, _this.locationPriceCents) || other.locationPriceCents == _this.locationPriceCents)&&(identical(other.soldOutUntil, _this.soldOutUntil) || other.soldOutUntil == _this.soldOutUntil)&&(identical(other.hidden, _this.hidden) || other.hidden == _this.hidden));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MenuItem;
  return Object.hashAll([runtimeType,_this.id,_this.restaurantId,_this.name,_this.basePriceCents,_this.categoryId,_this.description,_this.imagePath,_this.calories,_this.caloriesMax,const DeepCollectionEquality().hash(_this.allergens),const DeepCollectionEquality().hash(_this.dietary),const DeepCollectionEquality().hash(_this.badges),const DeepCollectionEquality().hash(_this.modes),_this.position,_this.active,_this.allowNotes,const DeepCollectionEquality().hash(_this.modifierGroups),_this.locationPriceCents,_this.soldOutUntil,_this.hidden]);
}

@override
String toString() {
  final _this = this as MenuItem;
  return 'MenuItem(id: ${_this.id}, restaurantId: ${_this.restaurantId}, name: ${_this.name}, basePriceCents: ${_this.basePriceCents}, categoryId: ${_this.categoryId}, description: ${_this.description}, imagePath: ${_this.imagePath}, calories: ${_this.calories}, caloriesMax: ${_this.caloriesMax}, allergens: ${_this.allergens}, dietary: ${_this.dietary}, badges: ${_this.badges}, modes: ${_this.modes}, position: ${_this.position}, active: ${_this.active}, allowNotes: ${_this.allowNotes}, modifierGroups: ${_this.modifierGroups}, locationPriceCents: ${_this.locationPriceCents}, soldOutUntil: ${_this.soldOutUntil}, hidden: ${_this.hidden})';
}


}

/// @nodoc
abstract mixin class $MenuItemCopyWith<$Res>  {
  factory $MenuItemCopyWith(MenuItem value, $Res Function(MenuItem) _then) = _$MenuItemCopyWithImpl;
@useResult
$Res call({
 String id, String restaurantId, String name, int basePriceCents, String? categoryId, String? description, String? imagePath, int? calories, int? caloriesMax, List<String> allergens, List<String> dietary, List<String> badges, List<FulfillmentMode> modes, int position, bool active, bool allowNotes, List<ModifierGroup> modifierGroups, int? locationPriceCents, DateTime? soldOutUntil, bool hidden
});




}
/// @nodoc
class _$MenuItemCopyWithImpl<$Res>
    implements $MenuItemCopyWith<$Res> {
  _$MenuItemCopyWithImpl(this._self, this._then);

  final MenuItem _self;
  final $Res Function(MenuItem) _then;

/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? restaurantId = null,Object? name = null,Object? basePriceCents = null,Object? categoryId = freezed,Object? description = freezed,Object? imagePath = freezed,Object? calories = freezed,Object? caloriesMax = freezed,Object? allergens = null,Object? dietary = null,Object? badges = null,Object? modes = null,Object? position = null,Object? active = null,Object? allowNotes = null,Object? modifierGroups = null,Object? locationPriceCents = freezed,Object? soldOutUntil = freezed,Object? hidden = null,}) {
  return _then(MenuItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,restaurantId: null == restaurantId ? _self.restaurantId : restaurantId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,basePriceCents: null == basePriceCents ? _self.basePriceCents : basePriceCents // ignore: cast_nullable_to_non_nullable
as int,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,imagePath: freezed == imagePath ? _self.imagePath : imagePath // ignore: cast_nullable_to_non_nullable
as String?,calories: freezed == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as int?,caloriesMax: freezed == caloriesMax ? _self.caloriesMax : caloriesMax // ignore: cast_nullable_to_non_nullable
as int?,allergens: null == allergens ? _self.allergens : allergens // ignore: cast_nullable_to_non_nullable
as List<String>,dietary: null == dietary ? _self.dietary : dietary // ignore: cast_nullable_to_non_nullable
as List<String>,badges: null == badges ? _self.badges : badges // ignore: cast_nullable_to_non_nullable
as List<String>,modes: null == modes ? _self.modes : modes // ignore: cast_nullable_to_non_nullable
as List<FulfillmentMode>,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,allowNotes: null == allowNotes ? _self.allowNotes : allowNotes // ignore: cast_nullable_to_non_nullable
as bool,modifierGroups: null == modifierGroups ? _self.modifierGroups : modifierGroups // ignore: cast_nullable_to_non_nullable
as List<ModifierGroup>,locationPriceCents: freezed == locationPriceCents ? _self.locationPriceCents : locationPriceCents // ignore: cast_nullable_to_non_nullable
as int?,soldOutUntil: freezed == soldOutUntil ? _self.soldOutUntil : soldOutUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,hidden: null == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [MenuItem].
extension MenuItemPatterns on MenuItem {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MenuItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MenuItem value)  $default,){
final _that = this;
switch (_that) {
case _MenuItem():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MenuItem value)?  $default,){
final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String restaurantId,  String name,  int basePriceCents,  String? categoryId,  String? description,  String? imagePath,  int? calories,  int? caloriesMax,  List<String> allergens,  List<String> dietary,  List<String> badges,  List<FulfillmentMode> modes,  int position,  bool active,  bool allowNotes,  List<ModifierGroup> modifierGroups,  int? locationPriceCents,  DateTime? soldOutUntil,  bool hidden)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
return $default(_that.id,_that.restaurantId,_that.name,_that.basePriceCents,_that.categoryId,_that.description,_that.imagePath,_that.calories,_that.caloriesMax,_that.allergens,_that.dietary,_that.badges,_that.modes,_that.position,_that.active,_that.allowNotes,_that.modifierGroups,_that.locationPriceCents,_that.soldOutUntil,_that.hidden);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String restaurantId,  String name,  int basePriceCents,  String? categoryId,  String? description,  String? imagePath,  int? calories,  int? caloriesMax,  List<String> allergens,  List<String> dietary,  List<String> badges,  List<FulfillmentMode> modes,  int position,  bool active,  bool allowNotes,  List<ModifierGroup> modifierGroups,  int? locationPriceCents,  DateTime? soldOutUntil,  bool hidden)  $default,) {final _that = this;
switch (_that) {
case _MenuItem():
return $default(_that.id,_that.restaurantId,_that.name,_that.basePriceCents,_that.categoryId,_that.description,_that.imagePath,_that.calories,_that.caloriesMax,_that.allergens,_that.dietary,_that.badges,_that.modes,_that.position,_that.active,_that.allowNotes,_that.modifierGroups,_that.locationPriceCents,_that.soldOutUntil,_that.hidden);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String restaurantId,  String name,  int basePriceCents,  String? categoryId,  String? description,  String? imagePath,  int? calories,  int? caloriesMax,  List<String> allergens,  List<String> dietary,  List<String> badges,  List<FulfillmentMode> modes,  int position,  bool active,  bool allowNotes,  List<ModifierGroup> modifierGroups,  int? locationPriceCents,  DateTime? soldOutUntil,  bool hidden)?  $default,) {final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
return $default(_that.id,_that.restaurantId,_that.name,_that.basePriceCents,_that.categoryId,_that.description,_that.imagePath,_that.calories,_that.caloriesMax,_that.allergens,_that.dietary,_that.badges,_that.modes,_that.position,_that.active,_that.allowNotes,_that.modifierGroups,_that.locationPriceCents,_that.soldOutUntil,_that.hidden);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MenuItem extends MenuItem {
  const _MenuItem({required this.id, required this.restaurantId, required this.name, required this.basePriceCents, this.categoryId, this.description, this.imagePath, this.calories, this.caloriesMax,  List<String> allergens = const <String>[],  List<String> dietary = const <String>[],  List<String> badges = const <String>[],  List<FulfillmentMode> modes = const <FulfillmentMode>[FulfillmentMode.delivery, FulfillmentMode.pickup, FulfillmentMode.curbside], this.position = 0, this.active = true, this.allowNotes = true,  List<ModifierGroup> modifierGroups = const <ModifierGroup>[], this.locationPriceCents, this.soldOutUntil, this.hidden = false}): _allergens = allergens,_dietary = dietary,_badges = badges,_modes = modes,_modifierGroups = modifierGroups,super._();
  factory _MenuItem.fromJson(Map<String, dynamic> json) => _$MenuItemFromJson(json);

@override final  String id;
@override final  String restaurantId;
@override final  String name;
@override final  int basePriceCents;
@override final  String? categoryId;
@override final  String? description;
@override final  String? imagePath;
@override final  int? calories;
@override final  int? caloriesMax;
 final  List<String> _allergens;
@override@JsonKey() List<String> get allergens {
  if (_allergens is EqualUnmodifiableListView) return _allergens;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allergens);
}

 final  List<String> _dietary;
@override@JsonKey() List<String> get dietary {
  if (_dietary is EqualUnmodifiableListView) return _dietary;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_dietary);
}

 final  List<String> _badges;
@override@JsonKey() List<String> get badges {
  if (_badges is EqualUnmodifiableListView) return _badges;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_badges);
}

 final  List<FulfillmentMode> _modes;
@override@JsonKey() List<FulfillmentMode> get modes {
  if (_modes is EqualUnmodifiableListView) return _modes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_modes);
}

@override@JsonKey() final  int position;
@override@JsonKey() final  bool active;
@override@JsonKey() final  bool allowNotes;
 final  List<ModifierGroup> _modifierGroups;
@override@JsonKey() List<ModifierGroup> get modifierGroups {
  if (_modifierGroups is EqualUnmodifiableListView) return _modifierGroups;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_modifierGroups);
}

/// Location override (resolved by the repository): price, sold-out.
@override final  int? locationPriceCents;
@override final  DateTime? soldOutUntil;
@override@JsonKey() final  bool hidden;

/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MenuItemCopyWith<_MenuItem> get copyWith => __$MenuItemCopyWithImpl<_MenuItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MenuItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MenuItem&&(identical(other.id, id) || other.id == id)&&(identical(other.restaurantId, restaurantId) || other.restaurantId == restaurantId)&&(identical(other.name, name) || other.name == name)&&(identical(other.basePriceCents, basePriceCents) || other.basePriceCents == basePriceCents)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.description, description) || other.description == description)&&(identical(other.imagePath, imagePath) || other.imagePath == imagePath)&&(identical(other.calories, calories) || other.calories == calories)&&(identical(other.caloriesMax, caloriesMax) || other.caloriesMax == caloriesMax)&&const DeepCollectionEquality().equals(other.allergens, _allergens)&&const DeepCollectionEquality().equals(other.dietary, _dietary)&&const DeepCollectionEquality().equals(other.badges, _badges)&&const DeepCollectionEquality().equals(other.modes, _modes)&&(identical(other.position, position) || other.position == position)&&(identical(other.active, active) || other.active == active)&&(identical(other.allowNotes, allowNotes) || other.allowNotes == allowNotes)&&const DeepCollectionEquality().equals(other.modifierGroups, _modifierGroups)&&(identical(other.locationPriceCents, locationPriceCents) || other.locationPriceCents == locationPriceCents)&&(identical(other.soldOutUntil, soldOutUntil) || other.soldOutUntil == soldOutUntil)&&(identical(other.hidden, hidden) || other.hidden == hidden));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,restaurantId,name,basePriceCents,categoryId,description,imagePath,calories,caloriesMax,const DeepCollectionEquality().hash(_allergens),const DeepCollectionEquality().hash(_dietary),const DeepCollectionEquality().hash(_badges),const DeepCollectionEquality().hash(_modes),position,active,allowNotes,const DeepCollectionEquality().hash(_modifierGroups),locationPriceCents,soldOutUntil,hidden]);
}

@override
String toString() {
    return 'MenuItem(id: $id, restaurantId: $restaurantId, name: $name, basePriceCents: $basePriceCents, categoryId: $categoryId, description: $description, imagePath: $imagePath, calories: $calories, caloriesMax: $caloriesMax, allergens: $allergens, dietary: $dietary, badges: $badges, modes: $modes, position: $position, active: $active, allowNotes: $allowNotes, modifierGroups: $modifierGroups, locationPriceCents: $locationPriceCents, soldOutUntil: $soldOutUntil, hidden: $hidden)';
}


}

/// @nodoc
abstract mixin class _$MenuItemCopyWith<$Res> implements $MenuItemCopyWith<$Res> {
  factory _$MenuItemCopyWith(_MenuItem value, $Res Function(_MenuItem) _then) = __$MenuItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String restaurantId, String name, int basePriceCents, String? categoryId, String? description, String? imagePath, int? calories, int? caloriesMax, List<String> allergens, List<String> dietary, List<String> badges, List<FulfillmentMode> modes, int position, bool active, bool allowNotes, List<ModifierGroup> modifierGroups, int? locationPriceCents, DateTime? soldOutUntil, bool hidden
});




}
/// @nodoc
class __$MenuItemCopyWithImpl<$Res>
    implements _$MenuItemCopyWith<$Res> {
  __$MenuItemCopyWithImpl(this._self, this._then);

  final _MenuItem _self;
  final $Res Function(_MenuItem) _then;

/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? restaurantId = null,Object? name = null,Object? basePriceCents = null,Object? categoryId = freezed,Object? description = freezed,Object? imagePath = freezed,Object? calories = freezed,Object? caloriesMax = freezed,Object? allergens = null,Object? dietary = null,Object? badges = null,Object? modes = null,Object? position = null,Object? active = null,Object? allowNotes = null,Object? modifierGroups = null,Object? locationPriceCents = freezed,Object? soldOutUntil = freezed,Object? hidden = null,}) {
  return _then(_MenuItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,restaurantId: null == restaurantId ? _self.restaurantId : restaurantId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,basePriceCents: null == basePriceCents ? _self.basePriceCents : basePriceCents // ignore: cast_nullable_to_non_nullable
as int,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,imagePath: freezed == imagePath ? _self.imagePath : imagePath // ignore: cast_nullable_to_non_nullable
as String?,calories: freezed == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as int?,caloriesMax: freezed == caloriesMax ? _self.caloriesMax : caloriesMax // ignore: cast_nullable_to_non_nullable
as int?,allergens: null == allergens ? _self._allergens : allergens // ignore: cast_nullable_to_non_nullable
as List<String>,dietary: null == dietary ? _self._dietary : dietary // ignore: cast_nullable_to_non_nullable
as List<String>,badges: null == badges ? _self._badges : badges // ignore: cast_nullable_to_non_nullable
as List<String>,modes: null == modes ? _self._modes : modes // ignore: cast_nullable_to_non_nullable
as List<FulfillmentMode>,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,allowNotes: null == allowNotes ? _self.allowNotes : allowNotes // ignore: cast_nullable_to_non_nullable
as bool,modifierGroups: null == modifierGroups ? _self._modifierGroups : modifierGroups // ignore: cast_nullable_to_non_nullable
as List<ModifierGroup>,locationPriceCents: freezed == locationPriceCents ? _self.locationPriceCents : locationPriceCents // ignore: cast_nullable_to_non_nullable
as int?,soldOutUntil: freezed == soldOutUntil ? _self.soldOutUntil : soldOutUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,hidden: null == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$ModifierGroup {

 String get id; String get name; ModifierSelection get selection; int get minSelect; int? get maxSelect; bool get required; bool get allowPlacement; int get freeQuantity; int get position; List<Modifier> get modifiers;
/// Create a copy of ModifierGroup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModifierGroupCopyWith<ModifierGroup> get copyWith => _$ModifierGroupCopyWithImpl<ModifierGroup>(this as ModifierGroup, _$identity);

  /// Serializes this ModifierGroup to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ModifierGroup;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModifierGroup&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.selection, _this.selection) || other.selection == _this.selection)&&(identical(other.minSelect, _this.minSelect) || other.minSelect == _this.minSelect)&&(identical(other.maxSelect, _this.maxSelect) || other.maxSelect == _this.maxSelect)&&(identical(other.required, _this.required) || other.required == _this.required)&&(identical(other.allowPlacement, _this.allowPlacement) || other.allowPlacement == _this.allowPlacement)&&(identical(other.freeQuantity, _this.freeQuantity) || other.freeQuantity == _this.freeQuantity)&&(identical(other.position, _this.position) || other.position == _this.position)&&const DeepCollectionEquality().equals(other.modifiers, _this.modifiers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ModifierGroup;
  return Object.hash(runtimeType,_this.id,_this.name,_this.selection,_this.minSelect,_this.maxSelect,_this.required,_this.allowPlacement,_this.freeQuantity,_this.position,const DeepCollectionEquality().hash(_this.modifiers));
}

@override
String toString() {
  final _this = this as ModifierGroup;
  return 'ModifierGroup(id: ${_this.id}, name: ${_this.name}, selection: ${_this.selection}, minSelect: ${_this.minSelect}, maxSelect: ${_this.maxSelect}, required: ${_this.required}, allowPlacement: ${_this.allowPlacement}, freeQuantity: ${_this.freeQuantity}, position: ${_this.position}, modifiers: ${_this.modifiers})';
}


}

/// @nodoc
abstract mixin class $ModifierGroupCopyWith<$Res>  {
  factory $ModifierGroupCopyWith(ModifierGroup value, $Res Function(ModifierGroup) _then) = _$ModifierGroupCopyWithImpl;
@useResult
$Res call({
 String id, String name, ModifierSelection selection, int minSelect, int? maxSelect, bool required, bool allowPlacement, int freeQuantity, int position, List<Modifier> modifiers
});




}
/// @nodoc
class _$ModifierGroupCopyWithImpl<$Res>
    implements $ModifierGroupCopyWith<$Res> {
  _$ModifierGroupCopyWithImpl(this._self, this._then);

  final ModifierGroup _self;
  final $Res Function(ModifierGroup) _then;

/// Create a copy of ModifierGroup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? selection = null,Object? minSelect = null,Object? maxSelect = freezed,Object? required = null,Object? allowPlacement = null,Object? freeQuantity = null,Object? position = null,Object? modifiers = null,}) {
  return _then(ModifierGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,selection: null == selection ? _self.selection : selection // ignore: cast_nullable_to_non_nullable
as ModifierSelection,minSelect: null == minSelect ? _self.minSelect : minSelect // ignore: cast_nullable_to_non_nullable
as int,maxSelect: freezed == maxSelect ? _self.maxSelect : maxSelect // ignore: cast_nullable_to_non_nullable
as int?,required: null == required ? _self.required : required // ignore: cast_nullable_to_non_nullable
as bool,allowPlacement: null == allowPlacement ? _self.allowPlacement : allowPlacement // ignore: cast_nullable_to_non_nullable
as bool,freeQuantity: null == freeQuantity ? _self.freeQuantity : freeQuantity // ignore: cast_nullable_to_non_nullable
as int,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,modifiers: null == modifiers ? _self.modifiers : modifiers // ignore: cast_nullable_to_non_nullable
as List<Modifier>,
  ));
}

}


/// Adds pattern-matching-related methods to [ModifierGroup].
extension ModifierGroupPatterns on ModifierGroup {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ModifierGroup value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ModifierGroup() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ModifierGroup value)  $default,){
final _that = this;
switch (_that) {
case _ModifierGroup():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ModifierGroup value)?  $default,){
final _that = this;
switch (_that) {
case _ModifierGroup() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  ModifierSelection selection,  int minSelect,  int? maxSelect,  bool required,  bool allowPlacement,  int freeQuantity,  int position,  List<Modifier> modifiers)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ModifierGroup() when $default != null:
return $default(_that.id,_that.name,_that.selection,_that.minSelect,_that.maxSelect,_that.required,_that.allowPlacement,_that.freeQuantity,_that.position,_that.modifiers);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  ModifierSelection selection,  int minSelect,  int? maxSelect,  bool required,  bool allowPlacement,  int freeQuantity,  int position,  List<Modifier> modifiers)  $default,) {final _that = this;
switch (_that) {
case _ModifierGroup():
return $default(_that.id,_that.name,_that.selection,_that.minSelect,_that.maxSelect,_that.required,_that.allowPlacement,_that.freeQuantity,_that.position,_that.modifiers);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  ModifierSelection selection,  int minSelect,  int? maxSelect,  bool required,  bool allowPlacement,  int freeQuantity,  int position,  List<Modifier> modifiers)?  $default,) {final _that = this;
switch (_that) {
case _ModifierGroup() when $default != null:
return $default(_that.id,_that.name,_that.selection,_that.minSelect,_that.maxSelect,_that.required,_that.allowPlacement,_that.freeQuantity,_that.position,_that.modifiers);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ModifierGroup implements ModifierGroup {
  const _ModifierGroup({required this.id, required this.name, this.selection = ModifierSelection.single, this.minSelect = 0, this.maxSelect, this.required = false, this.allowPlacement = false, this.freeQuantity = 0, this.position = 0,  List<Modifier> modifiers = const <Modifier>[]}): _modifiers = modifiers;
  factory _ModifierGroup.fromJson(Map<String, dynamic> json) => _$ModifierGroupFromJson(json);

@override final  String id;
@override final  String name;
@override@JsonKey() final  ModifierSelection selection;
@override@JsonKey() final  int minSelect;
@override final  int? maxSelect;
@override@JsonKey() final  bool required;
@override@JsonKey() final  bool allowPlacement;
@override@JsonKey() final  int freeQuantity;
@override@JsonKey() final  int position;
 final  List<Modifier> _modifiers;
@override@JsonKey() List<Modifier> get modifiers {
  if (_modifiers is EqualUnmodifiableListView) return _modifiers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_modifiers);
}


/// Create a copy of ModifierGroup
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ModifierGroupCopyWith<_ModifierGroup> get copyWith => __$ModifierGroupCopyWithImpl<_ModifierGroup>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ModifierGroupToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ModifierGroup&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.selection, selection) || other.selection == selection)&&(identical(other.minSelect, minSelect) || other.minSelect == minSelect)&&(identical(other.maxSelect, maxSelect) || other.maxSelect == maxSelect)&&(identical(other.required, required) || other.required == required)&&(identical(other.allowPlacement, allowPlacement) || other.allowPlacement == allowPlacement)&&(identical(other.freeQuantity, freeQuantity) || other.freeQuantity == freeQuantity)&&(identical(other.position, position) || other.position == position)&&const DeepCollectionEquality().equals(other.modifiers, _modifiers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,selection,minSelect,maxSelect,required,allowPlacement,freeQuantity,position,const DeepCollectionEquality().hash(_modifiers));
}

@override
String toString() {
    return 'ModifierGroup(id: $id, name: $name, selection: $selection, minSelect: $minSelect, maxSelect: $maxSelect, required: $required, allowPlacement: $allowPlacement, freeQuantity: $freeQuantity, position: $position, modifiers: $modifiers)';
}


}

/// @nodoc
abstract mixin class _$ModifierGroupCopyWith<$Res> implements $ModifierGroupCopyWith<$Res> {
  factory _$ModifierGroupCopyWith(_ModifierGroup value, $Res Function(_ModifierGroup) _then) = __$ModifierGroupCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, ModifierSelection selection, int minSelect, int? maxSelect, bool required, bool allowPlacement, int freeQuantity, int position, List<Modifier> modifiers
});




}
/// @nodoc
class __$ModifierGroupCopyWithImpl<$Res>
    implements _$ModifierGroupCopyWith<$Res> {
  __$ModifierGroupCopyWithImpl(this._self, this._then);

  final _ModifierGroup _self;
  final $Res Function(_ModifierGroup) _then;

/// Create a copy of ModifierGroup
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? selection = null,Object? minSelect = null,Object? maxSelect = freezed,Object? required = null,Object? allowPlacement = null,Object? freeQuantity = null,Object? position = null,Object? modifiers = null,}) {
  return _then(_ModifierGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,selection: null == selection ? _self.selection : selection // ignore: cast_nullable_to_non_nullable
as ModifierSelection,minSelect: null == minSelect ? _self.minSelect : minSelect // ignore: cast_nullable_to_non_nullable
as int,maxSelect: freezed == maxSelect ? _self.maxSelect : maxSelect // ignore: cast_nullable_to_non_nullable
as int?,required: null == required ? _self.required : required // ignore: cast_nullable_to_non_nullable
as bool,allowPlacement: null == allowPlacement ? _self.allowPlacement : allowPlacement // ignore: cast_nullable_to_non_nullable
as bool,freeQuantity: null == freeQuantity ? _self.freeQuantity : freeQuantity // ignore: cast_nullable_to_non_nullable
as int,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,modifiers: null == modifiers ? _self._modifiers : modifiers // ignore: cast_nullable_to_non_nullable
as List<Modifier>,
  ));
}


}


/// @nodoc
mixin _$Modifier {

 String get id; String get name; int get priceCents; int? get calories; bool get isDefault; int get position; bool get active; DateTime? get soldOutUntil;
/// Create a copy of Modifier
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModifierCopyWith<Modifier> get copyWith => _$ModifierCopyWithImpl<Modifier>(this as Modifier, _$identity);

  /// Serializes this Modifier to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Modifier;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Modifier&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.priceCents, _this.priceCents) || other.priceCents == _this.priceCents)&&(identical(other.calories, _this.calories) || other.calories == _this.calories)&&(identical(other.isDefault, _this.isDefault) || other.isDefault == _this.isDefault)&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.active, _this.active) || other.active == _this.active)&&(identical(other.soldOutUntil, _this.soldOutUntil) || other.soldOutUntil == _this.soldOutUntil));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Modifier;
  return Object.hash(runtimeType,_this.id,_this.name,_this.priceCents,_this.calories,_this.isDefault,_this.position,_this.active,_this.soldOutUntil);
}

@override
String toString() {
  final _this = this as Modifier;
  return 'Modifier(id: ${_this.id}, name: ${_this.name}, priceCents: ${_this.priceCents}, calories: ${_this.calories}, isDefault: ${_this.isDefault}, position: ${_this.position}, active: ${_this.active}, soldOutUntil: ${_this.soldOutUntil})';
}


}

/// @nodoc
abstract mixin class $ModifierCopyWith<$Res>  {
  factory $ModifierCopyWith(Modifier value, $Res Function(Modifier) _then) = _$ModifierCopyWithImpl;
@useResult
$Res call({
 String id, String name, int priceCents, int? calories, bool isDefault, int position, bool active, DateTime? soldOutUntil
});




}
/// @nodoc
class _$ModifierCopyWithImpl<$Res>
    implements $ModifierCopyWith<$Res> {
  _$ModifierCopyWithImpl(this._self, this._then);

  final Modifier _self;
  final $Res Function(Modifier) _then;

/// Create a copy of Modifier
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? priceCents = null,Object? calories = freezed,Object? isDefault = null,Object? position = null,Object? active = null,Object? soldOutUntil = freezed,}) {
  return _then(Modifier(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,priceCents: null == priceCents ? _self.priceCents : priceCents // ignore: cast_nullable_to_non_nullable
as int,calories: freezed == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as int?,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,soldOutUntil: freezed == soldOutUntil ? _self.soldOutUntil : soldOutUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Modifier].
extension ModifierPatterns on Modifier {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Modifier value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Modifier() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Modifier value)  $default,){
final _that = this;
switch (_that) {
case _Modifier():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Modifier value)?  $default,){
final _that = this;
switch (_that) {
case _Modifier() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int priceCents,  int? calories,  bool isDefault,  int position,  bool active,  DateTime? soldOutUntil)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Modifier() when $default != null:
return $default(_that.id,_that.name,_that.priceCents,_that.calories,_that.isDefault,_that.position,_that.active,_that.soldOutUntil);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int priceCents,  int? calories,  bool isDefault,  int position,  bool active,  DateTime? soldOutUntil)  $default,) {final _that = this;
switch (_that) {
case _Modifier():
return $default(_that.id,_that.name,_that.priceCents,_that.calories,_that.isDefault,_that.position,_that.active,_that.soldOutUntil);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int priceCents,  int? calories,  bool isDefault,  int position,  bool active,  DateTime? soldOutUntil)?  $default,) {final _that = this;
switch (_that) {
case _Modifier() when $default != null:
return $default(_that.id,_that.name,_that.priceCents,_that.calories,_that.isDefault,_that.position,_that.active,_that.soldOutUntil);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Modifier implements Modifier {
  const _Modifier({required this.id, required this.name, this.priceCents = 0, this.calories, this.isDefault = false, this.position = 0, this.active = true, this.soldOutUntil});
  factory _Modifier.fromJson(Map<String, dynamic> json) => _$ModifierFromJson(json);

@override final  String id;
@override final  String name;
@override@JsonKey() final  int priceCents;
@override final  int? calories;
@override@JsonKey() final  bool isDefault;
@override@JsonKey() final  int position;
@override@JsonKey() final  bool active;
@override final  DateTime? soldOutUntil;

/// Create a copy of Modifier
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ModifierCopyWith<_Modifier> get copyWith => __$ModifierCopyWithImpl<_Modifier>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ModifierToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Modifier&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.priceCents, priceCents) || other.priceCents == priceCents)&&(identical(other.calories, calories) || other.calories == calories)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault)&&(identical(other.position, position) || other.position == position)&&(identical(other.active, active) || other.active == active)&&(identical(other.soldOutUntil, soldOutUntil) || other.soldOutUntil == soldOutUntil));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,priceCents,calories,isDefault,position,active,soldOutUntil);
}

@override
String toString() {
    return 'Modifier(id: $id, name: $name, priceCents: $priceCents, calories: $calories, isDefault: $isDefault, position: $position, active: $active, soldOutUntil: $soldOutUntil)';
}


}

/// @nodoc
abstract mixin class _$ModifierCopyWith<$Res> implements $ModifierCopyWith<$Res> {
  factory _$ModifierCopyWith(_Modifier value, $Res Function(_Modifier) _then) = __$ModifierCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int priceCents, int? calories, bool isDefault, int position, bool active, DateTime? soldOutUntil
});




}
/// @nodoc
class __$ModifierCopyWithImpl<$Res>
    implements _$ModifierCopyWith<$Res> {
  __$ModifierCopyWithImpl(this._self, this._then);

  final _Modifier _self;
  final $Res Function(_Modifier) _then;

/// Create a copy of Modifier
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? priceCents = null,Object? calories = freezed,Object? isDefault = null,Object? position = null,Object? active = null,Object? soldOutUntil = freezed,}) {
  return _then(_Modifier(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,priceCents: null == priceCents ? _self.priceCents : priceCents // ignore: cast_nullable_to_non_nullable
as int,calories: freezed == calories ? _self.calories : calories // ignore: cast_nullable_to_non_nullable
as int?,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,soldOutUntil: freezed == soldOutUntil ? _self.soldOutUntil : soldOutUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
