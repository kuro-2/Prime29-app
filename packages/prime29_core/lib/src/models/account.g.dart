// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Profile _$ProfileFromJson(Map<String, dynamic> json) => _Profile(
  id: json['id'] as String,
  fullName: json['full_name'] as String?,
  phone: json['phone'] as String?,
  email: json['email'] as String?,
  birthday: json['birthday'] == null
      ? null
      : DateTime.parse(json['birthday'] as String),
  avatarUrl: json['avatar_url'] as String?,
  marketingPush: json['marketing_push'] as bool? ?? false,
  marketingEmail: json['marketing_email'] as bool? ?? false,
  marketingSms: json['marketing_sms'] as bool? ?? false,
  smsTransactional: json['sms_transactional'] as bool? ?? false,
);

Map<String, dynamic> _$ProfileToJson(_Profile instance) => <String, dynamic>{
  'id': instance.id,
  'full_name': ?instance.fullName,
  'phone': ?instance.phone,
  'email': ?instance.email,
  'birthday': ?instance.birthday?.toIso8601String(),
  'avatar_url': ?instance.avatarUrl,
  'marketing_push': instance.marketingPush,
  'marketing_email': instance.marketingEmail,
  'marketing_sms': instance.marketingSms,
  'sms_transactional': instance.smsTransactional,
};

_Address _$AddressFromJson(Map<String, dynamic> json) => _Address(
  id: json['id'] as String,
  line1: json['line1'] as String,
  city: json['city'] as String,
  state: json['state'] as String,
  zip: json['zip'] as String,
  label: json['label'] as String? ?? 'Home',
  line2: json['line2'] as String?,
  lat: (json['lat'] as num?)?.toDouble(),
  lng: (json['lng'] as num?)?.toDouble(),
  instructions: json['instructions'] as String?,
  dropoffType:
      $enumDecodeNullable(_$DropoffTypeEnumMap, json['dropoff_type']) ??
      DropoffType.leaveAtDoor,
  isDefault: json['is_default'] as bool? ?? false,
);

Map<String, dynamic> _$AddressToJson(_Address instance) => <String, dynamic>{
  'id': instance.id,
  'line1': instance.line1,
  'city': instance.city,
  'state': instance.state,
  'zip': instance.zip,
  'label': instance.label,
  'line2': ?instance.line2,
  'lat': ?instance.lat,
  'lng': ?instance.lng,
  'instructions': ?instance.instructions,
  'dropoff_type': _$DropoffTypeEnumMap[instance.dropoffType]!,
  'is_default': instance.isDefault,
};

const _$DropoffTypeEnumMap = {
  DropoffType.leaveAtDoor: 'leave_at_door',
  DropoffType.handToMe: 'hand_to_me',
  DropoffType.meetOutside: 'meet_outside',
};

_LoyaltyBalance _$LoyaltyBalanceFromJson(Map<String, dynamic> json) =>
    _LoyaltyBalance(
      accountId: json['account_id'] as String,
      programId: json['program_id'] as String,
      available: (json['available'] as num?)?.toInt() ?? 0,
      pending: (json['pending'] as num?)?.toInt() ?? 0,
      reserved: (json['reserved'] as num?)?.toInt() ?? 0,
      earned12m: (json['earned12m'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$LoyaltyBalanceToJson(_LoyaltyBalance instance) =>
    <String, dynamic>{
      'account_id': instance.accountId,
      'program_id': instance.programId,
      'available': instance.available,
      'pending': instance.pending,
      'reserved': instance.reserved,
      'earned12m': instance.earned12m,
    };

_Reward _$RewardFromJson(Map<String, dynamic> json) => _Reward(
  id: json['id'] as String,
  programId: json['program_id'] as String,
  name: json['name'] as String,
  pointsCost: (json['points_cost'] as num).toInt(),
  type: $enumDecode(_$RewardTypeEnumMap, json['type']),
  description: json['description'] as String?,
  imagePath: json['image_path'] as String?,
  itemId: json['item_id'] as String?,
  value: (json['value'] as num?)?.toInt() ?? 0,
  minSubtotalCents: (json['min_subtotal_cents'] as num?)?.toInt() ?? 0,
  tierId: json['tier_id'] as String?,
);

Map<String, dynamic> _$RewardToJson(_Reward instance) => <String, dynamic>{
  'id': instance.id,
  'program_id': instance.programId,
  'name': instance.name,
  'points_cost': instance.pointsCost,
  'type': _$RewardTypeEnumMap[instance.type]!,
  'description': ?instance.description,
  'image_path': ?instance.imagePath,
  'item_id': ?instance.itemId,
  'value': instance.value,
  'min_subtotal_cents': instance.minSubtotalCents,
  'tier_id': ?instance.tierId,
};

const _$RewardTypeEnumMap = {
  RewardType.freeItem: 'free_item',
  RewardType.amountOff: 'amount_off',
  RewardType.percentOff: 'percent_off',
  RewardType.freeDelivery: 'free_delivery',
};
