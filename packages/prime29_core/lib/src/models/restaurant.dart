import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:prime29_core/src/models/enums.dart';

part 'restaurant.freezed.dart';
part 'restaurant.g.dart';

@freezed
abstract class Restaurant with _$Restaurant {
  const factory({
    required String id,
    required String name,
    required String slug,
    @Default(<String>[]) List<String> cuisine,
    int? priceLevel,
    String? logoUrl,
    String? coverUrl,
    String? brandColor,
    String? description,
    @Default(RestaurantStatus.live) RestaurantStatus status,
    @Default(false) bool showPriceDisclaimer,
    @Default(<Location>[]) List<Location> locations,
  }) = _Restaurant;

  factory fromJson(Map<String, dynamic> json) => _$RestaurantFromJson(json);
}

@freezed
abstract class Location with _$Location {
  const factory({
    required String id,
    required String restaurantId,
    required String name,
    required String line1,
    required String city,
    required String state,
    required String zip,
    required double lat,
    required double lng,
    String? line2,
    String? phone,
    @Default('America/New_York') String timezone,
    @Default(OpenOverride.auto) OpenOverride isOpenOverride,
    DateTime? pausedUntil,
    @Default(0) int busyExtraMinutes,
    @Default(20) int defaultPrepMinutes,
    @Default(true) bool acceptsDelivery,
    @Default(true) bool acceptsPickup,
    @Default(false) bool acceptsCurbside,
    @Default(3) int schedulingDaysAhead,
    @Default(30) int leadTimeMinutes,
    @Default(false) bool payAtStore,
    @Default(true) bool pickupTipping,
    double? ratingAvg,
    @Default(0) int ratingCount,
    @Default(<OpeningHours>[]) List<OpeningHours> openingHours,
  }) = _Location;

  factory fromJson(Map<String, dynamic> json) => _$LocationFromJson(json);
}

/// One opening range. `weekday` 0 = Sunday. Times are "HH:MM:SS" local to
/// the location; `closes <= opens` means the range runs past midnight.
@freezed
abstract class OpeningHours with _$OpeningHours {
  const factory({
    required int weekday,
    required String opens,
    required String closes,
  }) = _OpeningHours;

  factory fromJson(Map<String, dynamic> json) => _$OpeningHoursFromJson(json);
}

@freezed
abstract class Membership with _$Membership {
  const factory({
    required String id,
    required String restaurantId,
    required MemberRole role,
    List<String>? locationIds,
    @Default(true) bool active,
  }) = _Membership;

  factory fromJson(Map<String, dynamic> json) => _$MembershipFromJson(json);
}
