import 'package:json_annotation/json_annotation.dart';

@JsonEnum(fieldRename: FieldRename.snake)
enum FulfillmentMode { delivery, pickup, curbside }

@JsonEnum(fieldRename: FieldRename.snake)
enum RestaurantStatus { draft, pending, live, suspended }

@JsonEnum(fieldRename: FieldRename.snake)
enum OpenOverride { auto, paused, closed }

@JsonEnum(fieldRename: FieldRename.snake)
enum MemberRole {
  staff,
  manager,
  owner;

  bool atLeast(MemberRole other) => index >= other.index;
}

@JsonEnum(fieldRename: FieldRename.snake)
enum ModifierSelection { single, multi }

@JsonEnum(fieldRename: FieldRename.snake)
enum DropoffType { leaveAtDoor, handToMe, meetOutside }

/// PRD §7 order state machine.
@JsonEnum(fieldRename: FieldRename.snake)
enum OrderStatus {
  pendingPayment,
  paymentFailed,
  placed,
  accepted,
  preparing,
  ready,
  outForDelivery,
  pickedUp,
  delivered,
  rejected,
  cancelled,
  cancelledByStore,
  refunded;

  bool get isActive =>
      const {placed, accepted, preparing, ready, outForDelivery}.contains(this);

  bool get isFinished => const {pickedUp, delivered}.contains(this);

  bool get isCancelled => const {
    rejected,
    cancelled,
    cancelledByStore,
    refunded,
    paymentFailed,
  }.contains(this);
}

@JsonEnum(fieldRename: FieldRename.snake)
enum RewardType { freeItem, amountOff, percentOff, freeDelivery }

@JsonEnum(fieldRename: FieldRename.snake)
enum PromotionType { percentOff, amountOff, freeItem, bogo, freeDelivery }

@JsonEnum(fieldRename: FieldRename.snake)
enum LedgerType {
  earnPending,
  earnConfirm,
  earnVoid,
  redeemReserve,
  redeemCapture,
  redeemRelease,
  expire,
  adjust,
  bonus,
  referral,
  birthday,
}

@JsonEnum(fieldRename: FieldRename.snake)
enum LedgerStatus {
  pending,
  available,
  reserved,
  @JsonValue('void')
  voided,
}
