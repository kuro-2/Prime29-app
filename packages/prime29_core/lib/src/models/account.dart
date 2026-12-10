import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:prime29_core/src/models/enums.dart';

part 'account.freezed.dart';
part 'account.g.dart';

@freezed
abstract class Profile with _$Profile {
  const factory({
    required String id,
    String? fullName,
    String? phone,
    String? email,
    DateTime? birthday,
    String? avatarUrl,
    @Default(false) bool marketingPush,
    @Default(false) bool marketingEmail,
    @Default(false) bool marketingSms,
    @Default(false) bool smsTransactional,
  }) = _Profile;

  const new _();

  factory fromJson(Map<String, dynamic> json) => _$ProfileFromJson(json);

  String? get firstName {
    final n = fullName?.trim();
    if (n == null || n.isEmpty) return null;
    return n.split(RegExp(r'\s+')).first;
  }
}

@freezed
abstract class Address with _$Address {
  const factory({
    required String id,
    required String line1,
    required String city,
    required String state,
    required String zip,
    @Default('Home') String label,
    String? line2,
    double? lat,
    double? lng,
    String? instructions,
    @Default(DropoffType.leaveAtDoor) DropoffType dropoffType,
    @Default(false) bool isDefault,
  }) = _Address;

  const new _();

  factory fromJson(Map<String, dynamic> json) => _$AddressFromJson(json);

  /// "221 Washington St, Apt 4B"
  String get shortLine => line2 == null ? line1 : '$line1, $line2';

  /// "Hoboken, NJ 07030"
  String get cityLine => '$city, $state $zip';
}

@freezed
abstract class LoyaltyBalance with _$LoyaltyBalance {
  const factory({
    required String accountId,
    required String programId,
    @Default(0) int available,
    @Default(0) int pending,
    @Default(0) int reserved,
    @Default(0) int earned12m,
  }) = _LoyaltyBalance;

  factory fromJson(Map<String, dynamic> json) => _$LoyaltyBalanceFromJson(json);
}

@freezed
abstract class Reward with _$Reward {
  const factory({
    required String id,
    required String programId,
    required String name,
    required int pointsCost,
    required RewardType type,
    String? description,
    String? imagePath,
    String? itemId,
    @Default(0) int value,
    @Default(0) int minSubtotalCents,
    String? tierId,
  }) = _Reward;

  factory fromJson(Map<String, dynamic> json) => _$RewardFromJson(json);
}
