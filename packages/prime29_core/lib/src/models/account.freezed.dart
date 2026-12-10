// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Profile {

 String get id; String? get fullName; String? get phone; String? get email; DateTime? get birthday; String? get avatarUrl; bool get marketingPush; bool get marketingEmail; bool get marketingSms; bool get smsTransactional;
/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProfileCopyWith<Profile> get copyWith => _$ProfileCopyWithImpl<Profile>(this as Profile, _$identity);

  /// Serializes this Profile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Profile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Profile&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.fullName, _this.fullName) || other.fullName == _this.fullName)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.birthday, _this.birthday) || other.birthday == _this.birthday)&&(identical(other.avatarUrl, _this.avatarUrl) || other.avatarUrl == _this.avatarUrl)&&(identical(other.marketingPush, _this.marketingPush) || other.marketingPush == _this.marketingPush)&&(identical(other.marketingEmail, _this.marketingEmail) || other.marketingEmail == _this.marketingEmail)&&(identical(other.marketingSms, _this.marketingSms) || other.marketingSms == _this.marketingSms)&&(identical(other.smsTransactional, _this.smsTransactional) || other.smsTransactional == _this.smsTransactional));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Profile;
  return Object.hash(runtimeType,_this.id,_this.fullName,_this.phone,_this.email,_this.birthday,_this.avatarUrl,_this.marketingPush,_this.marketingEmail,_this.marketingSms,_this.smsTransactional);
}

@override
String toString() {
  final _this = this as Profile;
  return 'Profile(id: ${_this.id}, fullName: ${_this.fullName}, phone: ${_this.phone}, email: ${_this.email}, birthday: ${_this.birthday}, avatarUrl: ${_this.avatarUrl}, marketingPush: ${_this.marketingPush}, marketingEmail: ${_this.marketingEmail}, marketingSms: ${_this.marketingSms}, smsTransactional: ${_this.smsTransactional})';
}


}

/// @nodoc
abstract mixin class $ProfileCopyWith<$Res>  {
  factory $ProfileCopyWith(Profile value, $Res Function(Profile) _then) = _$ProfileCopyWithImpl;
@useResult
$Res call({
 String id, String? fullName, String? phone, String? email, DateTime? birthday, String? avatarUrl, bool marketingPush, bool marketingEmail, bool marketingSms, bool smsTransactional
});




}
/// @nodoc
class _$ProfileCopyWithImpl<$Res>
    implements $ProfileCopyWith<$Res> {
  _$ProfileCopyWithImpl(this._self, this._then);

  final Profile _self;
  final $Res Function(Profile) _then;

/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? fullName = freezed,Object? phone = freezed,Object? email = freezed,Object? birthday = freezed,Object? avatarUrl = freezed,Object? marketingPush = null,Object? marketingEmail = null,Object? marketingSms = null,Object? smsTransactional = null,}) {
  return _then(Profile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,birthday: freezed == birthday ? _self.birthday : birthday // ignore: cast_nullable_to_non_nullable
as DateTime?,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,marketingPush: null == marketingPush ? _self.marketingPush : marketingPush // ignore: cast_nullable_to_non_nullable
as bool,marketingEmail: null == marketingEmail ? _self.marketingEmail : marketingEmail // ignore: cast_nullable_to_non_nullable
as bool,marketingSms: null == marketingSms ? _self.marketingSms : marketingSms // ignore: cast_nullable_to_non_nullable
as bool,smsTransactional: null == smsTransactional ? _self.smsTransactional : smsTransactional // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Profile].
extension ProfilePatterns on Profile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Profile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Profile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Profile value)  $default,){
final _that = this;
switch (_that) {
case _Profile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Profile value)?  $default,){
final _that = this;
switch (_that) {
case _Profile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? fullName,  String? phone,  String? email,  DateTime? birthday,  String? avatarUrl,  bool marketingPush,  bool marketingEmail,  bool marketingSms,  bool smsTransactional)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Profile() when $default != null:
return $default(_that.id,_that.fullName,_that.phone,_that.email,_that.birthday,_that.avatarUrl,_that.marketingPush,_that.marketingEmail,_that.marketingSms,_that.smsTransactional);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? fullName,  String? phone,  String? email,  DateTime? birthday,  String? avatarUrl,  bool marketingPush,  bool marketingEmail,  bool marketingSms,  bool smsTransactional)  $default,) {final _that = this;
switch (_that) {
case _Profile():
return $default(_that.id,_that.fullName,_that.phone,_that.email,_that.birthday,_that.avatarUrl,_that.marketingPush,_that.marketingEmail,_that.marketingSms,_that.smsTransactional);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? fullName,  String? phone,  String? email,  DateTime? birthday,  String? avatarUrl,  bool marketingPush,  bool marketingEmail,  bool marketingSms,  bool smsTransactional)?  $default,) {final _that = this;
switch (_that) {
case _Profile() when $default != null:
return $default(_that.id,_that.fullName,_that.phone,_that.email,_that.birthday,_that.avatarUrl,_that.marketingPush,_that.marketingEmail,_that.marketingSms,_that.smsTransactional);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Profile extends Profile {
  const _Profile({required this.id, this.fullName, this.phone, this.email, this.birthday, this.avatarUrl, this.marketingPush = false, this.marketingEmail = false, this.marketingSms = false, this.smsTransactional = false}): super._();
  factory _Profile.fromJson(Map<String, dynamic> json) => _$ProfileFromJson(json);

@override final  String id;
@override final  String? fullName;
@override final  String? phone;
@override final  String? email;
@override final  DateTime? birthday;
@override final  String? avatarUrl;
@override@JsonKey() final  bool marketingPush;
@override@JsonKey() final  bool marketingEmail;
@override@JsonKey() final  bool marketingSms;
@override@JsonKey() final  bool smsTransactional;

/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProfileCopyWith<_Profile> get copyWith => __$ProfileCopyWithImpl<_Profile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProfileToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Profile&&(identical(other.id, id) || other.id == id)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.email, email) || other.email == email)&&(identical(other.birthday, birthday) || other.birthday == birthday)&&(identical(other.avatarUrl, avatarUrl) || other.avatarUrl == avatarUrl)&&(identical(other.marketingPush, marketingPush) || other.marketingPush == marketingPush)&&(identical(other.marketingEmail, marketingEmail) || other.marketingEmail == marketingEmail)&&(identical(other.marketingSms, marketingSms) || other.marketingSms == marketingSms)&&(identical(other.smsTransactional, smsTransactional) || other.smsTransactional == smsTransactional));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,fullName,phone,email,birthday,avatarUrl,marketingPush,marketingEmail,marketingSms,smsTransactional);
}

@override
String toString() {
    return 'Profile(id: $id, fullName: $fullName, phone: $phone, email: $email, birthday: $birthday, avatarUrl: $avatarUrl, marketingPush: $marketingPush, marketingEmail: $marketingEmail, marketingSms: $marketingSms, smsTransactional: $smsTransactional)';
}


}

/// @nodoc
abstract mixin class _$ProfileCopyWith<$Res> implements $ProfileCopyWith<$Res> {
  factory _$ProfileCopyWith(_Profile value, $Res Function(_Profile) _then) = __$ProfileCopyWithImpl;
@override @useResult
$Res call({
 String id, String? fullName, String? phone, String? email, DateTime? birthday, String? avatarUrl, bool marketingPush, bool marketingEmail, bool marketingSms, bool smsTransactional
});




}
/// @nodoc
class __$ProfileCopyWithImpl<$Res>
    implements _$ProfileCopyWith<$Res> {
  __$ProfileCopyWithImpl(this._self, this._then);

  final _Profile _self;
  final $Res Function(_Profile) _then;

/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? fullName = freezed,Object? phone = freezed,Object? email = freezed,Object? birthday = freezed,Object? avatarUrl = freezed,Object? marketingPush = null,Object? marketingEmail = null,Object? marketingSms = null,Object? smsTransactional = null,}) {
  return _then(_Profile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,birthday: freezed == birthday ? _self.birthday : birthday // ignore: cast_nullable_to_non_nullable
as DateTime?,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,marketingPush: null == marketingPush ? _self.marketingPush : marketingPush // ignore: cast_nullable_to_non_nullable
as bool,marketingEmail: null == marketingEmail ? _self.marketingEmail : marketingEmail // ignore: cast_nullable_to_non_nullable
as bool,marketingSms: null == marketingSms ? _self.marketingSms : marketingSms // ignore: cast_nullable_to_non_nullable
as bool,smsTransactional: null == smsTransactional ? _self.smsTransactional : smsTransactional // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Address {

 String get id; String get line1; String get city; String get state; String get zip; String get label; String? get line2; double? get lat; double? get lng; String? get instructions; DropoffType get dropoffType; bool get isDefault;
/// Create a copy of Address
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddressCopyWith<Address> get copyWith => _$AddressCopyWithImpl<Address>(this as Address, _$identity);

  /// Serializes this Address to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Address;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Address&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.line1, _this.line1) || other.line1 == _this.line1)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.zip, _this.zip) || other.zip == _this.zip)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.line2, _this.line2) || other.line2 == _this.line2)&&(identical(other.lat, _this.lat) || other.lat == _this.lat)&&(identical(other.lng, _this.lng) || other.lng == _this.lng)&&(identical(other.instructions, _this.instructions) || other.instructions == _this.instructions)&&(identical(other.dropoffType, _this.dropoffType) || other.dropoffType == _this.dropoffType)&&(identical(other.isDefault, _this.isDefault) || other.isDefault == _this.isDefault));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Address;
  return Object.hash(runtimeType,_this.id,_this.line1,_this.city,_this.state,_this.zip,_this.label,_this.line2,_this.lat,_this.lng,_this.instructions,_this.dropoffType,_this.isDefault);
}

@override
String toString() {
  final _this = this as Address;
  return 'Address(id: ${_this.id}, line1: ${_this.line1}, city: ${_this.city}, state: ${_this.state}, zip: ${_this.zip}, label: ${_this.label}, line2: ${_this.line2}, lat: ${_this.lat}, lng: ${_this.lng}, instructions: ${_this.instructions}, dropoffType: ${_this.dropoffType}, isDefault: ${_this.isDefault})';
}


}

/// @nodoc
abstract mixin class $AddressCopyWith<$Res>  {
  factory $AddressCopyWith(Address value, $Res Function(Address) _then) = _$AddressCopyWithImpl;
@useResult
$Res call({
 String id, String line1, String city, String state, String zip, String label, String? line2, double? lat, double? lng, String? instructions, DropoffType dropoffType, bool isDefault
});




}
/// @nodoc
class _$AddressCopyWithImpl<$Res>
    implements $AddressCopyWith<$Res> {
  _$AddressCopyWithImpl(this._self, this._then);

  final Address _self;
  final $Res Function(Address) _then;

/// Create a copy of Address
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? line1 = null,Object? city = null,Object? state = null,Object? zip = null,Object? label = null,Object? line2 = freezed,Object? lat = freezed,Object? lng = freezed,Object? instructions = freezed,Object? dropoffType = null,Object? isDefault = null,}) {
  return _then(Address(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,line1: null == line1 ? _self.line1 : line1 // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,zip: null == zip ? _self.zip : zip // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,line2: freezed == line2 ? _self.line2 : line2 // ignore: cast_nullable_to_non_nullable
as String?,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,instructions: freezed == instructions ? _self.instructions : instructions // ignore: cast_nullable_to_non_nullable
as String?,dropoffType: null == dropoffType ? _self.dropoffType : dropoffType // ignore: cast_nullable_to_non_nullable
as DropoffType,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Address].
extension AddressPatterns on Address {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Address value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Address() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Address value)  $default,){
final _that = this;
switch (_that) {
case _Address():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Address value)?  $default,){
final _that = this;
switch (_that) {
case _Address() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String line1,  String city,  String state,  String zip,  String label,  String? line2,  double? lat,  double? lng,  String? instructions,  DropoffType dropoffType,  bool isDefault)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Address() when $default != null:
return $default(_that.id,_that.line1,_that.city,_that.state,_that.zip,_that.label,_that.line2,_that.lat,_that.lng,_that.instructions,_that.dropoffType,_that.isDefault);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String line1,  String city,  String state,  String zip,  String label,  String? line2,  double? lat,  double? lng,  String? instructions,  DropoffType dropoffType,  bool isDefault)  $default,) {final _that = this;
switch (_that) {
case _Address():
return $default(_that.id,_that.line1,_that.city,_that.state,_that.zip,_that.label,_that.line2,_that.lat,_that.lng,_that.instructions,_that.dropoffType,_that.isDefault);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String line1,  String city,  String state,  String zip,  String label,  String? line2,  double? lat,  double? lng,  String? instructions,  DropoffType dropoffType,  bool isDefault)?  $default,) {final _that = this;
switch (_that) {
case _Address() when $default != null:
return $default(_that.id,_that.line1,_that.city,_that.state,_that.zip,_that.label,_that.line2,_that.lat,_that.lng,_that.instructions,_that.dropoffType,_that.isDefault);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Address extends Address {
  const _Address({required this.id, required this.line1, required this.city, required this.state, required this.zip, this.label = 'Home', this.line2, this.lat, this.lng, this.instructions, this.dropoffType = DropoffType.leaveAtDoor, this.isDefault = false}): super._();
  factory _Address.fromJson(Map<String, dynamic> json) => _$AddressFromJson(json);

@override final  String id;
@override final  String line1;
@override final  String city;
@override final  String state;
@override final  String zip;
@override@JsonKey() final  String label;
@override final  String? line2;
@override final  double? lat;
@override final  double? lng;
@override final  String? instructions;
@override@JsonKey() final  DropoffType dropoffType;
@override@JsonKey() final  bool isDefault;

/// Create a copy of Address
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddressCopyWith<_Address> get copyWith => __$AddressCopyWithImpl<_Address>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AddressToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Address&&(identical(other.id, id) || other.id == id)&&(identical(other.line1, line1) || other.line1 == line1)&&(identical(other.city, city) || other.city == city)&&(identical(other.state, state) || other.state == state)&&(identical(other.zip, zip) || other.zip == zip)&&(identical(other.label, label) || other.label == label)&&(identical(other.line2, line2) || other.line2 == line2)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng)&&(identical(other.instructions, instructions) || other.instructions == instructions)&&(identical(other.dropoffType, dropoffType) || other.dropoffType == dropoffType)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,line1,city,state,zip,label,line2,lat,lng,instructions,dropoffType,isDefault);
}

@override
String toString() {
    return 'Address(id: $id, line1: $line1, city: $city, state: $state, zip: $zip, label: $label, line2: $line2, lat: $lat, lng: $lng, instructions: $instructions, dropoffType: $dropoffType, isDefault: $isDefault)';
}


}

/// @nodoc
abstract mixin class _$AddressCopyWith<$Res> implements $AddressCopyWith<$Res> {
  factory _$AddressCopyWith(_Address value, $Res Function(_Address) _then) = __$AddressCopyWithImpl;
@override @useResult
$Res call({
 String id, String line1, String city, String state, String zip, String label, String? line2, double? lat, double? lng, String? instructions, DropoffType dropoffType, bool isDefault
});




}
/// @nodoc
class __$AddressCopyWithImpl<$Res>
    implements _$AddressCopyWith<$Res> {
  __$AddressCopyWithImpl(this._self, this._then);

  final _Address _self;
  final $Res Function(_Address) _then;

/// Create a copy of Address
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? line1 = null,Object? city = null,Object? state = null,Object? zip = null,Object? label = null,Object? line2 = freezed,Object? lat = freezed,Object? lng = freezed,Object? instructions = freezed,Object? dropoffType = null,Object? isDefault = null,}) {
  return _then(_Address(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,line1: null == line1 ? _self.line1 : line1 // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,zip: null == zip ? _self.zip : zip // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,line2: freezed == line2 ? _self.line2 : line2 // ignore: cast_nullable_to_non_nullable
as String?,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,instructions: freezed == instructions ? _self.instructions : instructions // ignore: cast_nullable_to_non_nullable
as String?,dropoffType: null == dropoffType ? _self.dropoffType : dropoffType // ignore: cast_nullable_to_non_nullable
as DropoffType,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$LoyaltyBalance {

 String get accountId; String get programId; int get available; int get pending; int get reserved; int get earned12m;
/// Create a copy of LoyaltyBalance
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoyaltyBalanceCopyWith<LoyaltyBalance> get copyWith => _$LoyaltyBalanceCopyWithImpl<LoyaltyBalance>(this as LoyaltyBalance, _$identity);

  /// Serializes this LoyaltyBalance to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as LoyaltyBalance;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoyaltyBalance&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.programId, _this.programId) || other.programId == _this.programId)&&(identical(other.available, _this.available) || other.available == _this.available)&&(identical(other.pending, _this.pending) || other.pending == _this.pending)&&(identical(other.reserved, _this.reserved) || other.reserved == _this.reserved)&&(identical(other.earned12m, _this.earned12m) || other.earned12m == _this.earned12m));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as LoyaltyBalance;
  return Object.hash(runtimeType,_this.accountId,_this.programId,_this.available,_this.pending,_this.reserved,_this.earned12m);
}

@override
String toString() {
  final _this = this as LoyaltyBalance;
  return 'LoyaltyBalance(accountId: ${_this.accountId}, programId: ${_this.programId}, available: ${_this.available}, pending: ${_this.pending}, reserved: ${_this.reserved}, earned12m: ${_this.earned12m})';
}


}

/// @nodoc
abstract mixin class $LoyaltyBalanceCopyWith<$Res>  {
  factory $LoyaltyBalanceCopyWith(LoyaltyBalance value, $Res Function(LoyaltyBalance) _then) = _$LoyaltyBalanceCopyWithImpl;
@useResult
$Res call({
 String accountId, String programId, int available, int pending, int reserved, int earned12m
});




}
/// @nodoc
class _$LoyaltyBalanceCopyWithImpl<$Res>
    implements $LoyaltyBalanceCopyWith<$Res> {
  _$LoyaltyBalanceCopyWithImpl(this._self, this._then);

  final LoyaltyBalance _self;
  final $Res Function(LoyaltyBalance) _then;

/// Create a copy of LoyaltyBalance
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accountId = null,Object? programId = null,Object? available = null,Object? pending = null,Object? reserved = null,Object? earned12m = null,}) {
  return _then(LoyaltyBalance(
accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,programId: null == programId ? _self.programId : programId // ignore: cast_nullable_to_non_nullable
as String,available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as int,pending: null == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as int,reserved: null == reserved ? _self.reserved : reserved // ignore: cast_nullable_to_non_nullable
as int,earned12m: null == earned12m ? _self.earned12m : earned12m // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [LoyaltyBalance].
extension LoyaltyBalancePatterns on LoyaltyBalance {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoyaltyBalance value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoyaltyBalance() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoyaltyBalance value)  $default,){
final _that = this;
switch (_that) {
case _LoyaltyBalance():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoyaltyBalance value)?  $default,){
final _that = this;
switch (_that) {
case _LoyaltyBalance() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String accountId,  String programId,  int available,  int pending,  int reserved,  int earned12m)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoyaltyBalance() when $default != null:
return $default(_that.accountId,_that.programId,_that.available,_that.pending,_that.reserved,_that.earned12m);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String accountId,  String programId,  int available,  int pending,  int reserved,  int earned12m)  $default,) {final _that = this;
switch (_that) {
case _LoyaltyBalance():
return $default(_that.accountId,_that.programId,_that.available,_that.pending,_that.reserved,_that.earned12m);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String accountId,  String programId,  int available,  int pending,  int reserved,  int earned12m)?  $default,) {final _that = this;
switch (_that) {
case _LoyaltyBalance() when $default != null:
return $default(_that.accountId,_that.programId,_that.available,_that.pending,_that.reserved,_that.earned12m);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LoyaltyBalance implements LoyaltyBalance {
  const _LoyaltyBalance({required this.accountId, required this.programId, this.available = 0, this.pending = 0, this.reserved = 0, this.earned12m = 0});
  factory _LoyaltyBalance.fromJson(Map<String, dynamic> json) => _$LoyaltyBalanceFromJson(json);

@override final  String accountId;
@override final  String programId;
@override@JsonKey() final  int available;
@override@JsonKey() final  int pending;
@override@JsonKey() final  int reserved;
@override@JsonKey() final  int earned12m;

/// Create a copy of LoyaltyBalance
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoyaltyBalanceCopyWith<_LoyaltyBalance> get copyWith => __$LoyaltyBalanceCopyWithImpl<_LoyaltyBalance>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LoyaltyBalanceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoyaltyBalance&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.programId, programId) || other.programId == programId)&&(identical(other.available, available) || other.available == available)&&(identical(other.pending, pending) || other.pending == pending)&&(identical(other.reserved, reserved) || other.reserved == reserved)&&(identical(other.earned12m, earned12m) || other.earned12m == earned12m));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,accountId,programId,available,pending,reserved,earned12m);
}

@override
String toString() {
    return 'LoyaltyBalance(accountId: $accountId, programId: $programId, available: $available, pending: $pending, reserved: $reserved, earned12m: $earned12m)';
}


}

/// @nodoc
abstract mixin class _$LoyaltyBalanceCopyWith<$Res> implements $LoyaltyBalanceCopyWith<$Res> {
  factory _$LoyaltyBalanceCopyWith(_LoyaltyBalance value, $Res Function(_LoyaltyBalance) _then) = __$LoyaltyBalanceCopyWithImpl;
@override @useResult
$Res call({
 String accountId, String programId, int available, int pending, int reserved, int earned12m
});




}
/// @nodoc
class __$LoyaltyBalanceCopyWithImpl<$Res>
    implements _$LoyaltyBalanceCopyWith<$Res> {
  __$LoyaltyBalanceCopyWithImpl(this._self, this._then);

  final _LoyaltyBalance _self;
  final $Res Function(_LoyaltyBalance) _then;

/// Create a copy of LoyaltyBalance
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accountId = null,Object? programId = null,Object? available = null,Object? pending = null,Object? reserved = null,Object? earned12m = null,}) {
  return _then(_LoyaltyBalance(
accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,programId: null == programId ? _self.programId : programId // ignore: cast_nullable_to_non_nullable
as String,available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as int,pending: null == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as int,reserved: null == reserved ? _self.reserved : reserved // ignore: cast_nullable_to_non_nullable
as int,earned12m: null == earned12m ? _self.earned12m : earned12m // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$Reward {

 String get id; String get programId; String get name; int get pointsCost; RewardType get type; String? get description; String? get imagePath; String? get itemId; int get value; int get minSubtotalCents; String? get tierId;
/// Create a copy of Reward
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RewardCopyWith<Reward> get copyWith => _$RewardCopyWithImpl<Reward>(this as Reward, _$identity);

  /// Serializes this Reward to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Reward;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Reward&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.programId, _this.programId) || other.programId == _this.programId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.pointsCost, _this.pointsCost) || other.pointsCost == _this.pointsCost)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.imagePath, _this.imagePath) || other.imagePath == _this.imagePath)&&(identical(other.itemId, _this.itemId) || other.itemId == _this.itemId)&&(identical(other.value, _this.value) || other.value == _this.value)&&(identical(other.minSubtotalCents, _this.minSubtotalCents) || other.minSubtotalCents == _this.minSubtotalCents)&&(identical(other.tierId, _this.tierId) || other.tierId == _this.tierId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Reward;
  return Object.hash(runtimeType,_this.id,_this.programId,_this.name,_this.pointsCost,_this.type,_this.description,_this.imagePath,_this.itemId,_this.value,_this.minSubtotalCents,_this.tierId);
}

@override
String toString() {
  final _this = this as Reward;
  return 'Reward(id: ${_this.id}, programId: ${_this.programId}, name: ${_this.name}, pointsCost: ${_this.pointsCost}, type: ${_this.type}, description: ${_this.description}, imagePath: ${_this.imagePath}, itemId: ${_this.itemId}, value: ${_this.value}, minSubtotalCents: ${_this.minSubtotalCents}, tierId: ${_this.tierId})';
}


}

/// @nodoc
abstract mixin class $RewardCopyWith<$Res>  {
  factory $RewardCopyWith(Reward value, $Res Function(Reward) _then) = _$RewardCopyWithImpl;
@useResult
$Res call({
 String id, String programId, String name, int pointsCost, RewardType type, String? description, String? imagePath, String? itemId, int value, int minSubtotalCents, String? tierId
});




}
/// @nodoc
class _$RewardCopyWithImpl<$Res>
    implements $RewardCopyWith<$Res> {
  _$RewardCopyWithImpl(this._self, this._then);

  final Reward _self;
  final $Res Function(Reward) _then;

/// Create a copy of Reward
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? programId = null,Object? name = null,Object? pointsCost = null,Object? type = null,Object? description = freezed,Object? imagePath = freezed,Object? itemId = freezed,Object? value = null,Object? minSubtotalCents = null,Object? tierId = freezed,}) {
  return _then(Reward(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,programId: null == programId ? _self.programId : programId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,pointsCost: null == pointsCost ? _self.pointsCost : pointsCost // ignore: cast_nullable_to_non_nullable
as int,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as RewardType,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,imagePath: freezed == imagePath ? _self.imagePath : imagePath // ignore: cast_nullable_to_non_nullable
as String?,itemId: freezed == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String?,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as int,minSubtotalCents: null == minSubtotalCents ? _self.minSubtotalCents : minSubtotalCents // ignore: cast_nullable_to_non_nullable
as int,tierId: freezed == tierId ? _self.tierId : tierId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Reward].
extension RewardPatterns on Reward {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Reward value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Reward() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Reward value)  $default,){
final _that = this;
switch (_that) {
case _Reward():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Reward value)?  $default,){
final _that = this;
switch (_that) {
case _Reward() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String programId,  String name,  int pointsCost,  RewardType type,  String? description,  String? imagePath,  String? itemId,  int value,  int minSubtotalCents,  String? tierId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Reward() when $default != null:
return $default(_that.id,_that.programId,_that.name,_that.pointsCost,_that.type,_that.description,_that.imagePath,_that.itemId,_that.value,_that.minSubtotalCents,_that.tierId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String programId,  String name,  int pointsCost,  RewardType type,  String? description,  String? imagePath,  String? itemId,  int value,  int minSubtotalCents,  String? tierId)  $default,) {final _that = this;
switch (_that) {
case _Reward():
return $default(_that.id,_that.programId,_that.name,_that.pointsCost,_that.type,_that.description,_that.imagePath,_that.itemId,_that.value,_that.minSubtotalCents,_that.tierId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String programId,  String name,  int pointsCost,  RewardType type,  String? description,  String? imagePath,  String? itemId,  int value,  int minSubtotalCents,  String? tierId)?  $default,) {final _that = this;
switch (_that) {
case _Reward() when $default != null:
return $default(_that.id,_that.programId,_that.name,_that.pointsCost,_that.type,_that.description,_that.imagePath,_that.itemId,_that.value,_that.minSubtotalCents,_that.tierId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Reward implements Reward {
  const _Reward({required this.id, required this.programId, required this.name, required this.pointsCost, required this.type, this.description, this.imagePath, this.itemId, this.value = 0, this.minSubtotalCents = 0, this.tierId});
  factory _Reward.fromJson(Map<String, dynamic> json) => _$RewardFromJson(json);

@override final  String id;
@override final  String programId;
@override final  String name;
@override final  int pointsCost;
@override final  RewardType type;
@override final  String? description;
@override final  String? imagePath;
@override final  String? itemId;
@override@JsonKey() final  int value;
@override@JsonKey() final  int minSubtotalCents;
@override final  String? tierId;

/// Create a copy of Reward
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RewardCopyWith<_Reward> get copyWith => __$RewardCopyWithImpl<_Reward>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RewardToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Reward&&(identical(other.id, id) || other.id == id)&&(identical(other.programId, programId) || other.programId == programId)&&(identical(other.name, name) || other.name == name)&&(identical(other.pointsCost, pointsCost) || other.pointsCost == pointsCost)&&(identical(other.type, type) || other.type == type)&&(identical(other.description, description) || other.description == description)&&(identical(other.imagePath, imagePath) || other.imagePath == imagePath)&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.value, value) || other.value == value)&&(identical(other.minSubtotalCents, minSubtotalCents) || other.minSubtotalCents == minSubtotalCents)&&(identical(other.tierId, tierId) || other.tierId == tierId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,programId,name,pointsCost,type,description,imagePath,itemId,value,minSubtotalCents,tierId);
}

@override
String toString() {
    return 'Reward(id: $id, programId: $programId, name: $name, pointsCost: $pointsCost, type: $type, description: $description, imagePath: $imagePath, itemId: $itemId, value: $value, minSubtotalCents: $minSubtotalCents, tierId: $tierId)';
}


}

/// @nodoc
abstract mixin class _$RewardCopyWith<$Res> implements $RewardCopyWith<$Res> {
  factory _$RewardCopyWith(_Reward value, $Res Function(_Reward) _then) = __$RewardCopyWithImpl;
@override @useResult
$Res call({
 String id, String programId, String name, int pointsCost, RewardType type, String? description, String? imagePath, String? itemId, int value, int minSubtotalCents, String? tierId
});




}
/// @nodoc
class __$RewardCopyWithImpl<$Res>
    implements _$RewardCopyWith<$Res> {
  __$RewardCopyWithImpl(this._self, this._then);

  final _Reward _self;
  final $Res Function(_Reward) _then;

/// Create a copy of Reward
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? programId = null,Object? name = null,Object? pointsCost = null,Object? type = null,Object? description = freezed,Object? imagePath = freezed,Object? itemId = freezed,Object? value = null,Object? minSubtotalCents = null,Object? tierId = freezed,}) {
  return _then(_Reward(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,programId: null == programId ? _self.programId : programId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,pointsCost: null == pointsCost ? _self.pointsCost : pointsCost // ignore: cast_nullable_to_non_nullable
as int,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as RewardType,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,imagePath: freezed == imagePath ? _self.imagePath : imagePath // ignore: cast_nullable_to_non_nullable
as String?,itemId: freezed == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String?,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as int,minSubtotalCents: null == minSubtotalCents ? _self.minSubtotalCents : minSubtotalCents // ignore: cast_nullable_to_non_nullable
as int,tierId: freezed == tierId ? _self.tierId : tierId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
