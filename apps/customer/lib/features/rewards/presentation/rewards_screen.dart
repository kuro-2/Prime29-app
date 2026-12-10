import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:customer/features/rewards/domain/rewards_copy.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Rewards tab (DESIGN.md §8.8).
class RewardsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    if (ref.watch(currentUserProvider) == null) {
      return AppScaffold(
        title: 'Rewards',
        body: EmptyState(
          icon: Prime29Icons.rewards,
          title: 'Sign in to see your rewards',
          message: 'Collect points on every order and trade them for treats.',
          actionLabel: 'Sign in',
          onAction: () => unawaited(
            const SignInRoute(reason: 'Sign in to see your rewards')
                .push<bool>(context),
          ),
        ),
      );
    }
    return AppScaffold(
      title: 'Rewards',
      padded: false,
      body: switch (ref.watch(membershipsProvider)) {
        AsyncData(value: final list) when list.isEmpty => EmptyState(
          icon: Prime29Icons.rewards,
          title: 'Earn on every order',
          message:
              'Order from a restaurant with rewards and you join '
              'automatically.',
          actionLabel: 'Find restaurants',
          onAction: () => const HomeRoute().go(context),
        ),
        AsyncData(value: final list) => RefreshIndicator.adaptive(
          onRefresh: () => ref.refresh(membershipsProvider.future),
          child: _Programs(list: list),
        ),
        AsyncError(:final error) => EmptyState(
          icon: Prime29Icons.warning,
          title: "Couldn't load your rewards",
          message: error is AppFailure
              ? error.message
              : 'Check your connection and try again.',
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(membershipsProvider),
        ),
        _ => ListView(
          padding: EdgeInsets.all(s.s5),
          children: [
            Skeleton(height: s.s8 * 5, radius: context.radius.rL),
            SizedBox(height: s.s5),
            Skeleton(height: s.s8),
            SizedBox(height: s.s3),
            Skeleton(height: s.s8 * 3),
          ],
        ),
      },
    );
  }
}

class _Programs extends ConsumerWidget {
  const new({required this.list});

  final List<LoyaltyMembership> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final selectedId = ref.watch(selectedProgramProvider);
    final m = list.firstWhere(
      (x) => x.accountId == selectedId,
      orElse: () => list.first,
    );
    return ListView(
      padding: EdgeInsets.symmetric(vertical: s.s4),
      children: [
        SizedBox(
          height: s.s8 * 5,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: s.s5),
            itemCount: list.length,
            separatorBuilder: (_, _) => SizedBox(width: s.s3),
            itemBuilder: (context, i) {
              final p = list[i];
              return SizedBox(
                width: list.length == 1
                    ? MediaQuery.sizeOf(context).width - s.s5 * 2
                    : s.s8 * 9,
                child: Semantics(
                  selected: p.accountId == m.accountId,
                  child: LoyaltyCard(
                    restaurantName: p.restaurantName,
                    points: p.spendable,
                    tierName: p.tier?.name ?? 'Member',
                    nextRewardLabel: nextRewardLine(p),
                    progress: p.rewardProgress,
                    brandColor: colorFromHex(p.brandColor),
                    logoUrl: p.logoUrl,
                    onTap: () => ref
                        .read(selectedProgramProvider.notifier)
                        .select(p.accountId),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: s.s5),
          child: _ProgramDetail(m: m),
        ),
      ],
    );
  }
}

class _ProgramDetail extends ConsumerWidget {
  const new({required this.m});

  final LoyaltyMembership m;

  void _use(BuildContext context, WidgetRef ref, LoyaltyReward r) {
    switch (ref.read(rewardsControllerProvider).use(m, r)) {
      case UseRewardOutcome.added:
        showPrime29Snackbar(
          context,
          '${r.name} added to your bag',
          actionLabel: 'View bag',
          onAction: () => unawaited(const CartRoute().push<void>(context)),
        );
      case UseRewardOutcome.startOrder:
        showPrime29Snackbar(
          context,
          'Add items from ${m.restaurantName}, then use ${r.name} at '
          'checkout.',
          actionLabel: m.restaurantSlug == null ? null : 'Order',
          onAction: m.restaurantSlug == null
              ? null
              : () => unawaited(
                  RestaurantRoute(slug: m.restaurantSlug!).push<void>(context),
                ),
        );
      case UseRewardOutcome.notEnough:
        showPrime29Snackbar(
          context,
          m.flagged
              ? 'Rewards are paused on this account. Please contact '
                    '${m.restaurantName}.'
              : m.unlocked(r)
              ? 'You need ${points(r.pointsCost - m.spendable)} more points.'
              : '${r.name} unlocks at a higher tier.',
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final c = context.tokens;
    final now = ref.watch(clockProvider)();
    final rewards = [
      ...m.rewards.where(m.canRedeem),
      ...m.rewards.where((r) => !m.canRedeem(r)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: s.s5),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    points(m.spendable),
                    style: context.text.displayL,
                    semanticsLabel: '${points(m.spendable)} points',
                  ),
                  Text(
                    'points at ${m.restaurantName}',
                    style: context.text.bodyS,
                  ),
                  SizedBox(height: s.s2),
                  Prime29Tag(
                    label: m.tier?.name ?? 'Member',
                    tone: Tone.rewards,
                    icon: Prime29Icons.crown,
                  ),
                ],
              ),
            ),
            ProgressRing(
              progress: m.rewardProgress,
              size: s.s8 * 2,
              child: Icon(Prime29Icons.rewards, color: c.saffron),
            ),
          ],
        ),
        SizedBox(height: s.s2),
        Text(nextRewardLine(m), style: context.text.bodyS),
        SizedBox(height: s.s4),
        Text(tierLine(m), style: context.text.label),
        SizedBox(height: s.s2),
        ClipRRect(
          borderRadius: context.radius.rFull,
          child: LinearProgressIndicator(
            value: m.tierProgress,
            minHeight: s.s2,
            color: c.saffron,
            backgroundColor: c.saffronTint,
            semanticsLabel: tierLine(m),
          ),
        ),
        if (m.pending > 0) ...[
          SizedBox(height: s.s3),
          Text(
            '${points(m.pending)} points pending — they unlock when your '
            'order is done.',
            style: context.text.bodyS,
          ),
        ],
        if (m.tierGraceUntil case final until?) ...[
          SizedBox(height: s.s4),
          InfoBanner(
            tone: Tone.warning,
            title: 'Keep your ${m.tier?.name ?? ''} status',
            message:
                'Order by ${UsFormat.day(until, now: now)} to stay at this '
                'tier.',
          ),
        ],
        if (m.flagged) ...[
          SizedBox(height: s.s4),
          InfoBanner(
            tone: Tone.warning,
            message:
                'Rewards are paused on this account. Please contact '
                '${m.restaurantName}.',
          ),
        ],
        SizedBox(height: s.s6),
        const SectionHeader(title: 'Rewards'),
        if (rewards.isEmpty)
          Text('No rewards yet — check back soon.', style: context.text.bodyS)
        else
          Wrap(
            spacing: s.s3,
            runSpacing: s.s3,
            children: [
              for (final r in rewards)
                SizedBox(
                  width: s.s8 * 5,
                  child: RewardTile(
                    name: r.name,
                    pointsCost: r.pointsCost,
                    pointsNeeded: m.canRedeem(r)
                        ? null
                        : (r.pointsCost - m.spendable).clamp(0, r.pointsCost),
                    onTap: () => _use(context, ref, r),
                  ),
                ),
            ],
          ),
        SizedBox(height: s.s6),
        const SectionHeader(title: 'How it works'),
        for (final (icon, text) in [
          (
            Prime29Icons.bag,
            'Earn ${m.pointsPerDollar.round()} points for every \$1 you spend.',
          ),
          (
            Prime29Icons.clock,
            'Points unlock when your order is picked up or delivered.',
          ),
          (Prime29Icons.rewards, 'Trade points for rewards at checkout.'),
        ])
          Padding(
            padding: EdgeInsets.only(bottom: s.s3),
            child: Row(
              children: [
                Icon(icon, color: c.saffron),
                SizedBox(width: s.s3),
                Expanded(child: Text(text)),
              ],
            ),
          ),
        if (m.referralPointsReferrer > 0 || m.referralPointsReferee > 0) ...[
          SizedBox(height: s.s4),
          _ReferCard(m: m),
        ],
        const _BirthdayCard(),
        SizedBox(height: s.s6),
        const SectionHeader(title: 'Activity'),
        _Activity(accountId: m.accountId),
      ],
    );
  }
}

class _ReferCard extends ConsumerStatefulWidget {
  const new({required this.m});

  final LoyaltyMembership m;

  @override
  ConsumerState<_ReferCard> createState() => _ReferCardState();
}

class _ReferCardState extends ConsumerState<_ReferCard> {
  final _code = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref
        .read(rewardsControllerProvider)
        .applyCode(widget.m, _code.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      showPrime29Snackbar(
        context,
        "Code added. You'll both get points after your first order.",
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final m = widget.m;
    final min = m.referralMinOrderCents > 0
        ? ' of ${Money(m.referralMinOrderCents).format()} or more'
        : '';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.saffronTint,
        borderRadius: context.radius.rL,
      ),
      child: Padding(
        padding: EdgeInsets.all(s.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Refer a friend', style: context.text.titleM),
            SizedBox(height: s.s1),
            Text(
              'Your friend gets ${points(m.referralPointsReferee)} points and '
              'you get ${points(m.referralPointsReferrer)} after their first '
              'order$min.',
              style: context.text.bodyS,
            ),
            SizedBox(height: s.s3),
            Row(
              children: [
                Expanded(
                  child: Text(
                    m.referralCode,
                    style: context.text.mono,
                    semanticsLabel:
                        'Your code ${m.referralCode.split('').join(' ')}',
                  ),
                ),
                Prime29IconButton(
                  icon: Prime29Icons.copy,
                  semanticLabel: 'Copy code',
                  onPressed: () {
                    unawaited(
                      Clipboard.setData(ClipboardData(text: m.referralCode)),
                    );
                    showPrime29Snackbar(context, 'Code copied');
                  },
                ),
                Prime29IconButton(
                  icon: Prime29Icons.share,
                  semanticLabel: 'Share code',
                  onPressed: () => unawaited(
                    SharePlus.instance.share(
                      ShareParams(
                        text:
                            'Try ${m.restaurantName} on Prime29! Use my code '
                            '${m.referralCode} for '
                            '${points(m.referralPointsReferee)} bonus points: '
                            'https://app.prime29.com/r/${m.restaurantSlug ?? ''}',
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (m.referredBy == null) ...[
              SizedBox(height: s.s3),
              Prime29TextField(
                label: "Have a friend's code?",
                controller: _code,
                error: _error,
                enabled: !_busy,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => unawaited(_apply()),
              ),
              SizedBox(height: s.s2),
              SecondaryButton(
                label: 'Apply code',
                onPressed: _busy ? null : () => unawaited(_apply()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BirthdayCard extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final profile = ref.watch(myProfileProvider).value;
    if (profile == null || profile.birthday != null) {
      return const SizedBox.shrink();
    }
    final now = ref.watch(clockProvider)();
    return Padding(
      padding: EdgeInsets.only(top: s.s4),
      child: InfoBanner(
        tone: Tone.rewards,
        title: 'Get a birthday treat',
        message:
            'Add your birthday for a gift each year. It needs to be on file '
            '30 days before.',
        actionLabel: 'Add birthday',
        onAction: () async {
          final day = await showDatePicker(
            context: context,
            initialDate: DateTime(now.year - 25, now.month, now.day),
            firstDate: DateTime(now.year - 110),
            lastDate: DateTime(now.year - 13, now.month, now.day),
            helpText: 'Your birthday',
          );
          if (day == null || !context.mounted) return;
          final error = await ref
              .read(rewardsControllerProvider)
              .setBirthday(day);
          if (context.mounted) {
            showPrime29Snackbar(context, error ?? 'Birthday saved 🎂');
          }
        },
      ),
    );
  }
}

class _Activity extends ConsumerWidget {
  const new({required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final c = context.tokens;
    final now = ref.watch(clockProvider)();
    return switch (ref.watch(activityProvider(accountId))) {
      AsyncData(value: final rows) when rows.isEmpty => Text(
        'Your points history shows up here after your first order.',
        style: context.text.bodyS,
      ),
      AsyncData(value: final rows) => Column(
        children: [
          for (final e in rows.take(30))
            Padding(
              padding: EdgeInsets.symmetric(vertical: s.s2),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(activityTitle(e)),
                        Text(
                          UsFormat.day(e.createdAt, now: now),
                          style: context.text.bodyS,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    signedPoints(e.points),
                    style: context.text.label.copyWith(
                      color: e.isPending
                          ? c.inkMuted
                          : e.points >= 0
                          ? c.basil
                          : c.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      AsyncError() => Text(
        "Couldn't load activity. Pull to refresh.",
        style: context.text.bodyS,
      ),
      _ => Skeleton(height: s.s8 * 2),
    };
  }
}
