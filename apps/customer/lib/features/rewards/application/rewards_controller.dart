import 'package:customer/app/providers.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

/// The signed-in customer's programs (empty when signed out).
final FutureProvider<List<LoyaltyMembership>> membershipsProvider =
    FutureProvider.autoDispose<List<LoyaltyMembership>>((ref) async {
      if (ref.watch(currentUserProvider) == null) return const [];
      final res = await ref.watch(loyaltyRepositoryProvider).myMemberships();
      if (res.failureOrNull case final f?) throw f;
      return res.valueOrNull!;
    });

/// The program card the customer picked (null → the first).
final NotifierProvider<SelectedProgram, String?> selectedProgramProvider =
    NotifierProvider<SelectedProgram, String?>(SelectedProgram.new);

class SelectedProgram extends Notifier<String?> {
  @override
  String? build() => null;

  // A verb reads better at call sites than a setter here.
  // ignore: use_setters_to_change_properties
  void select(String accountId) => state = accountId;
}

final FutureProviderFamily<List<LedgerEntry>, String> activityProvider =
    FutureProvider.autoDispose.family<List<LedgerEntry>, String>((
      ref,
      accountId,
    ) async {
      final res = await ref
          .watch(loyaltyRepositoryProvider)
          .activity(accountId);
      if (res.failureOrNull case final f?) throw f;
      return res.valueOrNull!;
    });

final FutureProvider<Profile?>
myProfileProvider = FutureProvider.autoDispose<Profile?>((ref) async {
  if (ref.watch(currentUserProvider) == null) return null;
  return (await ref.watch(authRepositoryProvider).currentProfile()).valueOrNull;
});

/// What happened when the customer tapped a reward.
enum UseRewardOutcome { added, startOrder, notEnough }

class RewardsController {
  new(this._ref);

  final Ref _ref;

  /// Puts the reward on the bag when the bag is from this restaurant.
  UseRewardOutcome use(LoyaltyMembership m, LoyaltyReward r) {
    if (!m.canRedeem(r)) return UseRewardOutcome.notEnough;
    final cart = _ref.read(cartControllerProvider);
    if (cart == null ||
        cart.restaurantId != m.restaurantId ||
        cart.lines.isEmpty) {
      return UseRewardOutcome.startOrder;
    }
    _ref.read(cartControllerProvider.notifier).setReward(r.id);
    return UseRewardOutcome.added;
  }

  /// Returns an error message or null.
  Future<String?> applyCode(LoyaltyMembership m, String code) async {
    final c = code.trim();
    if (c.length < 4) return 'Enter the code your friend shared.';
    final res = await _ref
        .read(loyaltyRepositoryProvider)
        .applyReferralCode(m.programId, c);
    _ref.invalidate(membershipsProvider);
    return res.failureOrNull?.message;
  }

  Future<String?> setBirthday(DateTime day) async {
    final repo = _ref.read(authRepositoryProvider);
    final profile = (await repo.currentProfile()).valueOrNull;
    if (profile == null) return 'Sign in first.';
    final res = await repo.updateProfile(profile.copyWith(birthday: day));
    _ref.invalidate(myProfileProvider);
    return res.failureOrNull?.message;
  }
}

final rewardsControllerProvider = Provider<RewardsController>(
  RewardsController.new,
);
