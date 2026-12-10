import 'dart:async';

import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:customer/features/rewards/domain/rewards_copy.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// "Use a reward" on checkout, for the bag's restaurant (PRD §6.3).
/// The quote stays the authority: it re-runs when the bag changes.
class CheckoutRewardPicker extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final cart = ref.watch(cartControllerProvider);
    final list = ref.watch(membershipsProvider).value ?? const [];
    final m = list
        .where((x) => x.restaurantId == cart?.restaurantId)
        .firstOrNull;
    if (cart == null || m == null || m.rewards.isEmpty) {
      return const SizedBox.shrink();
    }
    final chosen = m.rewards.where((r) => r.id == cart.rewardId).firstOrNull;
    final available = m.rewards.where(m.canRedeem).toList();
    final notifier = ref.read(cartControllerProvider.notifier);

    if (chosen != null) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Prime29Icons.rewards),
        title: Text(chosen.name),
        subtitle: Text('${points(chosen.pointsCost)} points'),
        trailing: QuietButton(
          label: 'Remove',
          onPressed: () => notifier.setReward(null),
        ),
      );
    }
    if (available.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: s.s2),
        child: Text(
          'You have ${points(m.spendable)} points. '
          '${nextRewardLine(m)}.',
          style: context.text.bodyS,
        ),
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Prime29Icons.rewards),
      title: const Text('Use a reward'),
      subtitle: Text(
        '${points(m.spendable)} points · ${available.length} available',
      ),
      trailing: const Icon(Prime29Icons.chevronRight),
      onTap: () => unawaited(
        showPrime29Sheet<void>(
          context,
          builder: (context) => _Sheet(m: m, rewards: available),
        ),
      ),
    );
  }
}

class _Sheet extends ConsumerWidget {
  const new({required this.m, required this.rewards});

  final LoyaltyMembership m;
  final List<LoyaltyReward> rewards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    return Padding(
      padding: EdgeInsets.all(s.s5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Use a reward', style: context.text.titleL),
          SizedBox(height: s.s1),
          Text(
            'One reward per order. Points are held now and used when your '
            'order is done.',
            style: context.text.bodyS,
          ),
          SizedBox(height: s.s3),
          for (final r in rewards)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(r.name),
              subtitle: Text(rewardDetail(r)),
              trailing: Text(
                '${points(r.pointsCost)} pts',
                style: context.text.label,
              ),
              onTap: () {
                ref.read(cartControllerProvider.notifier).setReward(r.id);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    );
  }
}
