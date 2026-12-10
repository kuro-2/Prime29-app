import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:prime29_core/src/models/enums.dart';

part 'order.freezed.dart';
part 'order.g.dart';

/// An order as stored by the server. Every amount is server-computed cents.
@freezed
abstract class Order with _$Order {
  const factory({
    required String id,
    required String shortCode,
    required String restaurantId,
    required String locationId,
    required FulfillmentMode mode,
    required OrderStatus status,
    required DateTime createdAt,
    DateTime? scheduledFor,
    DateTime? promisedAt,
    DateTime? acceptedAt,
    DateTime? readyAt,
    DateTime? completedAt,
    String? instructions,
    @Default(0) int subtotalCents,
    @Default(0) int discountCents,
    @Default(0) int deliveryFeeCents,
    @Default(0) int serviceFeeCents,
    @Default(0) int otherFeesCents,
    @Default(0) int taxCents,
    @Default(0) int tipCents,
    @Default(0) int totalCents,
    @Default(0) int refundedCents,
    @Default(0) int pointsEarned,
    String? deliveryTrackingUrl,

    /// Courier state from DoorDash/Uber (assigned, picked_up, failed…).
    String? deliveryStatus,

    /// in_house, doordash or uber (set once a courier is requested).
    String? deliveryProvider,

    /// Toast sync state: not_applicable, pending, synced, failed, voided,
    /// manual (P7.5).
    String? posSyncStatus,
    String? cancelReason,
    DateTime? arrivedAt,
    String? paymentStatus,
    Map<String, dynamic>? addressSnapshot,
    Map<String, dynamic>? curbsideDetails,
    Map<String, dynamic>? driverSnapshot,
    Map<String, dynamic>? customerSnapshot,

    /// Minutes the store quoted when accepting.
    int? prepMinutes,

    /// Set when the guest is a loyalty member of this restaurant.
    String? loyaltyAccountId,
    @Default(<OrderItem>[]) List<OrderItem> orderItems,
  }) = _Order;

  factory fromJson(Map<String, dynamic> json) => _$OrderFromJson(json);
}

@freezed
abstract class OrderItem with _$OrderItem {
  const factory({
    required String id,
    required String nameSnapshot,
    required int unitPriceCents,
    required int quantity,
    required int lineTotalCents,
    String? itemId,
    String? notes,
    @Default(<OrderItemModifier>[]) List<OrderItemModifier> modifiers,
  }) = _OrderItem;

  factory fromJson(Map<String, dynamic> json) => _$OrderItemFromJson(json);
}

@freezed
abstract class OrderItemModifier with _$OrderItemModifier {
  const factory({
    required String group,
    required String name,
    @Default(0) int priceCents,
    String? placement,
    String? modifierId,
    String? groupId,
  }) = _OrderItemModifier;

  factory fromJson(Map<String, dynamic> json) =>
      _$OrderItemModifierFromJson(json);
}

@freezed
abstract class OrderEvent with _$OrderEvent {
  const factory({
    required String id,
    required String orderId,
    required OrderStatus toStatus,
    required DateTime createdAt,
    OrderStatus? fromStatus,
    String? note,
  }) = _OrderEvent;

  factory fromJson(Map<String, dynamic> json) => _$OrderEventFromJson(json);
}
