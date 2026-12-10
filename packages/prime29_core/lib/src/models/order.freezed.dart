// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'order.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Order {

 String get id; String get shortCode; String get restaurantId; String get locationId; FulfillmentMode get mode; OrderStatus get status; DateTime get createdAt; DateTime? get scheduledFor; DateTime? get promisedAt; DateTime? get acceptedAt; DateTime? get readyAt; DateTime? get completedAt; String? get instructions; int get subtotalCents; int get discountCents; int get deliveryFeeCents; int get serviceFeeCents; int get otherFeesCents; int get taxCents; int get tipCents; int get totalCents; int get refundedCents; int get pointsEarned; String? get deliveryTrackingUrl;/// Courier state from DoorDash/Uber (assigned, picked_up, failed…).
 String? get deliveryStatus;/// in_house, doordash or uber (set once a courier is requested).
 String? get deliveryProvider;/// Toast sync state: not_applicable, pending, synced, failed, voided,
/// manual (P7.5).
 String? get posSyncStatus; String? get cancelReason; DateTime? get arrivedAt; String? get paymentStatus; Map<String, dynamic>? get addressSnapshot; Map<String, dynamic>? get curbsideDetails; Map<String, dynamic>? get driverSnapshot; Map<String, dynamic>? get customerSnapshot;/// Minutes the store quoted when accepting.
 int? get prepMinutes;/// Set when the guest is a loyalty member of this restaurant.
 String? get loyaltyAccountId; List<OrderItem> get orderItems;
/// Create a copy of Order
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrderCopyWith<Order> get copyWith => _$OrderCopyWithImpl<Order>(this as Order, _$identity);

  /// Serializes this Order to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Order;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Order&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.shortCode, _this.shortCode) || other.shortCode == _this.shortCode)&&(identical(other.restaurantId, _this.restaurantId) || other.restaurantId == _this.restaurantId)&&(identical(other.locationId, _this.locationId) || other.locationId == _this.locationId)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.scheduledFor, _this.scheduledFor) || other.scheduledFor == _this.scheduledFor)&&(identical(other.promisedAt, _this.promisedAt) || other.promisedAt == _this.promisedAt)&&(identical(other.acceptedAt, _this.acceptedAt) || other.acceptedAt == _this.acceptedAt)&&(identical(other.readyAt, _this.readyAt) || other.readyAt == _this.readyAt)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt)&&(identical(other.instructions, _this.instructions) || other.instructions == _this.instructions)&&(identical(other.subtotalCents, _this.subtotalCents) || other.subtotalCents == _this.subtotalCents)&&(identical(other.discountCents, _this.discountCents) || other.discountCents == _this.discountCents)&&(identical(other.deliveryFeeCents, _this.deliveryFeeCents) || other.deliveryFeeCents == _this.deliveryFeeCents)&&(identical(other.serviceFeeCents, _this.serviceFeeCents) || other.serviceFeeCents == _this.serviceFeeCents)&&(identical(other.otherFeesCents, _this.otherFeesCents) || other.otherFeesCents == _this.otherFeesCents)&&(identical(other.taxCents, _this.taxCents) || other.taxCents == _this.taxCents)&&(identical(other.tipCents, _this.tipCents) || other.tipCents == _this.tipCents)&&(identical(other.totalCents, _this.totalCents) || other.totalCents == _this.totalCents)&&(identical(other.refundedCents, _this.refundedCents) || other.refundedCents == _this.refundedCents)&&(identical(other.pointsEarned, _this.pointsEarned) || other.pointsEarned == _this.pointsEarned)&&(identical(other.deliveryTrackingUrl, _this.deliveryTrackingUrl) || other.deliveryTrackingUrl == _this.deliveryTrackingUrl)&&(identical(other.deliveryStatus, _this.deliveryStatus) || other.deliveryStatus == _this.deliveryStatus)&&(identical(other.deliveryProvider, _this.deliveryProvider) || other.deliveryProvider == _this.deliveryProvider)&&(identical(other.posSyncStatus, _this.posSyncStatus) || other.posSyncStatus == _this.posSyncStatus)&&(identical(other.cancelReason, _this.cancelReason) || other.cancelReason == _this.cancelReason)&&(identical(other.arrivedAt, _this.arrivedAt) || other.arrivedAt == _this.arrivedAt)&&(identical(other.paymentStatus, _this.paymentStatus) || other.paymentStatus == _this.paymentStatus)&&const DeepCollectionEquality().equals(other.addressSnapshot, _this.addressSnapshot)&&const DeepCollectionEquality().equals(other.curbsideDetails, _this.curbsideDetails)&&const DeepCollectionEquality().equals(other.driverSnapshot, _this.driverSnapshot)&&const DeepCollectionEquality().equals(other.customerSnapshot, _this.customerSnapshot)&&(identical(other.prepMinutes, _this.prepMinutes) || other.prepMinutes == _this.prepMinutes)&&(identical(other.loyaltyAccountId, _this.loyaltyAccountId) || other.loyaltyAccountId == _this.loyaltyAccountId)&&const DeepCollectionEquality().equals(other.orderItems, _this.orderItems));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Order;
  return Object.hashAll([runtimeType,_this.id,_this.shortCode,_this.restaurantId,_this.locationId,_this.mode,_this.status,_this.createdAt,_this.scheduledFor,_this.promisedAt,_this.acceptedAt,_this.readyAt,_this.completedAt,_this.instructions,_this.subtotalCents,_this.discountCents,_this.deliveryFeeCents,_this.serviceFeeCents,_this.otherFeesCents,_this.taxCents,_this.tipCents,_this.totalCents,_this.refundedCents,_this.pointsEarned,_this.deliveryTrackingUrl,_this.deliveryStatus,_this.deliveryProvider,_this.posSyncStatus,_this.cancelReason,_this.arrivedAt,_this.paymentStatus,const DeepCollectionEquality().hash(_this.addressSnapshot),const DeepCollectionEquality().hash(_this.curbsideDetails),const DeepCollectionEquality().hash(_this.driverSnapshot),const DeepCollectionEquality().hash(_this.customerSnapshot),_this.prepMinutes,_this.loyaltyAccountId,const DeepCollectionEquality().hash(_this.orderItems)]);
}

@override
String toString() {
  final _this = this as Order;
  return 'Order(id: ${_this.id}, shortCode: ${_this.shortCode}, restaurantId: ${_this.restaurantId}, locationId: ${_this.locationId}, mode: ${_this.mode}, status: ${_this.status}, createdAt: ${_this.createdAt}, scheduledFor: ${_this.scheduledFor}, promisedAt: ${_this.promisedAt}, acceptedAt: ${_this.acceptedAt}, readyAt: ${_this.readyAt}, completedAt: ${_this.completedAt}, instructions: ${_this.instructions}, subtotalCents: ${_this.subtotalCents}, discountCents: ${_this.discountCents}, deliveryFeeCents: ${_this.deliveryFeeCents}, serviceFeeCents: ${_this.serviceFeeCents}, otherFeesCents: ${_this.otherFeesCents}, taxCents: ${_this.taxCents}, tipCents: ${_this.tipCents}, totalCents: ${_this.totalCents}, refundedCents: ${_this.refundedCents}, pointsEarned: ${_this.pointsEarned}, deliveryTrackingUrl: ${_this.deliveryTrackingUrl}, deliveryStatus: ${_this.deliveryStatus}, deliveryProvider: ${_this.deliveryProvider}, posSyncStatus: ${_this.posSyncStatus}, cancelReason: ${_this.cancelReason}, arrivedAt: ${_this.arrivedAt}, paymentStatus: ${_this.paymentStatus}, addressSnapshot: ${_this.addressSnapshot}, curbsideDetails: ${_this.curbsideDetails}, driverSnapshot: ${_this.driverSnapshot}, customerSnapshot: ${_this.customerSnapshot}, prepMinutes: ${_this.prepMinutes}, loyaltyAccountId: ${_this.loyaltyAccountId}, orderItems: ${_this.orderItems})';
}


}

/// @nodoc
abstract mixin class $OrderCopyWith<$Res>  {
  factory $OrderCopyWith(Order value, $Res Function(Order) _then) = _$OrderCopyWithImpl;
@useResult
$Res call({
 String id, String shortCode, String restaurantId, String locationId, FulfillmentMode mode, OrderStatus status, DateTime createdAt, DateTime? scheduledFor, DateTime? promisedAt, DateTime? acceptedAt, DateTime? readyAt, DateTime? completedAt, String? instructions, int subtotalCents, int discountCents, int deliveryFeeCents, int serviceFeeCents, int otherFeesCents, int taxCents, int tipCents, int totalCents, int refundedCents, int pointsEarned, String? deliveryTrackingUrl, String? deliveryStatus, String? deliveryProvider, String? posSyncStatus, String? cancelReason, DateTime? arrivedAt, String? paymentStatus, Map<String, dynamic>? addressSnapshot, Map<String, dynamic>? curbsideDetails, Map<String, dynamic>? driverSnapshot, Map<String, dynamic>? customerSnapshot, int? prepMinutes, String? loyaltyAccountId, List<OrderItem> orderItems
});




}
/// @nodoc
class _$OrderCopyWithImpl<$Res>
    implements $OrderCopyWith<$Res> {
  _$OrderCopyWithImpl(this._self, this._then);

  final Order _self;
  final $Res Function(Order) _then;

/// Create a copy of Order
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? shortCode = null,Object? restaurantId = null,Object? locationId = null,Object? mode = null,Object? status = null,Object? createdAt = null,Object? scheduledFor = freezed,Object? promisedAt = freezed,Object? acceptedAt = freezed,Object? readyAt = freezed,Object? completedAt = freezed,Object? instructions = freezed,Object? subtotalCents = null,Object? discountCents = null,Object? deliveryFeeCents = null,Object? serviceFeeCents = null,Object? otherFeesCents = null,Object? taxCents = null,Object? tipCents = null,Object? totalCents = null,Object? refundedCents = null,Object? pointsEarned = null,Object? deliveryTrackingUrl = freezed,Object? deliveryStatus = freezed,Object? deliveryProvider = freezed,Object? posSyncStatus = freezed,Object? cancelReason = freezed,Object? arrivedAt = freezed,Object? paymentStatus = freezed,Object? addressSnapshot = freezed,Object? curbsideDetails = freezed,Object? driverSnapshot = freezed,Object? customerSnapshot = freezed,Object? prepMinutes = freezed,Object? loyaltyAccountId = freezed,Object? orderItems = null,}) {
  return _then(Order(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,shortCode: null == shortCode ? _self.shortCode : shortCode // ignore: cast_nullable_to_non_nullable
as String,restaurantId: null == restaurantId ? _self.restaurantId : restaurantId // ignore: cast_nullable_to_non_nullable
as String,locationId: null == locationId ? _self.locationId : locationId // ignore: cast_nullable_to_non_nullable
as String,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as FulfillmentMode,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as OrderStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,scheduledFor: freezed == scheduledFor ? _self.scheduledFor : scheduledFor // ignore: cast_nullable_to_non_nullable
as DateTime?,promisedAt: freezed == promisedAt ? _self.promisedAt : promisedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,acceptedAt: freezed == acceptedAt ? _self.acceptedAt : acceptedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,readyAt: freezed == readyAt ? _self.readyAt : readyAt // ignore: cast_nullable_to_non_nullable
as DateTime?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,instructions: freezed == instructions ? _self.instructions : instructions // ignore: cast_nullable_to_non_nullable
as String?,subtotalCents: null == subtotalCents ? _self.subtotalCents : subtotalCents // ignore: cast_nullable_to_non_nullable
as int,discountCents: null == discountCents ? _self.discountCents : discountCents // ignore: cast_nullable_to_non_nullable
as int,deliveryFeeCents: null == deliveryFeeCents ? _self.deliveryFeeCents : deliveryFeeCents // ignore: cast_nullable_to_non_nullable
as int,serviceFeeCents: null == serviceFeeCents ? _self.serviceFeeCents : serviceFeeCents // ignore: cast_nullable_to_non_nullable
as int,otherFeesCents: null == otherFeesCents ? _self.otherFeesCents : otherFeesCents // ignore: cast_nullable_to_non_nullable
as int,taxCents: null == taxCents ? _self.taxCents : taxCents // ignore: cast_nullable_to_non_nullable
as int,tipCents: null == tipCents ? _self.tipCents : tipCents // ignore: cast_nullable_to_non_nullable
as int,totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,refundedCents: null == refundedCents ? _self.refundedCents : refundedCents // ignore: cast_nullable_to_non_nullable
as int,pointsEarned: null == pointsEarned ? _self.pointsEarned : pointsEarned // ignore: cast_nullable_to_non_nullable
as int,deliveryTrackingUrl: freezed == deliveryTrackingUrl ? _self.deliveryTrackingUrl : deliveryTrackingUrl // ignore: cast_nullable_to_non_nullable
as String?,deliveryStatus: freezed == deliveryStatus ? _self.deliveryStatus : deliveryStatus // ignore: cast_nullable_to_non_nullable
as String?,deliveryProvider: freezed == deliveryProvider ? _self.deliveryProvider : deliveryProvider // ignore: cast_nullable_to_non_nullable
as String?,posSyncStatus: freezed == posSyncStatus ? _self.posSyncStatus : posSyncStatus // ignore: cast_nullable_to_non_nullable
as String?,cancelReason: freezed == cancelReason ? _self.cancelReason : cancelReason // ignore: cast_nullable_to_non_nullable
as String?,arrivedAt: freezed == arrivedAt ? _self.arrivedAt : arrivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,paymentStatus: freezed == paymentStatus ? _self.paymentStatus : paymentStatus // ignore: cast_nullable_to_non_nullable
as String?,addressSnapshot: freezed == addressSnapshot ? _self.addressSnapshot : addressSnapshot // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,curbsideDetails: freezed == curbsideDetails ? _self.curbsideDetails : curbsideDetails // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,driverSnapshot: freezed == driverSnapshot ? _self.driverSnapshot : driverSnapshot // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,customerSnapshot: freezed == customerSnapshot ? _self.customerSnapshot : customerSnapshot // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,prepMinutes: freezed == prepMinutes ? _self.prepMinutes : prepMinutes // ignore: cast_nullable_to_non_nullable
as int?,loyaltyAccountId: freezed == loyaltyAccountId ? _self.loyaltyAccountId : loyaltyAccountId // ignore: cast_nullable_to_non_nullable
as String?,orderItems: null == orderItems ? _self.orderItems : orderItems // ignore: cast_nullable_to_non_nullable
as List<OrderItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [Order].
extension OrderPatterns on Order {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Order value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Order() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Order value)  $default,){
final _that = this;
switch (_that) {
case _Order():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Order value)?  $default,){
final _that = this;
switch (_that) {
case _Order() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String shortCode,  String restaurantId,  String locationId,  FulfillmentMode mode,  OrderStatus status,  DateTime createdAt,  DateTime? scheduledFor,  DateTime? promisedAt,  DateTime? acceptedAt,  DateTime? readyAt,  DateTime? completedAt,  String? instructions,  int subtotalCents,  int discountCents,  int deliveryFeeCents,  int serviceFeeCents,  int otherFeesCents,  int taxCents,  int tipCents,  int totalCents,  int refundedCents,  int pointsEarned,  String? deliveryTrackingUrl,  String? deliveryStatus,  String? deliveryProvider,  String? posSyncStatus,  String? cancelReason,  DateTime? arrivedAt,  String? paymentStatus,  Map<String, dynamic>? addressSnapshot,  Map<String, dynamic>? curbsideDetails,  Map<String, dynamic>? driverSnapshot,  Map<String, dynamic>? customerSnapshot,  int? prepMinutes,  String? loyaltyAccountId,  List<OrderItem> orderItems)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Order() when $default != null:
return $default(_that.id,_that.shortCode,_that.restaurantId,_that.locationId,_that.mode,_that.status,_that.createdAt,_that.scheduledFor,_that.promisedAt,_that.acceptedAt,_that.readyAt,_that.completedAt,_that.instructions,_that.subtotalCents,_that.discountCents,_that.deliveryFeeCents,_that.serviceFeeCents,_that.otherFeesCents,_that.taxCents,_that.tipCents,_that.totalCents,_that.refundedCents,_that.pointsEarned,_that.deliveryTrackingUrl,_that.deliveryStatus,_that.deliveryProvider,_that.posSyncStatus,_that.cancelReason,_that.arrivedAt,_that.paymentStatus,_that.addressSnapshot,_that.curbsideDetails,_that.driverSnapshot,_that.customerSnapshot,_that.prepMinutes,_that.loyaltyAccountId,_that.orderItems);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String shortCode,  String restaurantId,  String locationId,  FulfillmentMode mode,  OrderStatus status,  DateTime createdAt,  DateTime? scheduledFor,  DateTime? promisedAt,  DateTime? acceptedAt,  DateTime? readyAt,  DateTime? completedAt,  String? instructions,  int subtotalCents,  int discountCents,  int deliveryFeeCents,  int serviceFeeCents,  int otherFeesCents,  int taxCents,  int tipCents,  int totalCents,  int refundedCents,  int pointsEarned,  String? deliveryTrackingUrl,  String? deliveryStatus,  String? deliveryProvider,  String? posSyncStatus,  String? cancelReason,  DateTime? arrivedAt,  String? paymentStatus,  Map<String, dynamic>? addressSnapshot,  Map<String, dynamic>? curbsideDetails,  Map<String, dynamic>? driverSnapshot,  Map<String, dynamic>? customerSnapshot,  int? prepMinutes,  String? loyaltyAccountId,  List<OrderItem> orderItems)  $default,) {final _that = this;
switch (_that) {
case _Order():
return $default(_that.id,_that.shortCode,_that.restaurantId,_that.locationId,_that.mode,_that.status,_that.createdAt,_that.scheduledFor,_that.promisedAt,_that.acceptedAt,_that.readyAt,_that.completedAt,_that.instructions,_that.subtotalCents,_that.discountCents,_that.deliveryFeeCents,_that.serviceFeeCents,_that.otherFeesCents,_that.taxCents,_that.tipCents,_that.totalCents,_that.refundedCents,_that.pointsEarned,_that.deliveryTrackingUrl,_that.deliveryStatus,_that.deliveryProvider,_that.posSyncStatus,_that.cancelReason,_that.arrivedAt,_that.paymentStatus,_that.addressSnapshot,_that.curbsideDetails,_that.driverSnapshot,_that.customerSnapshot,_that.prepMinutes,_that.loyaltyAccountId,_that.orderItems);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String shortCode,  String restaurantId,  String locationId,  FulfillmentMode mode,  OrderStatus status,  DateTime createdAt,  DateTime? scheduledFor,  DateTime? promisedAt,  DateTime? acceptedAt,  DateTime? readyAt,  DateTime? completedAt,  String? instructions,  int subtotalCents,  int discountCents,  int deliveryFeeCents,  int serviceFeeCents,  int otherFeesCents,  int taxCents,  int tipCents,  int totalCents,  int refundedCents,  int pointsEarned,  String? deliveryTrackingUrl,  String? deliveryStatus,  String? deliveryProvider,  String? posSyncStatus,  String? cancelReason,  DateTime? arrivedAt,  String? paymentStatus,  Map<String, dynamic>? addressSnapshot,  Map<String, dynamic>? curbsideDetails,  Map<String, dynamic>? driverSnapshot,  Map<String, dynamic>? customerSnapshot,  int? prepMinutes,  String? loyaltyAccountId,  List<OrderItem> orderItems)?  $default,) {final _that = this;
switch (_that) {
case _Order() when $default != null:
return $default(_that.id,_that.shortCode,_that.restaurantId,_that.locationId,_that.mode,_that.status,_that.createdAt,_that.scheduledFor,_that.promisedAt,_that.acceptedAt,_that.readyAt,_that.completedAt,_that.instructions,_that.subtotalCents,_that.discountCents,_that.deliveryFeeCents,_that.serviceFeeCents,_that.otherFeesCents,_that.taxCents,_that.tipCents,_that.totalCents,_that.refundedCents,_that.pointsEarned,_that.deliveryTrackingUrl,_that.deliveryStatus,_that.deliveryProvider,_that.posSyncStatus,_that.cancelReason,_that.arrivedAt,_that.paymentStatus,_that.addressSnapshot,_that.curbsideDetails,_that.driverSnapshot,_that.customerSnapshot,_that.prepMinutes,_that.loyaltyAccountId,_that.orderItems);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Order implements Order {
  const _Order({required this.id, required this.shortCode, required this.restaurantId, required this.locationId, required this.mode, required this.status, required this.createdAt, this.scheduledFor, this.promisedAt, this.acceptedAt, this.readyAt, this.completedAt, this.instructions, this.subtotalCents = 0, this.discountCents = 0, this.deliveryFeeCents = 0, this.serviceFeeCents = 0, this.otherFeesCents = 0, this.taxCents = 0, this.tipCents = 0, this.totalCents = 0, this.refundedCents = 0, this.pointsEarned = 0, this.deliveryTrackingUrl, this.deliveryStatus, this.deliveryProvider, this.posSyncStatus, this.cancelReason, this.arrivedAt, this.paymentStatus,  Map<String, dynamic>? addressSnapshot,  Map<String, dynamic>? curbsideDetails,  Map<String, dynamic>? driverSnapshot,  Map<String, dynamic>? customerSnapshot, this.prepMinutes, this.loyaltyAccountId,  List<OrderItem> orderItems = const <OrderItem>[]}): _addressSnapshot = addressSnapshot,_curbsideDetails = curbsideDetails,_driverSnapshot = driverSnapshot,_customerSnapshot = customerSnapshot,_orderItems = orderItems;
  factory _Order.fromJson(Map<String, dynamic> json) => _$OrderFromJson(json);

@override final  String id;
@override final  String shortCode;
@override final  String restaurantId;
@override final  String locationId;
@override final  FulfillmentMode mode;
@override final  OrderStatus status;
@override final  DateTime createdAt;
@override final  DateTime? scheduledFor;
@override final  DateTime? promisedAt;
@override final  DateTime? acceptedAt;
@override final  DateTime? readyAt;
@override final  DateTime? completedAt;
@override final  String? instructions;
@override@JsonKey() final  int subtotalCents;
@override@JsonKey() final  int discountCents;
@override@JsonKey() final  int deliveryFeeCents;
@override@JsonKey() final  int serviceFeeCents;
@override@JsonKey() final  int otherFeesCents;
@override@JsonKey() final  int taxCents;
@override@JsonKey() final  int tipCents;
@override@JsonKey() final  int totalCents;
@override@JsonKey() final  int refundedCents;
@override@JsonKey() final  int pointsEarned;
@override final  String? deliveryTrackingUrl;
/// Courier state from DoorDash/Uber (assigned, picked_up, failed…).
@override final  String? deliveryStatus;
/// in_house, doordash or uber (set once a courier is requested).
@override final  String? deliveryProvider;
/// Toast sync state: not_applicable, pending, synced, failed, voided,
/// manual (P7.5).
@override final  String? posSyncStatus;
@override final  String? cancelReason;
@override final  DateTime? arrivedAt;
@override final  String? paymentStatus;
 final  Map<String, dynamic>? _addressSnapshot;
@override Map<String, dynamic>? get addressSnapshot {
  final value = _addressSnapshot;
  if (value == null) return null;
  if (_addressSnapshot is EqualUnmodifiableMapView) return _addressSnapshot;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

 final  Map<String, dynamic>? _curbsideDetails;
@override Map<String, dynamic>? get curbsideDetails {
  final value = _curbsideDetails;
  if (value == null) return null;
  if (_curbsideDetails is EqualUnmodifiableMapView) return _curbsideDetails;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

 final  Map<String, dynamic>? _driverSnapshot;
@override Map<String, dynamic>? get driverSnapshot {
  final value = _driverSnapshot;
  if (value == null) return null;
  if (_driverSnapshot is EqualUnmodifiableMapView) return _driverSnapshot;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

 final  Map<String, dynamic>? _customerSnapshot;
@override Map<String, dynamic>? get customerSnapshot {
  final value = _customerSnapshot;
  if (value == null) return null;
  if (_customerSnapshot is EqualUnmodifiableMapView) return _customerSnapshot;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// Minutes the store quoted when accepting.
@override final  int? prepMinutes;
/// Set when the guest is a loyalty member of this restaurant.
@override final  String? loyaltyAccountId;
 final  List<OrderItem> _orderItems;
@override@JsonKey() List<OrderItem> get orderItems {
  if (_orderItems is EqualUnmodifiableListView) return _orderItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_orderItems);
}


/// Create a copy of Order
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrderCopyWith<_Order> get copyWith => __$OrderCopyWithImpl<_Order>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OrderToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Order&&(identical(other.id, id) || other.id == id)&&(identical(other.shortCode, shortCode) || other.shortCode == shortCode)&&(identical(other.restaurantId, restaurantId) || other.restaurantId == restaurantId)&&(identical(other.locationId, locationId) || other.locationId == locationId)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.scheduledFor, scheduledFor) || other.scheduledFor == scheduledFor)&&(identical(other.promisedAt, promisedAt) || other.promisedAt == promisedAt)&&(identical(other.acceptedAt, acceptedAt) || other.acceptedAt == acceptedAt)&&(identical(other.readyAt, readyAt) || other.readyAt == readyAt)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.instructions, instructions) || other.instructions == instructions)&&(identical(other.subtotalCents, subtotalCents) || other.subtotalCents == subtotalCents)&&(identical(other.discountCents, discountCents) || other.discountCents == discountCents)&&(identical(other.deliveryFeeCents, deliveryFeeCents) || other.deliveryFeeCents == deliveryFeeCents)&&(identical(other.serviceFeeCents, serviceFeeCents) || other.serviceFeeCents == serviceFeeCents)&&(identical(other.otherFeesCents, otherFeesCents) || other.otherFeesCents == otherFeesCents)&&(identical(other.taxCents, taxCents) || other.taxCents == taxCents)&&(identical(other.tipCents, tipCents) || other.tipCents == tipCents)&&(identical(other.totalCents, totalCents) || other.totalCents == totalCents)&&(identical(other.refundedCents, refundedCents) || other.refundedCents == refundedCents)&&(identical(other.pointsEarned, pointsEarned) || other.pointsEarned == pointsEarned)&&(identical(other.deliveryTrackingUrl, deliveryTrackingUrl) || other.deliveryTrackingUrl == deliveryTrackingUrl)&&(identical(other.deliveryStatus, deliveryStatus) || other.deliveryStatus == deliveryStatus)&&(identical(other.deliveryProvider, deliveryProvider) || other.deliveryProvider == deliveryProvider)&&(identical(other.posSyncStatus, posSyncStatus) || other.posSyncStatus == posSyncStatus)&&(identical(other.cancelReason, cancelReason) || other.cancelReason == cancelReason)&&(identical(other.arrivedAt, arrivedAt) || other.arrivedAt == arrivedAt)&&(identical(other.paymentStatus, paymentStatus) || other.paymentStatus == paymentStatus)&&const DeepCollectionEquality().equals(other.addressSnapshot, _addressSnapshot)&&const DeepCollectionEquality().equals(other.curbsideDetails, _curbsideDetails)&&const DeepCollectionEquality().equals(other.driverSnapshot, _driverSnapshot)&&const DeepCollectionEquality().equals(other.customerSnapshot, _customerSnapshot)&&(identical(other.prepMinutes, prepMinutes) || other.prepMinutes == prepMinutes)&&(identical(other.loyaltyAccountId, loyaltyAccountId) || other.loyaltyAccountId == loyaltyAccountId)&&const DeepCollectionEquality().equals(other.orderItems, _orderItems));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,shortCode,restaurantId,locationId,mode,status,createdAt,scheduledFor,promisedAt,acceptedAt,readyAt,completedAt,instructions,subtotalCents,discountCents,deliveryFeeCents,serviceFeeCents,otherFeesCents,taxCents,tipCents,totalCents,refundedCents,pointsEarned,deliveryTrackingUrl,deliveryStatus,deliveryProvider,posSyncStatus,cancelReason,arrivedAt,paymentStatus,const DeepCollectionEquality().hash(_addressSnapshot),const DeepCollectionEquality().hash(_curbsideDetails),const DeepCollectionEquality().hash(_driverSnapshot),const DeepCollectionEquality().hash(_customerSnapshot),prepMinutes,loyaltyAccountId,const DeepCollectionEquality().hash(_orderItems)]);
}

@override
String toString() {
    return 'Order(id: $id, shortCode: $shortCode, restaurantId: $restaurantId, locationId: $locationId, mode: $mode, status: $status, createdAt: $createdAt, scheduledFor: $scheduledFor, promisedAt: $promisedAt, acceptedAt: $acceptedAt, readyAt: $readyAt, completedAt: $completedAt, instructions: $instructions, subtotalCents: $subtotalCents, discountCents: $discountCents, deliveryFeeCents: $deliveryFeeCents, serviceFeeCents: $serviceFeeCents, otherFeesCents: $otherFeesCents, taxCents: $taxCents, tipCents: $tipCents, totalCents: $totalCents, refundedCents: $refundedCents, pointsEarned: $pointsEarned, deliveryTrackingUrl: $deliveryTrackingUrl, deliveryStatus: $deliveryStatus, deliveryProvider: $deliveryProvider, posSyncStatus: $posSyncStatus, cancelReason: $cancelReason, arrivedAt: $arrivedAt, paymentStatus: $paymentStatus, addressSnapshot: $addressSnapshot, curbsideDetails: $curbsideDetails, driverSnapshot: $driverSnapshot, customerSnapshot: $customerSnapshot, prepMinutes: $prepMinutes, loyaltyAccountId: $loyaltyAccountId, orderItems: $orderItems)';
}


}

/// @nodoc
abstract mixin class _$OrderCopyWith<$Res> implements $OrderCopyWith<$Res> {
  factory _$OrderCopyWith(_Order value, $Res Function(_Order) _then) = __$OrderCopyWithImpl;
@override @useResult
$Res call({
 String id, String shortCode, String restaurantId, String locationId, FulfillmentMode mode, OrderStatus status, DateTime createdAt, DateTime? scheduledFor, DateTime? promisedAt, DateTime? acceptedAt, DateTime? readyAt, DateTime? completedAt, String? instructions, int subtotalCents, int discountCents, int deliveryFeeCents, int serviceFeeCents, int otherFeesCents, int taxCents, int tipCents, int totalCents, int refundedCents, int pointsEarned, String? deliveryTrackingUrl, String? deliveryStatus, String? deliveryProvider, String? posSyncStatus, String? cancelReason, DateTime? arrivedAt, String? paymentStatus, Map<String, dynamic>? addressSnapshot, Map<String, dynamic>? curbsideDetails, Map<String, dynamic>? driverSnapshot, Map<String, dynamic>? customerSnapshot, int? prepMinutes, String? loyaltyAccountId, List<OrderItem> orderItems
});




}
/// @nodoc
class __$OrderCopyWithImpl<$Res>
    implements _$OrderCopyWith<$Res> {
  __$OrderCopyWithImpl(this._self, this._then);

  final _Order _self;
  final $Res Function(_Order) _then;

/// Create a copy of Order
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? shortCode = null,Object? restaurantId = null,Object? locationId = null,Object? mode = null,Object? status = null,Object? createdAt = null,Object? scheduledFor = freezed,Object? promisedAt = freezed,Object? acceptedAt = freezed,Object? readyAt = freezed,Object? completedAt = freezed,Object? instructions = freezed,Object? subtotalCents = null,Object? discountCents = null,Object? deliveryFeeCents = null,Object? serviceFeeCents = null,Object? otherFeesCents = null,Object? taxCents = null,Object? tipCents = null,Object? totalCents = null,Object? refundedCents = null,Object? pointsEarned = null,Object? deliveryTrackingUrl = freezed,Object? deliveryStatus = freezed,Object? deliveryProvider = freezed,Object? posSyncStatus = freezed,Object? cancelReason = freezed,Object? arrivedAt = freezed,Object? paymentStatus = freezed,Object? addressSnapshot = freezed,Object? curbsideDetails = freezed,Object? driverSnapshot = freezed,Object? customerSnapshot = freezed,Object? prepMinutes = freezed,Object? loyaltyAccountId = freezed,Object? orderItems = null,}) {
  return _then(_Order(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,shortCode: null == shortCode ? _self.shortCode : shortCode // ignore: cast_nullable_to_non_nullable
as String,restaurantId: null == restaurantId ? _self.restaurantId : restaurantId // ignore: cast_nullable_to_non_nullable
as String,locationId: null == locationId ? _self.locationId : locationId // ignore: cast_nullable_to_non_nullable
as String,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as FulfillmentMode,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as OrderStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,scheduledFor: freezed == scheduledFor ? _self.scheduledFor : scheduledFor // ignore: cast_nullable_to_non_nullable
as DateTime?,promisedAt: freezed == promisedAt ? _self.promisedAt : promisedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,acceptedAt: freezed == acceptedAt ? _self.acceptedAt : acceptedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,readyAt: freezed == readyAt ? _self.readyAt : readyAt // ignore: cast_nullable_to_non_nullable
as DateTime?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,instructions: freezed == instructions ? _self.instructions : instructions // ignore: cast_nullable_to_non_nullable
as String?,subtotalCents: null == subtotalCents ? _self.subtotalCents : subtotalCents // ignore: cast_nullable_to_non_nullable
as int,discountCents: null == discountCents ? _self.discountCents : discountCents // ignore: cast_nullable_to_non_nullable
as int,deliveryFeeCents: null == deliveryFeeCents ? _self.deliveryFeeCents : deliveryFeeCents // ignore: cast_nullable_to_non_nullable
as int,serviceFeeCents: null == serviceFeeCents ? _self.serviceFeeCents : serviceFeeCents // ignore: cast_nullable_to_non_nullable
as int,otherFeesCents: null == otherFeesCents ? _self.otherFeesCents : otherFeesCents // ignore: cast_nullable_to_non_nullable
as int,taxCents: null == taxCents ? _self.taxCents : taxCents // ignore: cast_nullable_to_non_nullable
as int,tipCents: null == tipCents ? _self.tipCents : tipCents // ignore: cast_nullable_to_non_nullable
as int,totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,refundedCents: null == refundedCents ? _self.refundedCents : refundedCents // ignore: cast_nullable_to_non_nullable
as int,pointsEarned: null == pointsEarned ? _self.pointsEarned : pointsEarned // ignore: cast_nullable_to_non_nullable
as int,deliveryTrackingUrl: freezed == deliveryTrackingUrl ? _self.deliveryTrackingUrl : deliveryTrackingUrl // ignore: cast_nullable_to_non_nullable
as String?,deliveryStatus: freezed == deliveryStatus ? _self.deliveryStatus : deliveryStatus // ignore: cast_nullable_to_non_nullable
as String?,deliveryProvider: freezed == deliveryProvider ? _self.deliveryProvider : deliveryProvider // ignore: cast_nullable_to_non_nullable
as String?,posSyncStatus: freezed == posSyncStatus ? _self.posSyncStatus : posSyncStatus // ignore: cast_nullable_to_non_nullable
as String?,cancelReason: freezed == cancelReason ? _self.cancelReason : cancelReason // ignore: cast_nullable_to_non_nullable
as String?,arrivedAt: freezed == arrivedAt ? _self.arrivedAt : arrivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,paymentStatus: freezed == paymentStatus ? _self.paymentStatus : paymentStatus // ignore: cast_nullable_to_non_nullable
as String?,addressSnapshot: freezed == addressSnapshot ? _self._addressSnapshot : addressSnapshot // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,curbsideDetails: freezed == curbsideDetails ? _self._curbsideDetails : curbsideDetails // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,driverSnapshot: freezed == driverSnapshot ? _self._driverSnapshot : driverSnapshot // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,customerSnapshot: freezed == customerSnapshot ? _self._customerSnapshot : customerSnapshot // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,prepMinutes: freezed == prepMinutes ? _self.prepMinutes : prepMinutes // ignore: cast_nullable_to_non_nullable
as int?,loyaltyAccountId: freezed == loyaltyAccountId ? _self.loyaltyAccountId : loyaltyAccountId // ignore: cast_nullable_to_non_nullable
as String?,orderItems: null == orderItems ? _self._orderItems : orderItems // ignore: cast_nullable_to_non_nullable
as List<OrderItem>,
  ));
}


}


/// @nodoc
mixin _$OrderItem {

 String get id; String get nameSnapshot; int get unitPriceCents; int get quantity; int get lineTotalCents; String? get itemId; String? get notes; List<OrderItemModifier> get modifiers;
/// Create a copy of OrderItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrderItemCopyWith<OrderItem> get copyWith => _$OrderItemCopyWithImpl<OrderItem>(this as OrderItem, _$identity);

  /// Serializes this OrderItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OrderItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OrderItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.nameSnapshot, _this.nameSnapshot) || other.nameSnapshot == _this.nameSnapshot)&&(identical(other.unitPriceCents, _this.unitPriceCents) || other.unitPriceCents == _this.unitPriceCents)&&(identical(other.quantity, _this.quantity) || other.quantity == _this.quantity)&&(identical(other.lineTotalCents, _this.lineTotalCents) || other.lineTotalCents == _this.lineTotalCents)&&(identical(other.itemId, _this.itemId) || other.itemId == _this.itemId)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&const DeepCollectionEquality().equals(other.modifiers, _this.modifiers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OrderItem;
  return Object.hash(runtimeType,_this.id,_this.nameSnapshot,_this.unitPriceCents,_this.quantity,_this.lineTotalCents,_this.itemId,_this.notes,const DeepCollectionEquality().hash(_this.modifiers));
}

@override
String toString() {
  final _this = this as OrderItem;
  return 'OrderItem(id: ${_this.id}, nameSnapshot: ${_this.nameSnapshot}, unitPriceCents: ${_this.unitPriceCents}, quantity: ${_this.quantity}, lineTotalCents: ${_this.lineTotalCents}, itemId: ${_this.itemId}, notes: ${_this.notes}, modifiers: ${_this.modifiers})';
}


}

/// @nodoc
abstract mixin class $OrderItemCopyWith<$Res>  {
  factory $OrderItemCopyWith(OrderItem value, $Res Function(OrderItem) _then) = _$OrderItemCopyWithImpl;
@useResult
$Res call({
 String id, String nameSnapshot, int unitPriceCents, int quantity, int lineTotalCents, String? itemId, String? notes, List<OrderItemModifier> modifiers
});




}
/// @nodoc
class _$OrderItemCopyWithImpl<$Res>
    implements $OrderItemCopyWith<$Res> {
  _$OrderItemCopyWithImpl(this._self, this._then);

  final OrderItem _self;
  final $Res Function(OrderItem) _then;

/// Create a copy of OrderItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? nameSnapshot = null,Object? unitPriceCents = null,Object? quantity = null,Object? lineTotalCents = null,Object? itemId = freezed,Object? notes = freezed,Object? modifiers = null,}) {
  return _then(OrderItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,nameSnapshot: null == nameSnapshot ? _self.nameSnapshot : nameSnapshot // ignore: cast_nullable_to_non_nullable
as String,unitPriceCents: null == unitPriceCents ? _self.unitPriceCents : unitPriceCents // ignore: cast_nullable_to_non_nullable
as int,quantity: null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int,lineTotalCents: null == lineTotalCents ? _self.lineTotalCents : lineTotalCents // ignore: cast_nullable_to_non_nullable
as int,itemId: freezed == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,modifiers: null == modifiers ? _self.modifiers : modifiers // ignore: cast_nullable_to_non_nullable
as List<OrderItemModifier>,
  ));
}

}


/// Adds pattern-matching-related methods to [OrderItem].
extension OrderItemPatterns on OrderItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OrderItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OrderItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OrderItem value)  $default,){
final _that = this;
switch (_that) {
case _OrderItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OrderItem value)?  $default,){
final _that = this;
switch (_that) {
case _OrderItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String nameSnapshot,  int unitPriceCents,  int quantity,  int lineTotalCents,  String? itemId,  String? notes,  List<OrderItemModifier> modifiers)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OrderItem() when $default != null:
return $default(_that.id,_that.nameSnapshot,_that.unitPriceCents,_that.quantity,_that.lineTotalCents,_that.itemId,_that.notes,_that.modifiers);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String nameSnapshot,  int unitPriceCents,  int quantity,  int lineTotalCents,  String? itemId,  String? notes,  List<OrderItemModifier> modifiers)  $default,) {final _that = this;
switch (_that) {
case _OrderItem():
return $default(_that.id,_that.nameSnapshot,_that.unitPriceCents,_that.quantity,_that.lineTotalCents,_that.itemId,_that.notes,_that.modifiers);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String nameSnapshot,  int unitPriceCents,  int quantity,  int lineTotalCents,  String? itemId,  String? notes,  List<OrderItemModifier> modifiers)?  $default,) {final _that = this;
switch (_that) {
case _OrderItem() when $default != null:
return $default(_that.id,_that.nameSnapshot,_that.unitPriceCents,_that.quantity,_that.lineTotalCents,_that.itemId,_that.notes,_that.modifiers);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OrderItem implements OrderItem {
  const _OrderItem({required this.id, required this.nameSnapshot, required this.unitPriceCents, required this.quantity, required this.lineTotalCents, this.itemId, this.notes,  List<OrderItemModifier> modifiers = const <OrderItemModifier>[]}): _modifiers = modifiers;
  factory _OrderItem.fromJson(Map<String, dynamic> json) => _$OrderItemFromJson(json);

@override final  String id;
@override final  String nameSnapshot;
@override final  int unitPriceCents;
@override final  int quantity;
@override final  int lineTotalCents;
@override final  String? itemId;
@override final  String? notes;
 final  List<OrderItemModifier> _modifiers;
@override@JsonKey() List<OrderItemModifier> get modifiers {
  if (_modifiers is EqualUnmodifiableListView) return _modifiers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_modifiers);
}


/// Create a copy of OrderItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrderItemCopyWith<_OrderItem> get copyWith => __$OrderItemCopyWithImpl<_OrderItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OrderItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OrderItem&&(identical(other.id, id) || other.id == id)&&(identical(other.nameSnapshot, nameSnapshot) || other.nameSnapshot == nameSnapshot)&&(identical(other.unitPriceCents, unitPriceCents) || other.unitPriceCents == unitPriceCents)&&(identical(other.quantity, quantity) || other.quantity == quantity)&&(identical(other.lineTotalCents, lineTotalCents) || other.lineTotalCents == lineTotalCents)&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.notes, notes) || other.notes == notes)&&const DeepCollectionEquality().equals(other.modifiers, _modifiers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,nameSnapshot,unitPriceCents,quantity,lineTotalCents,itemId,notes,const DeepCollectionEquality().hash(_modifiers));
}

@override
String toString() {
    return 'OrderItem(id: $id, nameSnapshot: $nameSnapshot, unitPriceCents: $unitPriceCents, quantity: $quantity, lineTotalCents: $lineTotalCents, itemId: $itemId, notes: $notes, modifiers: $modifiers)';
}


}

/// @nodoc
abstract mixin class _$OrderItemCopyWith<$Res> implements $OrderItemCopyWith<$Res> {
  factory _$OrderItemCopyWith(_OrderItem value, $Res Function(_OrderItem) _then) = __$OrderItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String nameSnapshot, int unitPriceCents, int quantity, int lineTotalCents, String? itemId, String? notes, List<OrderItemModifier> modifiers
});




}
/// @nodoc
class __$OrderItemCopyWithImpl<$Res>
    implements _$OrderItemCopyWith<$Res> {
  __$OrderItemCopyWithImpl(this._self, this._then);

  final _OrderItem _self;
  final $Res Function(_OrderItem) _then;

/// Create a copy of OrderItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? nameSnapshot = null,Object? unitPriceCents = null,Object? quantity = null,Object? lineTotalCents = null,Object? itemId = freezed,Object? notes = freezed,Object? modifiers = null,}) {
  return _then(_OrderItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,nameSnapshot: null == nameSnapshot ? _self.nameSnapshot : nameSnapshot // ignore: cast_nullable_to_non_nullable
as String,unitPriceCents: null == unitPriceCents ? _self.unitPriceCents : unitPriceCents // ignore: cast_nullable_to_non_nullable
as int,quantity: null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int,lineTotalCents: null == lineTotalCents ? _self.lineTotalCents : lineTotalCents // ignore: cast_nullable_to_non_nullable
as int,itemId: freezed == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,modifiers: null == modifiers ? _self._modifiers : modifiers // ignore: cast_nullable_to_non_nullable
as List<OrderItemModifier>,
  ));
}


}


/// @nodoc
mixin _$OrderItemModifier {

 String get group; String get name; int get priceCents; String? get placement; String? get modifierId; String? get groupId;
/// Create a copy of OrderItemModifier
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrderItemModifierCopyWith<OrderItemModifier> get copyWith => _$OrderItemModifierCopyWithImpl<OrderItemModifier>(this as OrderItemModifier, _$identity);

  /// Serializes this OrderItemModifier to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OrderItemModifier;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OrderItemModifier&&(identical(other.group, _this.group) || other.group == _this.group)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.priceCents, _this.priceCents) || other.priceCents == _this.priceCents)&&(identical(other.placement, _this.placement) || other.placement == _this.placement)&&(identical(other.modifierId, _this.modifierId) || other.modifierId == _this.modifierId)&&(identical(other.groupId, _this.groupId) || other.groupId == _this.groupId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OrderItemModifier;
  return Object.hash(runtimeType,_this.group,_this.name,_this.priceCents,_this.placement,_this.modifierId,_this.groupId);
}

@override
String toString() {
  final _this = this as OrderItemModifier;
  return 'OrderItemModifier(group: ${_this.group}, name: ${_this.name}, priceCents: ${_this.priceCents}, placement: ${_this.placement}, modifierId: ${_this.modifierId}, groupId: ${_this.groupId})';
}


}

/// @nodoc
abstract mixin class $OrderItemModifierCopyWith<$Res>  {
  factory $OrderItemModifierCopyWith(OrderItemModifier value, $Res Function(OrderItemModifier) _then) = _$OrderItemModifierCopyWithImpl;
@useResult
$Res call({
 String group, String name, int priceCents, String? placement, String? modifierId, String? groupId
});




}
/// @nodoc
class _$OrderItemModifierCopyWithImpl<$Res>
    implements $OrderItemModifierCopyWith<$Res> {
  _$OrderItemModifierCopyWithImpl(this._self, this._then);

  final OrderItemModifier _self;
  final $Res Function(OrderItemModifier) _then;

/// Create a copy of OrderItemModifier
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? group = null,Object? name = null,Object? priceCents = null,Object? placement = freezed,Object? modifierId = freezed,Object? groupId = freezed,}) {
  return _then(OrderItemModifier(
group: null == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,priceCents: null == priceCents ? _self.priceCents : priceCents // ignore: cast_nullable_to_non_nullable
as int,placement: freezed == placement ? _self.placement : placement // ignore: cast_nullable_to_non_nullable
as String?,modifierId: freezed == modifierId ? _self.modifierId : modifierId // ignore: cast_nullable_to_non_nullable
as String?,groupId: freezed == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [OrderItemModifier].
extension OrderItemModifierPatterns on OrderItemModifier {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OrderItemModifier value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OrderItemModifier() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OrderItemModifier value)  $default,){
final _that = this;
switch (_that) {
case _OrderItemModifier():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OrderItemModifier value)?  $default,){
final _that = this;
switch (_that) {
case _OrderItemModifier() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String group,  String name,  int priceCents,  String? placement,  String? modifierId,  String? groupId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OrderItemModifier() when $default != null:
return $default(_that.group,_that.name,_that.priceCents,_that.placement,_that.modifierId,_that.groupId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String group,  String name,  int priceCents,  String? placement,  String? modifierId,  String? groupId)  $default,) {final _that = this;
switch (_that) {
case _OrderItemModifier():
return $default(_that.group,_that.name,_that.priceCents,_that.placement,_that.modifierId,_that.groupId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String group,  String name,  int priceCents,  String? placement,  String? modifierId,  String? groupId)?  $default,) {final _that = this;
switch (_that) {
case _OrderItemModifier() when $default != null:
return $default(_that.group,_that.name,_that.priceCents,_that.placement,_that.modifierId,_that.groupId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OrderItemModifier implements OrderItemModifier {
  const _OrderItemModifier({required this.group, required this.name, this.priceCents = 0, this.placement, this.modifierId, this.groupId});
  factory _OrderItemModifier.fromJson(Map<String, dynamic> json) => _$OrderItemModifierFromJson(json);

@override final  String group;
@override final  String name;
@override@JsonKey() final  int priceCents;
@override final  String? placement;
@override final  String? modifierId;
@override final  String? groupId;

/// Create a copy of OrderItemModifier
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrderItemModifierCopyWith<_OrderItemModifier> get copyWith => __$OrderItemModifierCopyWithImpl<_OrderItemModifier>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OrderItemModifierToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OrderItemModifier&&(identical(other.group, group) || other.group == group)&&(identical(other.name, name) || other.name == name)&&(identical(other.priceCents, priceCents) || other.priceCents == priceCents)&&(identical(other.placement, placement) || other.placement == placement)&&(identical(other.modifierId, modifierId) || other.modifierId == modifierId)&&(identical(other.groupId, groupId) || other.groupId == groupId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,group,name,priceCents,placement,modifierId,groupId);
}

@override
String toString() {
    return 'OrderItemModifier(group: $group, name: $name, priceCents: $priceCents, placement: $placement, modifierId: $modifierId, groupId: $groupId)';
}


}

/// @nodoc
abstract mixin class _$OrderItemModifierCopyWith<$Res> implements $OrderItemModifierCopyWith<$Res> {
  factory _$OrderItemModifierCopyWith(_OrderItemModifier value, $Res Function(_OrderItemModifier) _then) = __$OrderItemModifierCopyWithImpl;
@override @useResult
$Res call({
 String group, String name, int priceCents, String? placement, String? modifierId, String? groupId
});




}
/// @nodoc
class __$OrderItemModifierCopyWithImpl<$Res>
    implements _$OrderItemModifierCopyWith<$Res> {
  __$OrderItemModifierCopyWithImpl(this._self, this._then);

  final _OrderItemModifier _self;
  final $Res Function(_OrderItemModifier) _then;

/// Create a copy of OrderItemModifier
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? group = null,Object? name = null,Object? priceCents = null,Object? placement = freezed,Object? modifierId = freezed,Object? groupId = freezed,}) {
  return _then(_OrderItemModifier(
group: null == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,priceCents: null == priceCents ? _self.priceCents : priceCents // ignore: cast_nullable_to_non_nullable
as int,placement: freezed == placement ? _self.placement : placement // ignore: cast_nullable_to_non_nullable
as String?,modifierId: freezed == modifierId ? _self.modifierId : modifierId // ignore: cast_nullable_to_non_nullable
as String?,groupId: freezed == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$OrderEvent {

 String get id; String get orderId; OrderStatus get toStatus; DateTime get createdAt; OrderStatus? get fromStatus; String? get note;
/// Create a copy of OrderEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrderEventCopyWith<OrderEvent> get copyWith => _$OrderEventCopyWithImpl<OrderEvent>(this as OrderEvent, _$identity);

  /// Serializes this OrderEvent to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OrderEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OrderEvent&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.orderId, _this.orderId) || other.orderId == _this.orderId)&&(identical(other.toStatus, _this.toStatus) || other.toStatus == _this.toStatus)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.fromStatus, _this.fromStatus) || other.fromStatus == _this.fromStatus)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OrderEvent;
  return Object.hash(runtimeType,_this.id,_this.orderId,_this.toStatus,_this.createdAt,_this.fromStatus,_this.note);
}

@override
String toString() {
  final _this = this as OrderEvent;
  return 'OrderEvent(id: ${_this.id}, orderId: ${_this.orderId}, toStatus: ${_this.toStatus}, createdAt: ${_this.createdAt}, fromStatus: ${_this.fromStatus}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $OrderEventCopyWith<$Res>  {
  factory $OrderEventCopyWith(OrderEvent value, $Res Function(OrderEvent) _then) = _$OrderEventCopyWithImpl;
@useResult
$Res call({
 String id, String orderId, OrderStatus toStatus, DateTime createdAt, OrderStatus? fromStatus, String? note
});




}
/// @nodoc
class _$OrderEventCopyWithImpl<$Res>
    implements $OrderEventCopyWith<$Res> {
  _$OrderEventCopyWithImpl(this._self, this._then);

  final OrderEvent _self;
  final $Res Function(OrderEvent) _then;

/// Create a copy of OrderEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? orderId = null,Object? toStatus = null,Object? createdAt = null,Object? fromStatus = freezed,Object? note = freezed,}) {
  return _then(OrderEvent(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orderId: null == orderId ? _self.orderId : orderId // ignore: cast_nullable_to_non_nullable
as String,toStatus: null == toStatus ? _self.toStatus : toStatus // ignore: cast_nullable_to_non_nullable
as OrderStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,fromStatus: freezed == fromStatus ? _self.fromStatus : fromStatus // ignore: cast_nullable_to_non_nullable
as OrderStatus?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [OrderEvent].
extension OrderEventPatterns on OrderEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OrderEvent value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OrderEvent() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OrderEvent value)  $default,){
final _that = this;
switch (_that) {
case _OrderEvent():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OrderEvent value)?  $default,){
final _that = this;
switch (_that) {
case _OrderEvent() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String orderId,  OrderStatus toStatus,  DateTime createdAt,  OrderStatus? fromStatus,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OrderEvent() when $default != null:
return $default(_that.id,_that.orderId,_that.toStatus,_that.createdAt,_that.fromStatus,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String orderId,  OrderStatus toStatus,  DateTime createdAt,  OrderStatus? fromStatus,  String? note)  $default,) {final _that = this;
switch (_that) {
case _OrderEvent():
return $default(_that.id,_that.orderId,_that.toStatus,_that.createdAt,_that.fromStatus,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String orderId,  OrderStatus toStatus,  DateTime createdAt,  OrderStatus? fromStatus,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _OrderEvent() when $default != null:
return $default(_that.id,_that.orderId,_that.toStatus,_that.createdAt,_that.fromStatus,_that.note);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OrderEvent implements OrderEvent {
  const _OrderEvent({required this.id, required this.orderId, required this.toStatus, required this.createdAt, this.fromStatus, this.note});
  factory _OrderEvent.fromJson(Map<String, dynamic> json) => _$OrderEventFromJson(json);

@override final  String id;
@override final  String orderId;
@override final  OrderStatus toStatus;
@override final  DateTime createdAt;
@override final  OrderStatus? fromStatus;
@override final  String? note;

/// Create a copy of OrderEvent
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrderEventCopyWith<_OrderEvent> get copyWith => __$OrderEventCopyWithImpl<_OrderEvent>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OrderEventToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OrderEvent&&(identical(other.id, id) || other.id == id)&&(identical(other.orderId, orderId) || other.orderId == orderId)&&(identical(other.toStatus, toStatus) || other.toStatus == toStatus)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.fromStatus, fromStatus) || other.fromStatus == fromStatus)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,orderId,toStatus,createdAt,fromStatus,note);
}

@override
String toString() {
    return 'OrderEvent(id: $id, orderId: $orderId, toStatus: $toStatus, createdAt: $createdAt, fromStatus: $fromStatus, note: $note)';
}


}

/// @nodoc
abstract mixin class _$OrderEventCopyWith<$Res> implements $OrderEventCopyWith<$Res> {
  factory _$OrderEventCopyWith(_OrderEvent value, $Res Function(_OrderEvent) _then) = __$OrderEventCopyWithImpl;
@override @useResult
$Res call({
 String id, String orderId, OrderStatus toStatus, DateTime createdAt, OrderStatus? fromStatus, String? note
});




}
/// @nodoc
class __$OrderEventCopyWithImpl<$Res>
    implements _$OrderEventCopyWith<$Res> {
  __$OrderEventCopyWithImpl(this._self, this._then);

  final _OrderEvent _self;
  final $Res Function(_OrderEvent) _then;

/// Create a copy of OrderEvent
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? orderId = null,Object? toStatus = null,Object? createdAt = null,Object? fromStatus = freezed,Object? note = freezed,}) {
  return _then(_OrderEvent(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orderId: null == orderId ? _self.orderId : orderId // ignore: cast_nullable_to_non_nullable
as String,toStatus: null == toStatus ? _self.toStatus : toStatus // ignore: cast_nullable_to_non_nullable
as OrderStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,fromStatus: freezed == fromStatus ? _self.fromStatus : fromStatus // ignore: cast_nullable_to_non_nullable
as OrderStatus?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
