// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Order _$OrderFromJson(Map<String, dynamic> json) => _Order(
  id: json['id'] as String,
  shortCode: json['short_code'] as String,
  restaurantId: json['restaurant_id'] as String,
  locationId: json['location_id'] as String,
  mode: $enumDecode(_$FulfillmentModeEnumMap, json['mode']),
  status: $enumDecode(_$OrderStatusEnumMap, json['status']),
  createdAt: DateTime.parse(json['created_at'] as String),
  scheduledFor: json['scheduled_for'] == null
      ? null
      : DateTime.parse(json['scheduled_for'] as String),
  promisedAt: json['promised_at'] == null
      ? null
      : DateTime.parse(json['promised_at'] as String),
  acceptedAt: json['accepted_at'] == null
      ? null
      : DateTime.parse(json['accepted_at'] as String),
  readyAt: json['ready_at'] == null
      ? null
      : DateTime.parse(json['ready_at'] as String),
  completedAt: json['completed_at'] == null
      ? null
      : DateTime.parse(json['completed_at'] as String),
  instructions: json['instructions'] as String?,
  subtotalCents: (json['subtotal_cents'] as num?)?.toInt() ?? 0,
  discountCents: (json['discount_cents'] as num?)?.toInt() ?? 0,
  deliveryFeeCents: (json['delivery_fee_cents'] as num?)?.toInt() ?? 0,
  serviceFeeCents: (json['service_fee_cents'] as num?)?.toInt() ?? 0,
  otherFeesCents: (json['other_fees_cents'] as num?)?.toInt() ?? 0,
  taxCents: (json['tax_cents'] as num?)?.toInt() ?? 0,
  tipCents: (json['tip_cents'] as num?)?.toInt() ?? 0,
  totalCents: (json['total_cents'] as num?)?.toInt() ?? 0,
  refundedCents: (json['refunded_cents'] as num?)?.toInt() ?? 0,
  pointsEarned: (json['points_earned'] as num?)?.toInt() ?? 0,
  deliveryTrackingUrl: json['delivery_tracking_url'] as String?,
  deliveryStatus: json['delivery_status'] as String?,
  deliveryProvider: json['delivery_provider'] as String?,
  posSyncStatus: json['pos_sync_status'] as String?,
  cancelReason: json['cancel_reason'] as String?,
  arrivedAt: json['arrived_at'] == null
      ? null
      : DateTime.parse(json['arrived_at'] as String),
  paymentStatus: json['payment_status'] as String?,
  addressSnapshot: json['address_snapshot'] as Map<String, dynamic>?,
  curbsideDetails: json['curbside_details'] as Map<String, dynamic>?,
  driverSnapshot: json['driver_snapshot'] as Map<String, dynamic>?,
  customerSnapshot: json['customer_snapshot'] as Map<String, dynamic>?,
  prepMinutes: (json['prep_minutes'] as num?)?.toInt(),
  loyaltyAccountId: json['loyalty_account_id'] as String?,
  orderItems:
      (json['order_items'] as List<dynamic>?)
          ?.map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <OrderItem>[],
);

Map<String, dynamic> _$OrderToJson(_Order instance) => <String, dynamic>{
  'id': instance.id,
  'short_code': instance.shortCode,
  'restaurant_id': instance.restaurantId,
  'location_id': instance.locationId,
  'mode': _$FulfillmentModeEnumMap[instance.mode]!,
  'status': _$OrderStatusEnumMap[instance.status]!,
  'created_at': instance.createdAt.toIso8601String(),
  'scheduled_for': ?instance.scheduledFor?.toIso8601String(),
  'promised_at': ?instance.promisedAt?.toIso8601String(),
  'accepted_at': ?instance.acceptedAt?.toIso8601String(),
  'ready_at': ?instance.readyAt?.toIso8601String(),
  'completed_at': ?instance.completedAt?.toIso8601String(),
  'instructions': ?instance.instructions,
  'subtotal_cents': instance.subtotalCents,
  'discount_cents': instance.discountCents,
  'delivery_fee_cents': instance.deliveryFeeCents,
  'service_fee_cents': instance.serviceFeeCents,
  'other_fees_cents': instance.otherFeesCents,
  'tax_cents': instance.taxCents,
  'tip_cents': instance.tipCents,
  'total_cents': instance.totalCents,
  'refunded_cents': instance.refundedCents,
  'points_earned': instance.pointsEarned,
  'delivery_tracking_url': ?instance.deliveryTrackingUrl,
  'delivery_status': ?instance.deliveryStatus,
  'delivery_provider': ?instance.deliveryProvider,
  'pos_sync_status': ?instance.posSyncStatus,
  'cancel_reason': ?instance.cancelReason,
  'arrived_at': ?instance.arrivedAt?.toIso8601String(),
  'payment_status': ?instance.paymentStatus,
  'address_snapshot': ?instance.addressSnapshot,
  'curbside_details': ?instance.curbsideDetails,
  'driver_snapshot': ?instance.driverSnapshot,
  'customer_snapshot': ?instance.customerSnapshot,
  'prep_minutes': ?instance.prepMinutes,
  'loyalty_account_id': ?instance.loyaltyAccountId,
  'order_items': instance.orderItems.map((e) => e.toJson()).toList(),
};

const _$FulfillmentModeEnumMap = {
  FulfillmentMode.delivery: 'delivery',
  FulfillmentMode.pickup: 'pickup',
  FulfillmentMode.curbside: 'curbside',
};

const _$OrderStatusEnumMap = {
  OrderStatus.pendingPayment: 'pending_payment',
  OrderStatus.paymentFailed: 'payment_failed',
  OrderStatus.placed: 'placed',
  OrderStatus.accepted: 'accepted',
  OrderStatus.preparing: 'preparing',
  OrderStatus.ready: 'ready',
  OrderStatus.outForDelivery: 'out_for_delivery',
  OrderStatus.pickedUp: 'picked_up',
  OrderStatus.delivered: 'delivered',
  OrderStatus.rejected: 'rejected',
  OrderStatus.cancelled: 'cancelled',
  OrderStatus.cancelledByStore: 'cancelled_by_store',
  OrderStatus.refunded: 'refunded',
};

_OrderItem _$OrderItemFromJson(Map<String, dynamic> json) => _OrderItem(
  id: json['id'] as String,
  nameSnapshot: json['name_snapshot'] as String,
  unitPriceCents: (json['unit_price_cents'] as num).toInt(),
  quantity: (json['quantity'] as num).toInt(),
  lineTotalCents: (json['line_total_cents'] as num).toInt(),
  itemId: json['item_id'] as String?,
  notes: json['notes'] as String?,
  modifiers:
      (json['modifiers'] as List<dynamic>?)
          ?.map((e) => OrderItemModifier.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <OrderItemModifier>[],
);

Map<String, dynamic> _$OrderItemToJson(_OrderItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name_snapshot': instance.nameSnapshot,
      'unit_price_cents': instance.unitPriceCents,
      'quantity': instance.quantity,
      'line_total_cents': instance.lineTotalCents,
      'item_id': ?instance.itemId,
      'notes': ?instance.notes,
      'modifiers': instance.modifiers.map((e) => e.toJson()).toList(),
    };

_OrderItemModifier _$OrderItemModifierFromJson(Map<String, dynamic> json) =>
    _OrderItemModifier(
      group: json['group'] as String,
      name: json['name'] as String,
      priceCents: (json['price_cents'] as num?)?.toInt() ?? 0,
      placement: json['placement'] as String?,
      modifierId: json['modifier_id'] as String?,
      groupId: json['group_id'] as String?,
    );

Map<String, dynamic> _$OrderItemModifierToJson(_OrderItemModifier instance) =>
    <String, dynamic>{
      'group': instance.group,
      'name': instance.name,
      'price_cents': instance.priceCents,
      'placement': ?instance.placement,
      'modifier_id': ?instance.modifierId,
      'group_id': ?instance.groupId,
    };

_OrderEvent _$OrderEventFromJson(Map<String, dynamic> json) => _OrderEvent(
  id: json['id'] as String,
  orderId: json['order_id'] as String,
  toStatus: $enumDecode(_$OrderStatusEnumMap, json['to_status']),
  createdAt: DateTime.parse(json['created_at'] as String),
  fromStatus: $enumDecodeNullable(_$OrderStatusEnumMap, json['from_status']),
  note: json['note'] as String?,
);

Map<String, dynamic> _$OrderEventToJson(_OrderEvent instance) =>
    <String, dynamic>{
      'id': instance.id,
      'order_id': instance.orderId,
      'to_status': _$OrderStatusEnumMap[instance.toStatus]!,
      'created_at': instance.createdAt.toIso8601String(),
      'from_status': ?_$OrderStatusEnumMap[instance.fromStatus],
      'note': ?instance.note,
    };
