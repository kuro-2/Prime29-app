// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'restaurant.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Restaurant {

 String get id; String get name; String get slug; List<String> get cuisine; int? get priceLevel; String? get logoUrl; String? get coverUrl; String? get brandColor; String? get description; RestaurantStatus get status; bool get showPriceDisclaimer; List<Location> get locations;
/// Create a copy of Restaurant
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RestaurantCopyWith<Restaurant> get copyWith => _$RestaurantCopyWithImpl<Restaurant>(this as Restaurant, _$identity);

  /// Serializes this Restaurant to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Restaurant;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Restaurant&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.slug, _this.slug) || other.slug == _this.slug)&&const DeepCollectionEquality().equals(other.cuisine, _this.cuisine)&&(identical(other.priceLevel, _this.priceLevel) || other.priceLevel == _this.priceLevel)&&(identical(other.logoUrl, _this.logoUrl) || other.logoUrl == _this.logoUrl)&&(identical(other.coverUrl, _this.coverUrl) || other.coverUrl == _this.coverUrl)&&(identical(other.brandColor, _this.brandColor) || other.brandColor == _this.brandColor)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.showPriceDisclaimer, _this.showPriceDisclaimer) || other.showPriceDisclaimer == _this.showPriceDisclaimer)&&const DeepCollectionEquality().equals(other.locations, _this.locations));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Restaurant;
  return Object.hash(runtimeType,_this.id,_this.name,_this.slug,const DeepCollectionEquality().hash(_this.cuisine),_this.priceLevel,_this.logoUrl,_this.coverUrl,_this.brandColor,_this.description,_this.status,_this.showPriceDisclaimer,const DeepCollectionEquality().hash(_this.locations));
}

@override
String toString() {
  final _this = this as Restaurant;
  return 'Restaurant(id: ${_this.id}, name: ${_this.name}, slug: ${_this.slug}, cuisine: ${_this.cuisine}, priceLevel: ${_this.priceLevel}, logoUrl: ${_this.logoUrl}, coverUrl: ${_this.coverUrl}, brandColor: ${_this.brandColor}, description: ${_this.description}, status: ${_this.status}, showPriceDisclaimer: ${_this.showPriceDisclaimer}, locations: ${_this.locations})';
}


}

/// @nodoc
abstract mixin class $RestaurantCopyWith<$Res>  {
  factory $RestaurantCopyWith(Restaurant value, $Res Function(Restaurant) _then) = _$RestaurantCopyWithImpl;
@useResult
$Res call({
 String id, String name, String slug, List<String> cuisine, int? priceLevel, String? logoUrl, String? coverUrl, String? brandColor, String? description, RestaurantStatus status, bool showPriceDisclaimer, List<Location> locations
});




}
/// @nodoc
class _$RestaurantCopyWithImpl<$Res>
    implements $RestaurantCopyWith<$Res> {
  _$RestaurantCopyWithImpl(this._self, this._then);

  final Restaurant _self;
  final $Res Function(Restaurant) _then;

/// Create a copy of Restaurant
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? slug = null,Object? cuisine = null,Object? priceLevel = freezed,Object? logoUrl = freezed,Object? coverUrl = freezed,Object? brandColor = freezed,Object? description = freezed,Object? status = null,Object? showPriceDisclaimer = null,Object? locations = null,}) {
  return _then(Restaurant(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,cuisine: null == cuisine ? _self.cuisine : cuisine // ignore: cast_nullable_to_non_nullable
as List<String>,priceLevel: freezed == priceLevel ? _self.priceLevel : priceLevel // ignore: cast_nullable_to_non_nullable
as int?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,coverUrl: freezed == coverUrl ? _self.coverUrl : coverUrl // ignore: cast_nullable_to_non_nullable
as String?,brandColor: freezed == brandColor ? _self.brandColor : brandColor // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RestaurantStatus,showPriceDisclaimer: null == showPriceDisclaimer ? _self.showPriceDisclaimer : showPriceDisclaimer // ignore: cast_nullable_to_non_nullable
as bool,locations: null == locations ? _self.locations : locations // ignore: cast_nullable_to_non_nullable
as List<Location>,
  ));
}

}


/// Adds pattern-matching-related methods to [Restaurant].
extension RestaurantPatterns on Restaurant {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Restaurant value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Restaurant() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Restaurant value)  $default,){
final _that = this;
switch (_that) {
case _Restaurant():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Restaurant value)?  $default,){
final _that = this;
switch (_that) {
case _Restaurant() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String slug,  List<String> cuisine,  int? priceLevel,  String? logoUrl,  String? coverUrl,  String? brandColor,  String? description,  RestaurantStatus status,  bool showPriceDisclaimer,  List<Location> locations)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Restaurant() when $default != null:
return $default(_that.id,_that.name,_that.slug,_that.cuisine,_that.priceLevel,_that.logoUrl,_that.coverUrl,_that.brandColor,_that.description,_that.status,_that.showPriceDisclaimer,_that.locations);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String slug,  List<String> cuisine,  int? priceLevel,  String? logoUrl,  String? coverUrl,  String? brandColor,  String? description,  RestaurantStatus status,  bool showPriceDisclaimer,  List<Location> locations)  $default,) {final _that = this;
switch (_that) {
case _Restaurant():
return $default(_that.id,_that.name,_that.slug,_that.cuisine,_that.priceLevel,_that.logoUrl,_that.coverUrl,_that.brandColor,_that.description,_that.status,_that.showPriceDisclaimer,_that.locations);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String slug,  List<String> cuisine,  int? priceLevel,  String? logoUrl,  String? coverUrl,  String? brandColor,  String? description,  RestaurantStatus status,  bool showPriceDisclaimer,  List<Location> locations)?  $default,) {final _that = this;
switch (_that) {
case _Restaurant() when $default != null:
return $default(_that.id,_that.name,_that.slug,_that.cuisine,_that.priceLevel,_that.logoUrl,_that.coverUrl,_that.brandColor,_that.description,_that.status,_that.showPriceDisclaimer,_that.locations);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Restaurant implements Restaurant {
  const _Restaurant({required this.id, required this.name, required this.slug,  List<String> cuisine = const <String>[], this.priceLevel, this.logoUrl, this.coverUrl, this.brandColor, this.description, this.status = RestaurantStatus.live, this.showPriceDisclaimer = false,  List<Location> locations = const <Location>[]}): _cuisine = cuisine,_locations = locations;
  factory _Restaurant.fromJson(Map<String, dynamic> json) => _$RestaurantFromJson(json);

@override final  String id;
@override final  String name;
@override final  String slug;
 final  List<String> _cuisine;
@override@JsonKey() List<String> get cuisine {
  if (_cuisine is EqualUnmodifiableListView) return _cuisine;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_cuisine);
}

@override final  int? priceLevel;
@override final  String? logoUrl;
@override final  String? coverUrl;
@override final  String? brandColor;
@override final  String? description;
@override@JsonKey() final  RestaurantStatus status;
@override@JsonKey() final  bool showPriceDisclaimer;
 final  List<Location> _locations;
@override@JsonKey() List<Location> get locations {
  if (_locations is EqualUnmodifiableListView) return _locations;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_locations);
}


/// Create a copy of Restaurant
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RestaurantCopyWith<_Restaurant> get copyWith => __$RestaurantCopyWithImpl<_Restaurant>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RestaurantToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Restaurant&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.slug, slug) || other.slug == slug)&&const DeepCollectionEquality().equals(other.cuisine, _cuisine)&&(identical(other.priceLevel, priceLevel) || other.priceLevel == priceLevel)&&(identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl)&&(identical(other.coverUrl, coverUrl) || other.coverUrl == coverUrl)&&(identical(other.brandColor, brandColor) || other.brandColor == brandColor)&&(identical(other.description, description) || other.description == description)&&(identical(other.status, status) || other.status == status)&&(identical(other.showPriceDisclaimer, showPriceDisclaimer) || other.showPriceDisclaimer == showPriceDisclaimer)&&const DeepCollectionEquality().equals(other.locations, _locations));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,slug,const DeepCollectionEquality().hash(_cuisine),priceLevel,logoUrl,coverUrl,brandColor,description,status,showPriceDisclaimer,const DeepCollectionEquality().hash(_locations));
}

@override
String toString() {
    return 'Restaurant(id: $id, name: $name, slug: $slug, cuisine: $cuisine, priceLevel: $priceLevel, logoUrl: $logoUrl, coverUrl: $coverUrl, brandColor: $brandColor, description: $description, status: $status, showPriceDisclaimer: $showPriceDisclaimer, locations: $locations)';
}


}

/// @nodoc
abstract mixin class _$RestaurantCopyWith<$Res> implements $RestaurantCopyWith<$Res> {
  factory _$RestaurantCopyWith(_Restaurant value, $Res Function(_Restaurant) _then) = __$RestaurantCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String slug, List<String> cuisine, int? priceLevel, String? logoUrl, String? coverUrl, String? brandColor, String? description, RestaurantStatus status, bool showPriceDisclaimer, List<Location> locations
});




}
/// @nodoc
class __$RestaurantCopyWithImpl<$Res>
    implements _$RestaurantCopyWith<$Res> {
  __$RestaurantCopyWithImpl(this._self, this._then);

  final _Restaurant _self;
  final $Res Function(_Restaurant) _then;

/// Create a copy of Restaurant
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? slug = null,Object? cuisine = null,Object? priceLevel = freezed,Object? logoUrl = freezed,Object? coverUrl = freezed,Object? brandColor = freezed,Object? description = freezed,Object? status = null,Object? showPriceDisclaimer = null,Object? locations = null,}) {
  return _then(_Restaurant(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,cuisine: null == cuisine ? _self._cuisine : cuisine // ignore: cast_nullable_to_non_nullable
as List<String>,priceLevel: freezed == priceLevel ? _self.priceLevel : priceLevel // ignore: cast_nullable_to_non_nullable
as int?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,coverUrl: freezed == coverUrl ? _self.coverUrl : coverUrl // ignore: cast_nullable_to_non_nullable
as String?,brandColor: freezed == brandColor ? _self.brandColor : brandColor // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RestaurantStatus,showPriceDisclaimer: null == showPriceDisclaimer ? _self.showPriceDisclaimer : showPriceDisclaimer // ignore: cast_nullable_to_non_nullable
as bool,locations: null == locations ? _self._locations : locations // ignore: cast_nullable_to_non_nullable
as List<Location>,
  ));
}


}


/// @nodoc
mixin _$Location {

 String get id; String get restaurantId; String get name; String get line1; String get city; String get state; String get zip; double get lat; double get lng; String? get line2; String? get phone; String get timezone; OpenOverride get isOpenOverride; DateTime? get pausedUntil; int get busyExtraMinutes; int get defaultPrepMinutes; bool get acceptsDelivery; bool get acceptsPickup; bool get acceptsCurbside; int get schedulingDaysAhead; int get leadTimeMinutes; bool get payAtStore; bool get pickupTipping; double? get ratingAvg; int get ratingCount; List<OpeningHours> get openingHours;
/// Create a copy of Location
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LocationCopyWith<Location> get copyWith => _$LocationCopyWithImpl<Location>(this as Location, _$identity);

  /// Serializes this Location to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Location;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Location&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.restaurantId, _this.restaurantId) || other.restaurantId == _this.restaurantId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.line1, _this.line1) || other.line1 == _this.line1)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.zip, _this.zip) || other.zip == _this.zip)&&(identical(other.lat, _this.lat) || other.lat == _this.lat)&&(identical(other.lng, _this.lng) || other.lng == _this.lng)&&(identical(other.line2, _this.line2) || other.line2 == _this.line2)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.timezone, _this.timezone) || other.timezone == _this.timezone)&&(identical(other.isOpenOverride, _this.isOpenOverride) || other.isOpenOverride == _this.isOpenOverride)&&(identical(other.pausedUntil, _this.pausedUntil) || other.pausedUntil == _this.pausedUntil)&&(identical(other.busyExtraMinutes, _this.busyExtraMinutes) || other.busyExtraMinutes == _this.busyExtraMinutes)&&(identical(other.defaultPrepMinutes, _this.defaultPrepMinutes) || other.defaultPrepMinutes == _this.defaultPrepMinutes)&&(identical(other.acceptsDelivery, _this.acceptsDelivery) || other.acceptsDelivery == _this.acceptsDelivery)&&(identical(other.acceptsPickup, _this.acceptsPickup) || other.acceptsPickup == _this.acceptsPickup)&&(identical(other.acceptsCurbside, _this.acceptsCurbside) || other.acceptsCurbside == _this.acceptsCurbside)&&(identical(other.schedulingDaysAhead, _this.schedulingDaysAhead) || other.schedulingDaysAhead == _this.schedulingDaysAhead)&&(identical(other.leadTimeMinutes, _this.leadTimeMinutes) || other.leadTimeMinutes == _this.leadTimeMinutes)&&(identical(other.payAtStore, _this.payAtStore) || other.payAtStore == _this.payAtStore)&&(identical(other.pickupTipping, _this.pickupTipping) || other.pickupTipping == _this.pickupTipping)&&(identical(other.ratingAvg, _this.ratingAvg) || other.ratingAvg == _this.ratingAvg)&&(identical(other.ratingCount, _this.ratingCount) || other.ratingCount == _this.ratingCount)&&const DeepCollectionEquality().equals(other.openingHours, _this.openingHours));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Location;
  return Object.hashAll([runtimeType,_this.id,_this.restaurantId,_this.name,_this.line1,_this.city,_this.state,_this.zip,_this.lat,_this.lng,_this.line2,_this.phone,_this.timezone,_this.isOpenOverride,_this.pausedUntil,_this.busyExtraMinutes,_this.defaultPrepMinutes,_this.acceptsDelivery,_this.acceptsPickup,_this.acceptsCurbside,_this.schedulingDaysAhead,_this.leadTimeMinutes,_this.payAtStore,_this.pickupTipping,_this.ratingAvg,_this.ratingCount,const DeepCollectionEquality().hash(_this.openingHours)]);
}

@override
String toString() {
  final _this = this as Location;
  return 'Location(id: ${_this.id}, restaurantId: ${_this.restaurantId}, name: ${_this.name}, line1: ${_this.line1}, city: ${_this.city}, state: ${_this.state}, zip: ${_this.zip}, lat: ${_this.lat}, lng: ${_this.lng}, line2: ${_this.line2}, phone: ${_this.phone}, timezone: ${_this.timezone}, isOpenOverride: ${_this.isOpenOverride}, pausedUntil: ${_this.pausedUntil}, busyExtraMinutes: ${_this.busyExtraMinutes}, defaultPrepMinutes: ${_this.defaultPrepMinutes}, acceptsDelivery: ${_this.acceptsDelivery}, acceptsPickup: ${_this.acceptsPickup}, acceptsCurbside: ${_this.acceptsCurbside}, schedulingDaysAhead: ${_this.schedulingDaysAhead}, leadTimeMinutes: ${_this.leadTimeMinutes}, payAtStore: ${_this.payAtStore}, pickupTipping: ${_this.pickupTipping}, ratingAvg: ${_this.ratingAvg}, ratingCount: ${_this.ratingCount}, openingHours: ${_this.openingHours})';
}


}

/// @nodoc
abstract mixin class $LocationCopyWith<$Res>  {
  factory $LocationCopyWith(Location value, $Res Function(Location) _then) = _$LocationCopyWithImpl;
@useResult
$Res call({
 String id, String restaurantId, String name, String line1, String city, String state, String zip, double lat, double lng, String? line2, String? phone, String timezone, OpenOverride isOpenOverride, DateTime? pausedUntil, int busyExtraMinutes, int defaultPrepMinutes, bool acceptsDelivery, bool acceptsPickup, bool acceptsCurbside, int schedulingDaysAhead, int leadTimeMinutes, bool payAtStore, bool pickupTipping, double? ratingAvg, int ratingCount, List<OpeningHours> openingHours
});




}
/// @nodoc
class _$LocationCopyWithImpl<$Res>
    implements $LocationCopyWith<$Res> {
  _$LocationCopyWithImpl(this._self, this._then);

  final Location _self;
  final $Res Function(Location) _then;

/// Create a copy of Location
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? restaurantId = null,Object? name = null,Object? line1 = null,Object? city = null,Object? state = null,Object? zip = null,Object? lat = null,Object? lng = null,Object? line2 = freezed,Object? phone = freezed,Object? timezone = null,Object? isOpenOverride = null,Object? pausedUntil = freezed,Object? busyExtraMinutes = null,Object? defaultPrepMinutes = null,Object? acceptsDelivery = null,Object? acceptsPickup = null,Object? acceptsCurbside = null,Object? schedulingDaysAhead = null,Object? leadTimeMinutes = null,Object? payAtStore = null,Object? pickupTipping = null,Object? ratingAvg = freezed,Object? ratingCount = null,Object? openingHours = null,}) {
  return _then(Location(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,restaurantId: null == restaurantId ? _self.restaurantId : restaurantId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,line1: null == line1 ? _self.line1 : line1 // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,zip: null == zip ? _self.zip : zip // ignore: cast_nullable_to_non_nullable
as String,lat: null == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double,lng: null == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double,line2: freezed == line2 ? _self.line2 : line2 // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,timezone: null == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String,isOpenOverride: null == isOpenOverride ? _self.isOpenOverride : isOpenOverride // ignore: cast_nullable_to_non_nullable
as OpenOverride,pausedUntil: freezed == pausedUntil ? _self.pausedUntil : pausedUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,busyExtraMinutes: null == busyExtraMinutes ? _self.busyExtraMinutes : busyExtraMinutes // ignore: cast_nullable_to_non_nullable
as int,defaultPrepMinutes: null == defaultPrepMinutes ? _self.defaultPrepMinutes : defaultPrepMinutes // ignore: cast_nullable_to_non_nullable
as int,acceptsDelivery: null == acceptsDelivery ? _self.acceptsDelivery : acceptsDelivery // ignore: cast_nullable_to_non_nullable
as bool,acceptsPickup: null == acceptsPickup ? _self.acceptsPickup : acceptsPickup // ignore: cast_nullable_to_non_nullable
as bool,acceptsCurbside: null == acceptsCurbside ? _self.acceptsCurbside : acceptsCurbside // ignore: cast_nullable_to_non_nullable
as bool,schedulingDaysAhead: null == schedulingDaysAhead ? _self.schedulingDaysAhead : schedulingDaysAhead // ignore: cast_nullable_to_non_nullable
as int,leadTimeMinutes: null == leadTimeMinutes ? _self.leadTimeMinutes : leadTimeMinutes // ignore: cast_nullable_to_non_nullable
as int,payAtStore: null == payAtStore ? _self.payAtStore : payAtStore // ignore: cast_nullable_to_non_nullable
as bool,pickupTipping: null == pickupTipping ? _self.pickupTipping : pickupTipping // ignore: cast_nullable_to_non_nullable
as bool,ratingAvg: freezed == ratingAvg ? _self.ratingAvg : ratingAvg // ignore: cast_nullable_to_non_nullable
as double?,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,openingHours: null == openingHours ? _self.openingHours : openingHours // ignore: cast_nullable_to_non_nullable
as List<OpeningHours>,
  ));
}

}


/// Adds pattern-matching-related methods to [Location].
extension LocationPatterns on Location {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Location value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Location() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Location value)  $default,){
final _that = this;
switch (_that) {
case _Location():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Location value)?  $default,){
final _that = this;
switch (_that) {
case _Location() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String restaurantId,  String name,  String line1,  String city,  String state,  String zip,  double lat,  double lng,  String? line2,  String? phone,  String timezone,  OpenOverride isOpenOverride,  DateTime? pausedUntil,  int busyExtraMinutes,  int defaultPrepMinutes,  bool acceptsDelivery,  bool acceptsPickup,  bool acceptsCurbside,  int schedulingDaysAhead,  int leadTimeMinutes,  bool payAtStore,  bool pickupTipping,  double? ratingAvg,  int ratingCount,  List<OpeningHours> openingHours)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Location() when $default != null:
return $default(_that.id,_that.restaurantId,_that.name,_that.line1,_that.city,_that.state,_that.zip,_that.lat,_that.lng,_that.line2,_that.phone,_that.timezone,_that.isOpenOverride,_that.pausedUntil,_that.busyExtraMinutes,_that.defaultPrepMinutes,_that.acceptsDelivery,_that.acceptsPickup,_that.acceptsCurbside,_that.schedulingDaysAhead,_that.leadTimeMinutes,_that.payAtStore,_that.pickupTipping,_that.ratingAvg,_that.ratingCount,_that.openingHours);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String restaurantId,  String name,  String line1,  String city,  String state,  String zip,  double lat,  double lng,  String? line2,  String? phone,  String timezone,  OpenOverride isOpenOverride,  DateTime? pausedUntil,  int busyExtraMinutes,  int defaultPrepMinutes,  bool acceptsDelivery,  bool acceptsPickup,  bool acceptsCurbside,  int schedulingDaysAhead,  int leadTimeMinutes,  bool payAtStore,  bool pickupTipping,  double? ratingAvg,  int ratingCount,  List<OpeningHours> openingHours)  $default,) {final _that = this;
switch (_that) {
case _Location():
return $default(_that.id,_that.restaurantId,_that.name,_that.line1,_that.city,_that.state,_that.zip,_that.lat,_that.lng,_that.line2,_that.phone,_that.timezone,_that.isOpenOverride,_that.pausedUntil,_that.busyExtraMinutes,_that.defaultPrepMinutes,_that.acceptsDelivery,_that.acceptsPickup,_that.acceptsCurbside,_that.schedulingDaysAhead,_that.leadTimeMinutes,_that.payAtStore,_that.pickupTipping,_that.ratingAvg,_that.ratingCount,_that.openingHours);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String restaurantId,  String name,  String line1,  String city,  String state,  String zip,  double lat,  double lng,  String? line2,  String? phone,  String timezone,  OpenOverride isOpenOverride,  DateTime? pausedUntil,  int busyExtraMinutes,  int defaultPrepMinutes,  bool acceptsDelivery,  bool acceptsPickup,  bool acceptsCurbside,  int schedulingDaysAhead,  int leadTimeMinutes,  bool payAtStore,  bool pickupTipping,  double? ratingAvg,  int ratingCount,  List<OpeningHours> openingHours)?  $default,) {final _that = this;
switch (_that) {
case _Location() when $default != null:
return $default(_that.id,_that.restaurantId,_that.name,_that.line1,_that.city,_that.state,_that.zip,_that.lat,_that.lng,_that.line2,_that.phone,_that.timezone,_that.isOpenOverride,_that.pausedUntil,_that.busyExtraMinutes,_that.defaultPrepMinutes,_that.acceptsDelivery,_that.acceptsPickup,_that.acceptsCurbside,_that.schedulingDaysAhead,_that.leadTimeMinutes,_that.payAtStore,_that.pickupTipping,_that.ratingAvg,_that.ratingCount,_that.openingHours);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Location implements Location {
  const _Location({required this.id, required this.restaurantId, required this.name, required this.line1, required this.city, required this.state, required this.zip, required this.lat, required this.lng, this.line2, this.phone, this.timezone = 'America/New_York', this.isOpenOverride = OpenOverride.auto, this.pausedUntil, this.busyExtraMinutes = 0, this.defaultPrepMinutes = 20, this.acceptsDelivery = true, this.acceptsPickup = true, this.acceptsCurbside = false, this.schedulingDaysAhead = 3, this.leadTimeMinutes = 30, this.payAtStore = false, this.pickupTipping = true, this.ratingAvg, this.ratingCount = 0,  List<OpeningHours> openingHours = const <OpeningHours>[]}): _openingHours = openingHours;
  factory _Location.fromJson(Map<String, dynamic> json) => _$LocationFromJson(json);

@override final  String id;
@override final  String restaurantId;
@override final  String name;
@override final  String line1;
@override final  String city;
@override final  String state;
@override final  String zip;
@override final  double lat;
@override final  double lng;
@override final  String? line2;
@override final  String? phone;
@override@JsonKey() final  String timezone;
@override@JsonKey() final  OpenOverride isOpenOverride;
@override final  DateTime? pausedUntil;
@override@JsonKey() final  int busyExtraMinutes;
@override@JsonKey() final  int defaultPrepMinutes;
@override@JsonKey() final  bool acceptsDelivery;
@override@JsonKey() final  bool acceptsPickup;
@override@JsonKey() final  bool acceptsCurbside;
@override@JsonKey() final  int schedulingDaysAhead;
@override@JsonKey() final  int leadTimeMinutes;
@override@JsonKey() final  bool payAtStore;
@override@JsonKey() final  bool pickupTipping;
@override final  double? ratingAvg;
@override@JsonKey() final  int ratingCount;
 final  List<OpeningHours> _openingHours;
@override@JsonKey() List<OpeningHours> get openingHours {
  if (_openingHours is EqualUnmodifiableListView) return _openingHours;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_openingHours);
}


/// Create a copy of Location
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LocationCopyWith<_Location> get copyWith => __$LocationCopyWithImpl<_Location>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LocationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Location&&(identical(other.id, id) || other.id == id)&&(identical(other.restaurantId, restaurantId) || other.restaurantId == restaurantId)&&(identical(other.name, name) || other.name == name)&&(identical(other.line1, line1) || other.line1 == line1)&&(identical(other.city, city) || other.city == city)&&(identical(other.state, state) || other.state == state)&&(identical(other.zip, zip) || other.zip == zip)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng)&&(identical(other.line2, line2) || other.line2 == line2)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.timezone, timezone) || other.timezone == timezone)&&(identical(other.isOpenOverride, isOpenOverride) || other.isOpenOverride == isOpenOverride)&&(identical(other.pausedUntil, pausedUntil) || other.pausedUntil == pausedUntil)&&(identical(other.busyExtraMinutes, busyExtraMinutes) || other.busyExtraMinutes == busyExtraMinutes)&&(identical(other.defaultPrepMinutes, defaultPrepMinutes) || other.defaultPrepMinutes == defaultPrepMinutes)&&(identical(other.acceptsDelivery, acceptsDelivery) || other.acceptsDelivery == acceptsDelivery)&&(identical(other.acceptsPickup, acceptsPickup) || other.acceptsPickup == acceptsPickup)&&(identical(other.acceptsCurbside, acceptsCurbside) || other.acceptsCurbside == acceptsCurbside)&&(identical(other.schedulingDaysAhead, schedulingDaysAhead) || other.schedulingDaysAhead == schedulingDaysAhead)&&(identical(other.leadTimeMinutes, leadTimeMinutes) || other.leadTimeMinutes == leadTimeMinutes)&&(identical(other.payAtStore, payAtStore) || other.payAtStore == payAtStore)&&(identical(other.pickupTipping, pickupTipping) || other.pickupTipping == pickupTipping)&&(identical(other.ratingAvg, ratingAvg) || other.ratingAvg == ratingAvg)&&(identical(other.ratingCount, ratingCount) || other.ratingCount == ratingCount)&&const DeepCollectionEquality().equals(other.openingHours, _openingHours));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,restaurantId,name,line1,city,state,zip,lat,lng,line2,phone,timezone,isOpenOverride,pausedUntil,busyExtraMinutes,defaultPrepMinutes,acceptsDelivery,acceptsPickup,acceptsCurbside,schedulingDaysAhead,leadTimeMinutes,payAtStore,pickupTipping,ratingAvg,ratingCount,const DeepCollectionEquality().hash(_openingHours)]);
}

@override
String toString() {
    return 'Location(id: $id, restaurantId: $restaurantId, name: $name, line1: $line1, city: $city, state: $state, zip: $zip, lat: $lat, lng: $lng, line2: $line2, phone: $phone, timezone: $timezone, isOpenOverride: $isOpenOverride, pausedUntil: $pausedUntil, busyExtraMinutes: $busyExtraMinutes, defaultPrepMinutes: $defaultPrepMinutes, acceptsDelivery: $acceptsDelivery, acceptsPickup: $acceptsPickup, acceptsCurbside: $acceptsCurbside, schedulingDaysAhead: $schedulingDaysAhead, leadTimeMinutes: $leadTimeMinutes, payAtStore: $payAtStore, pickupTipping: $pickupTipping, ratingAvg: $ratingAvg, ratingCount: $ratingCount, openingHours: $openingHours)';
}


}

/// @nodoc
abstract mixin class _$LocationCopyWith<$Res> implements $LocationCopyWith<$Res> {
  factory _$LocationCopyWith(_Location value, $Res Function(_Location) _then) = __$LocationCopyWithImpl;
@override @useResult
$Res call({
 String id, String restaurantId, String name, String line1, String city, String state, String zip, double lat, double lng, String? line2, String? phone, String timezone, OpenOverride isOpenOverride, DateTime? pausedUntil, int busyExtraMinutes, int defaultPrepMinutes, bool acceptsDelivery, bool acceptsPickup, bool acceptsCurbside, int schedulingDaysAhead, int leadTimeMinutes, bool payAtStore, bool pickupTipping, double? ratingAvg, int ratingCount, List<OpeningHours> openingHours
});




}
/// @nodoc
class __$LocationCopyWithImpl<$Res>
    implements _$LocationCopyWith<$Res> {
  __$LocationCopyWithImpl(this._self, this._then);

  final _Location _self;
  final $Res Function(_Location) _then;

/// Create a copy of Location
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? restaurantId = null,Object? name = null,Object? line1 = null,Object? city = null,Object? state = null,Object? zip = null,Object? lat = null,Object? lng = null,Object? line2 = freezed,Object? phone = freezed,Object? timezone = null,Object? isOpenOverride = null,Object? pausedUntil = freezed,Object? busyExtraMinutes = null,Object? defaultPrepMinutes = null,Object? acceptsDelivery = null,Object? acceptsPickup = null,Object? acceptsCurbside = null,Object? schedulingDaysAhead = null,Object? leadTimeMinutes = null,Object? payAtStore = null,Object? pickupTipping = null,Object? ratingAvg = freezed,Object? ratingCount = null,Object? openingHours = null,}) {
  return _then(_Location(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,restaurantId: null == restaurantId ? _self.restaurantId : restaurantId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,line1: null == line1 ? _self.line1 : line1 // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,zip: null == zip ? _self.zip : zip // ignore: cast_nullable_to_non_nullable
as String,lat: null == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double,lng: null == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double,line2: freezed == line2 ? _self.line2 : line2 // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,timezone: null == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String,isOpenOverride: null == isOpenOverride ? _self.isOpenOverride : isOpenOverride // ignore: cast_nullable_to_non_nullable
as OpenOverride,pausedUntil: freezed == pausedUntil ? _self.pausedUntil : pausedUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,busyExtraMinutes: null == busyExtraMinutes ? _self.busyExtraMinutes : busyExtraMinutes // ignore: cast_nullable_to_non_nullable
as int,defaultPrepMinutes: null == defaultPrepMinutes ? _self.defaultPrepMinutes : defaultPrepMinutes // ignore: cast_nullable_to_non_nullable
as int,acceptsDelivery: null == acceptsDelivery ? _self.acceptsDelivery : acceptsDelivery // ignore: cast_nullable_to_non_nullable
as bool,acceptsPickup: null == acceptsPickup ? _self.acceptsPickup : acceptsPickup // ignore: cast_nullable_to_non_nullable
as bool,acceptsCurbside: null == acceptsCurbside ? _self.acceptsCurbside : acceptsCurbside // ignore: cast_nullable_to_non_nullable
as bool,schedulingDaysAhead: null == schedulingDaysAhead ? _self.schedulingDaysAhead : schedulingDaysAhead // ignore: cast_nullable_to_non_nullable
as int,leadTimeMinutes: null == leadTimeMinutes ? _self.leadTimeMinutes : leadTimeMinutes // ignore: cast_nullable_to_non_nullable
as int,payAtStore: null == payAtStore ? _self.payAtStore : payAtStore // ignore: cast_nullable_to_non_nullable
as bool,pickupTipping: null == pickupTipping ? _self.pickupTipping : pickupTipping // ignore: cast_nullable_to_non_nullable
as bool,ratingAvg: freezed == ratingAvg ? _self.ratingAvg : ratingAvg // ignore: cast_nullable_to_non_nullable
as double?,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,openingHours: null == openingHours ? _self._openingHours : openingHours // ignore: cast_nullable_to_non_nullable
as List<OpeningHours>,
  ));
}


}


/// @nodoc
mixin _$OpeningHours {

 int get weekday; String get opens; String get closes;
/// Create a copy of OpeningHours
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpeningHoursCopyWith<OpeningHours> get copyWith => _$OpeningHoursCopyWithImpl<OpeningHours>(this as OpeningHours, _$identity);

  /// Serializes this OpeningHours to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OpeningHours;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpeningHours&&(identical(other.weekday, _this.weekday) || other.weekday == _this.weekday)&&(identical(other.opens, _this.opens) || other.opens == _this.opens)&&(identical(other.closes, _this.closes) || other.closes == _this.closes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OpeningHours;
  return Object.hash(runtimeType,_this.weekday,_this.opens,_this.closes);
}

@override
String toString() {
  final _this = this as OpeningHours;
  return 'OpeningHours(weekday: ${_this.weekday}, opens: ${_this.opens}, closes: ${_this.closes})';
}


}

/// @nodoc
abstract mixin class $OpeningHoursCopyWith<$Res>  {
  factory $OpeningHoursCopyWith(OpeningHours value, $Res Function(OpeningHours) _then) = _$OpeningHoursCopyWithImpl;
@useResult
$Res call({
 int weekday, String opens, String closes
});




}
/// @nodoc
class _$OpeningHoursCopyWithImpl<$Res>
    implements $OpeningHoursCopyWith<$Res> {
  _$OpeningHoursCopyWithImpl(this._self, this._then);

  final OpeningHours _self;
  final $Res Function(OpeningHours) _then;

/// Create a copy of OpeningHours
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? weekday = null,Object? opens = null,Object? closes = null,}) {
  return _then(OpeningHours(
weekday: null == weekday ? _self.weekday : weekday // ignore: cast_nullable_to_non_nullable
as int,opens: null == opens ? _self.opens : opens // ignore: cast_nullable_to_non_nullable
as String,closes: null == closes ? _self.closes : closes // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [OpeningHours].
extension OpeningHoursPatterns on OpeningHours {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpeningHours value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpeningHours() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpeningHours value)  $default,){
final _that = this;
switch (_that) {
case _OpeningHours():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpeningHours value)?  $default,){
final _that = this;
switch (_that) {
case _OpeningHours() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int weekday,  String opens,  String closes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpeningHours() when $default != null:
return $default(_that.weekday,_that.opens,_that.closes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int weekday,  String opens,  String closes)  $default,) {final _that = this;
switch (_that) {
case _OpeningHours():
return $default(_that.weekday,_that.opens,_that.closes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int weekday,  String opens,  String closes)?  $default,) {final _that = this;
switch (_that) {
case _OpeningHours() when $default != null:
return $default(_that.weekday,_that.opens,_that.closes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OpeningHours implements OpeningHours {
  const _OpeningHours({required this.weekday, required this.opens, required this.closes});
  factory _OpeningHours.fromJson(Map<String, dynamic> json) => _$OpeningHoursFromJson(json);

@override final  int weekday;
@override final  String opens;
@override final  String closes;

/// Create a copy of OpeningHours
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpeningHoursCopyWith<_OpeningHours> get copyWith => __$OpeningHoursCopyWithImpl<_OpeningHours>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OpeningHoursToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpeningHours&&(identical(other.weekday, weekday) || other.weekday == weekday)&&(identical(other.opens, opens) || other.opens == opens)&&(identical(other.closes, closes) || other.closes == closes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,weekday,opens,closes);
}

@override
String toString() {
    return 'OpeningHours(weekday: $weekday, opens: $opens, closes: $closes)';
}


}

/// @nodoc
abstract mixin class _$OpeningHoursCopyWith<$Res> implements $OpeningHoursCopyWith<$Res> {
  factory _$OpeningHoursCopyWith(_OpeningHours value, $Res Function(_OpeningHours) _then) = __$OpeningHoursCopyWithImpl;
@override @useResult
$Res call({
 int weekday, String opens, String closes
});




}
/// @nodoc
class __$OpeningHoursCopyWithImpl<$Res>
    implements _$OpeningHoursCopyWith<$Res> {
  __$OpeningHoursCopyWithImpl(this._self, this._then);

  final _OpeningHours _self;
  final $Res Function(_OpeningHours) _then;

/// Create a copy of OpeningHours
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? weekday = null,Object? opens = null,Object? closes = null,}) {
  return _then(_OpeningHours(
weekday: null == weekday ? _self.weekday : weekday // ignore: cast_nullable_to_non_nullable
as int,opens: null == opens ? _self.opens : opens // ignore: cast_nullable_to_non_nullable
as String,closes: null == closes ? _self.closes : closes // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$Membership {

 String get id; String get restaurantId; MemberRole get role; List<String>? get locationIds; bool get active;
/// Create a copy of Membership
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MembershipCopyWith<Membership> get copyWith => _$MembershipCopyWithImpl<Membership>(this as Membership, _$identity);

  /// Serializes this Membership to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Membership;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Membership&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.restaurantId, _this.restaurantId) || other.restaurantId == _this.restaurantId)&&(identical(other.role, _this.role) || other.role == _this.role)&&const DeepCollectionEquality().equals(other.locationIds, _this.locationIds)&&(identical(other.active, _this.active) || other.active == _this.active));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Membership;
  return Object.hash(runtimeType,_this.id,_this.restaurantId,_this.role,const DeepCollectionEquality().hash(_this.locationIds),_this.active);
}

@override
String toString() {
  final _this = this as Membership;
  return 'Membership(id: ${_this.id}, restaurantId: ${_this.restaurantId}, role: ${_this.role}, locationIds: ${_this.locationIds}, active: ${_this.active})';
}


}

/// @nodoc
abstract mixin class $MembershipCopyWith<$Res>  {
  factory $MembershipCopyWith(Membership value, $Res Function(Membership) _then) = _$MembershipCopyWithImpl;
@useResult
$Res call({
 String id, String restaurantId, MemberRole role, List<String>? locationIds, bool active
});




}
/// @nodoc
class _$MembershipCopyWithImpl<$Res>
    implements $MembershipCopyWith<$Res> {
  _$MembershipCopyWithImpl(this._self, this._then);

  final Membership _self;
  final $Res Function(Membership) _then;

/// Create a copy of Membership
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? restaurantId = null,Object? role = null,Object? locationIds = freezed,Object? active = null,}) {
  return _then(Membership(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,restaurantId: null == restaurantId ? _self.restaurantId : restaurantId // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as MemberRole,locationIds: freezed == locationIds ? _self.locationIds : locationIds // ignore: cast_nullable_to_non_nullable
as List<String>?,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Membership].
extension MembershipPatterns on Membership {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Membership value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Membership() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Membership value)  $default,){
final _that = this;
switch (_that) {
case _Membership():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Membership value)?  $default,){
final _that = this;
switch (_that) {
case _Membership() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String restaurantId,  MemberRole role,  List<String>? locationIds,  bool active)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Membership() when $default != null:
return $default(_that.id,_that.restaurantId,_that.role,_that.locationIds,_that.active);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String restaurantId,  MemberRole role,  List<String>? locationIds,  bool active)  $default,) {final _that = this;
switch (_that) {
case _Membership():
return $default(_that.id,_that.restaurantId,_that.role,_that.locationIds,_that.active);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String restaurantId,  MemberRole role,  List<String>? locationIds,  bool active)?  $default,) {final _that = this;
switch (_that) {
case _Membership() when $default != null:
return $default(_that.id,_that.restaurantId,_that.role,_that.locationIds,_that.active);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Membership implements Membership {
  const _Membership({required this.id, required this.restaurantId, required this.role,  List<String>? locationIds, this.active = true}): _locationIds = locationIds;
  factory _Membership.fromJson(Map<String, dynamic> json) => _$MembershipFromJson(json);

@override final  String id;
@override final  String restaurantId;
@override final  MemberRole role;
 final  List<String>? _locationIds;
@override List<String>? get locationIds {
  final value = _locationIds;
  if (value == null) return null;
  if (_locationIds is EqualUnmodifiableListView) return _locationIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey() final  bool active;

/// Create a copy of Membership
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MembershipCopyWith<_Membership> get copyWith => __$MembershipCopyWithImpl<_Membership>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MembershipToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Membership&&(identical(other.id, id) || other.id == id)&&(identical(other.restaurantId, restaurantId) || other.restaurantId == restaurantId)&&(identical(other.role, role) || other.role == role)&&const DeepCollectionEquality().equals(other.locationIds, _locationIds)&&(identical(other.active, active) || other.active == active));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,restaurantId,role,const DeepCollectionEquality().hash(_locationIds),active);
}

@override
String toString() {
    return 'Membership(id: $id, restaurantId: $restaurantId, role: $role, locationIds: $locationIds, active: $active)';
}


}

/// @nodoc
abstract mixin class _$MembershipCopyWith<$Res> implements $MembershipCopyWith<$Res> {
  factory _$MembershipCopyWith(_Membership value, $Res Function(_Membership) _then) = __$MembershipCopyWithImpl;
@override @useResult
$Res call({
 String id, String restaurantId, MemberRole role, List<String>? locationIds, bool active
});




}
/// @nodoc
class __$MembershipCopyWithImpl<$Res>
    implements _$MembershipCopyWith<$Res> {
  __$MembershipCopyWithImpl(this._self, this._then);

  final _Membership _self;
  final $Res Function(_Membership) _then;

/// Create a copy of Membership
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? restaurantId = null,Object? role = null,Object? locationIds = freezed,Object? active = null,}) {
  return _then(_Membership(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,restaurantId: null == restaurantId ? _self.restaurantId : restaurantId // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as MemberRole,locationIds: freezed == locationIds ? _self._locationIds : locationIds // ignore: cast_nullable_to_non_nullable
as List<String>?,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
