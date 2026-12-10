// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'restaurant.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Restaurant _$RestaurantFromJson(Map<String, dynamic> json) => _Restaurant(
  id: json['id'] as String,
  name: json['name'] as String,
  slug: json['slug'] as String,
  cuisine:
      (json['cuisine'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  priceLevel: (json['price_level'] as num?)?.toInt(),
  logoUrl: json['logo_url'] as String?,
  coverUrl: json['cover_url'] as String?,
  brandColor: json['brand_color'] as String?,
  description: json['description'] as String?,
  status:
      $enumDecodeNullable(_$RestaurantStatusEnumMap, json['status']) ??
      RestaurantStatus.live,
  showPriceDisclaimer: json['show_price_disclaimer'] as bool? ?? false,
  locations:
      (json['locations'] as List<dynamic>?)
          ?.map((e) => Location.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <Location>[],
);

Map<String, dynamic> _$RestaurantToJson(_Restaurant instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'slug': instance.slug,
      'cuisine': instance.cuisine,
      'price_level': ?instance.priceLevel,
      'logo_url': ?instance.logoUrl,
      'cover_url': ?instance.coverUrl,
      'brand_color': ?instance.brandColor,
      'description': ?instance.description,
      'status': _$RestaurantStatusEnumMap[instance.status]!,
      'show_price_disclaimer': instance.showPriceDisclaimer,
      'locations': instance.locations.map((e) => e.toJson()).toList(),
    };

const _$RestaurantStatusEnumMap = {
  RestaurantStatus.draft: 'draft',
  RestaurantStatus.pending: 'pending',
  RestaurantStatus.live: 'live',
  RestaurantStatus.suspended: 'suspended',
};

_Location _$LocationFromJson(Map<String, dynamic> json) => _Location(
  id: json['id'] as String,
  restaurantId: json['restaurant_id'] as String,
  name: json['name'] as String,
  line1: json['line1'] as String,
  city: json['city'] as String,
  state: json['state'] as String,
  zip: json['zip'] as String,
  lat: (json['lat'] as num).toDouble(),
  lng: (json['lng'] as num).toDouble(),
  line2: json['line2'] as String?,
  phone: json['phone'] as String?,
  timezone: json['timezone'] as String? ?? 'America/New_York',
  isOpenOverride:
      $enumDecodeNullable(_$OpenOverrideEnumMap, json['is_open_override']) ??
      OpenOverride.auto,
  pausedUntil: json['paused_until'] == null
      ? null
      : DateTime.parse(json['paused_until'] as String),
  busyExtraMinutes: (json['busy_extra_minutes'] as num?)?.toInt() ?? 0,
  defaultPrepMinutes: (json['default_prep_minutes'] as num?)?.toInt() ?? 20,
  acceptsDelivery: json['accepts_delivery'] as bool? ?? true,
  acceptsPickup: json['accepts_pickup'] as bool? ?? true,
  acceptsCurbside: json['accepts_curbside'] as bool? ?? false,
  schedulingDaysAhead: (json['scheduling_days_ahead'] as num?)?.toInt() ?? 3,
  leadTimeMinutes: (json['lead_time_minutes'] as num?)?.toInt() ?? 30,
  payAtStore: json['pay_at_store'] as bool? ?? false,
  pickupTipping: json['pickup_tipping'] as bool? ?? true,
  ratingAvg: (json['rating_avg'] as num?)?.toDouble(),
  ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
  openingHours:
      (json['opening_hours'] as List<dynamic>?)
          ?.map((e) => OpeningHours.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <OpeningHours>[],
);

Map<String, dynamic> _$LocationToJson(_Location instance) => <String, dynamic>{
  'id': instance.id,
  'restaurant_id': instance.restaurantId,
  'name': instance.name,
  'line1': instance.line1,
  'city': instance.city,
  'state': instance.state,
  'zip': instance.zip,
  'lat': instance.lat,
  'lng': instance.lng,
  'line2': ?instance.line2,
  'phone': ?instance.phone,
  'timezone': instance.timezone,
  'is_open_override': _$OpenOverrideEnumMap[instance.isOpenOverride]!,
  'paused_until': ?instance.pausedUntil?.toIso8601String(),
  'busy_extra_minutes': instance.busyExtraMinutes,
  'default_prep_minutes': instance.defaultPrepMinutes,
  'accepts_delivery': instance.acceptsDelivery,
  'accepts_pickup': instance.acceptsPickup,
  'accepts_curbside': instance.acceptsCurbside,
  'scheduling_days_ahead': instance.schedulingDaysAhead,
  'lead_time_minutes': instance.leadTimeMinutes,
  'pay_at_store': instance.payAtStore,
  'pickup_tipping': instance.pickupTipping,
  'rating_avg': ?instance.ratingAvg,
  'rating_count': instance.ratingCount,
  'opening_hours': instance.openingHours.map((e) => e.toJson()).toList(),
};

const _$OpenOverrideEnumMap = {
  OpenOverride.auto: 'auto',
  OpenOverride.paused: 'paused',
  OpenOverride.closed: 'closed',
};

_OpeningHours _$OpeningHoursFromJson(Map<String, dynamic> json) =>
    _OpeningHours(
      weekday: (json['weekday'] as num).toInt(),
      opens: json['opens'] as String,
      closes: json['closes'] as String,
    );

Map<String, dynamic> _$OpeningHoursToJson(_OpeningHours instance) =>
    <String, dynamic>{
      'weekday': instance.weekday,
      'opens': instance.opens,
      'closes': instance.closes,
    };

_Membership _$MembershipFromJson(Map<String, dynamic> json) => _Membership(
  id: json['id'] as String,
  restaurantId: json['restaurant_id'] as String,
  role: $enumDecode(_$MemberRoleEnumMap, json['role']),
  locationIds: (json['location_ids'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  active: json['active'] as bool? ?? true,
);

Map<String, dynamic> _$MembershipToJson(_Membership instance) =>
    <String, dynamic>{
      'id': instance.id,
      'restaurant_id': instance.restaurantId,
      'role': _$MemberRoleEnumMap[instance.role]!,
      'location_ids': ?instance.locationIds,
      'active': instance.active,
    };

const _$MemberRoleEnumMap = {
  MemberRole.staff: 'staff',
  MemberRole.manager: 'manager',
  MemberRole.owner: 'owner',
};
