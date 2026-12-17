import 'package:customer/features/orders/application/order_providers.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

/// Every 2,500 points earns a $250 credit (The Cut).
const int cutCreditPoints = 2500;
const int cutCreditCents = 25000;

/// Points across every PCD restaurant program (0 when signed out). The
/// ledger on the server is the authority; this only adds them up.
final Provider<int> cutPointsProvider = Provider<int>(
  (ref) =>
      ref
          .watch(membershipsProvider)
          .value
          ?.fold<int>(0, (sum, m) => sum + m.available) ??
      0,
);

/// Points still needed for the next credit.
int pointsToNextCredit(int points) =>
    cutCreditPoints - (points % cutCreditPoints);

/// Invitation threshold: $5,000 at PCD restaurants in a calendar year.
const int cutInviteCents = 500000;

/// What the guest has spent with us this year (finished orders only).
final Provider<int> yearSpendProvider = Provider<int>((ref) {
  final year = DateTime.now().year;
  return [
    for (final o in ref.watch(myOrdersProvider).value ?? const <OrderDetail>[])
      if (o.order.status.isFinished && o.order.createdAt.toLocal().year == year)
        o.order.totalCents - o.order.refundedCents,
  ].fold<int>(0, (a, b) => a + b);
});

/// How much of the member profile is filled in (0–[profileTotal]).
final Provider<int> profileDoneProvider = Provider<int>((ref) {
  final e = ref.watch(experienceProvider);
  return e.details.length +
      (e.nutrition == 'Hide' ? 0 : 1) +
      (e.diet.isEmpty ? 0 : 1);
});

/// "$5,000".
final String cutInviteLabel = const Money(cutInviteCents).format();
