import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/cut/application/cut_providers.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

final NumberFormat _n = NumberFormat.decimalPattern('en_US');

/// The Cut: the member's card, points gauge, benefits, table card and
/// profile progress; for everyone else, the members-only door.
class CutScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(isMemberProvider) ? const _MemberView() : const _Door();
}

/// Glass panel over the photo (no blur: a dark translucent fill).
class _Glass extends StatelessWidget {
  const new({required this.child, this.padding, this.onTap});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final r = BorderRadius.circular(18);
    return Material(
      color: c.bar.withValues(alpha: 0.78),
      shape: RoundedRectangleBorder(
        borderRadius: r,
        side: BorderSide(color: c.ink.withValues(alpha: 0.14)),
      ),
      child: InkWell(
        borderRadius: r,
        onTap: onTap,
        child: Padding(
          padding: padding ?? const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: child,
        ),
      ),
    );
  }
}

class _MemberView extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final e = ref.watch(experienceProvider);
    final profile = ref.watch(myProfileProvider).value;
    final user = ref.watch(currentUserProvider);
    final name = profile?.fullName ?? user?.email ?? 'Member';
    final points = ref.watch(cutPointsProvider);
    final inCycle = points % cutCreditPoints;
    final toNext = pointsToNextCredit(points);
    final done = ref.watch(profileDoneProvider);
    final total = profileTotal();
    final family = e.family.length;
    final since = e.memberSince ?? DateTime.now().year;
    final familyNote = family == 0 ? '' : ' · Family of ${family + 1}';
    final goal = _n.format(cutCreditPoints);

    return Scaffold(
      backgroundColor: c.deep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CoverImage('assets/pcd/cut_member_bg.jpg'),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  c.deep.withValues(alpha: 0.6),
                  c.deep.withValues(alpha: 0.35),
                  c.deep.withValues(alpha: 0.55),
                  c.deep.withValues(alpha: 0.88),
                ],
                stops: const [0, 0.3, 0.6, 1],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                s.screenPhone,
                s.s3,
                s.screenPhone,
                s.s6,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text.rich(
                                TextSpan(
                                  text: 'The Cut',
                                  children: [
                                    TextSpan(
                                      text: '.',
                                      style: TextStyle(color: c.red),
                                    ),
                                  ],
                                ),
                                style: t.displayS,
                              ),
                              SizedBox(width: s.s2),
                              Icon(
                                Prime29Icons.diamondFill,
                                size: 18,
                                color: c.ink,
                              ),
                            ],
                          ),
                          Text(
                            'Exclusive · Members Only',
                            style: t.labelS.copyWith(
                              color: c.inkMuted,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    CircleAction(
                      onMedia: true,
                      icon: Prime29Icons.qrCode,
                      semanticLabel: 'Scan & Pay',
                      onPressed: () =>
                          unawaited(const WalletRoute().push<void>(context)),
                    ),
                  ],
                ),
                SizedBox(height: s.s4),
                // The membership card.
                StripePanel(
                  padding: const EdgeInsets.all(18),
                  radius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 114,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            BrandMark(
                              PcdAssets.theCut,
                              height: 40,
                              label: 'The Cut',
                            ),
                            Spacer(),
                            StatusTag('Diamond'),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.titleM.copyWith(fontSize: 18),
                                  ),
                                  Text(
                                    'Member since $since'
                                    '$familyNote',
                                    style: t.bodyS.copyWith(color: c.inkMuted),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${_n.format(points)} pts',
                              style: t.bodyS.copyWith(color: c.soft),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: s.s4),
                _Glass(
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Kicker(
                          'Points to Your Next Credit',
                          color: c.soft,
                        ),
                      ),
                      SizedBox(height: s.s2),
                      Semantics(
                        label: '${_n.format(inCycle)} of $goal points',
                        excludeSemantics: true,
                        child: PointsGauge(
                          value: inCycle / cutCreditPoints,
                          child: Stack(
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                top: 46,
                                child: Column(
                                  children: [
                                    Text(
                                      _n.format(inCycle),
                                      style: t.displayM.copyWith(height: 1.1),
                                    ),
                                    Text(
                                      'of ${_n.format(cutCreditPoints)} pts',
                                      style: t.bodyS.copyWith(
                                        color: c.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                left: 14,
                                bottom: 2,
                                child: Text(
                                  '0',
                                  style: t.labelS.copyWith(color: c.inkMuted),
                                ),
                              ),
                              Positioned(
                                right: 4,
                                bottom: 2,
                                child: Text(
                                  _n.format(cutCreditPoints),
                                  style: t.labelS.copyWith(color: c.inkMuted),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: s.s2),
                      Text.rich(
                        TextSpan(
                          text:
                              '${_n.format(toNext)} more points earns '
                              'your next ',
                          children: [
                            TextSpan(
                              text: r'$250 credit',
                              style: t.bodyM.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: t.bodyM.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: s.s4),
                _Glass(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Kicker('Your Diamond Benefits', color: c.soft),
                      SizedBox(height: s.s1),
                      const DetailRow('Food discount', '10% off, automatic'),
                      const DetailRow('Points credit', r'$250 every 2,500 pts'),
                      const DetailRow('Birthday credit', r'$75 · birth month'),
                      const DetailRow(
                        'First in line',
                        'Priority seating',
                        last: true,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: s.s4),
                _Glass(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 74,
                            height: 64,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: StripePanel(
                                radius: context.radius.rXs,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                child: const BrandMark(
                                  PcdAssets.theCut,
                                  width: 40,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: s.s3 + 2),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Kicker('Your Table Card', color: c.soft),
                                SizedBox(height: s.s1),
                                Text(
                                  e.tableCard
                                      ? 'Your table card will be set at your '
                                            'table, so the team knows it’s you.'
                                      : 'Prefer to dine quietly? Your table '
                                            'card stays off.',
                                  style: t.bodyM.copyWith(height: 1.45),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: s.s2),
                      Divider(color: c.ink.withValues(alpha: 0.12), height: 1),
                      PcdSwitch(
                        value: e.tableCard,
                        onChanged: (on) => ref
                            .read(experienceProvider.notifier)
                            .setTableCard(on: on),
                        label: 'Set it at my table on my next visit',
                      ),
                    ],
                  ),
                ),
                SizedBox(height: s.s4),
                _Glass(
                  onTap: () =>
                      unawaited(const AccountRoute().push<void>(context)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(child: Kicker('Your Member Profile')),
                          Text(
                            '$done of $total',
                            style: t.bodyS.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: s.s2 + 2),
                      RedProgress(value: done / total),
                      SizedBox(height: s.s2 + 2),
                      Text(
                        done >= total
                            ? 'Your profile is complete. Every team knows how '
                                  'you like it.'
                            : 'Tell us your usual drink, your favorite seat '
                                  'and your celebrations, so every PCD team '
                                  'knows how you like it.',
                        style: t.bodyM.copyWith(height: 1.45),
                      ),
                      SizedBox(height: s.s3),
                      PillButton(
                        label: done >= total
                            ? 'View Profile'
                            : 'Complete Profile',
                        height: 44,
                        expand: true,
                        onPressed: () =>
                            unawaited(const AccountRoute().push<void>(context)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Members only: a still of the grill under fine stripes, the mark, and
/// the ways in.
class _Door extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_Door> createState() => _DoorState();
}

class _DoorState extends ConsumerState<_Door> {
  bool _info = false;

  @override
  Widget build(BuildContext context) {
    if (_info) {
      return _Discover(onBack: () => setState(() => _info = false));
    }
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final signedIn = ref.watch(currentUserProvider) != null;
    return Scaffold(
      backgroundColor: c.deep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CoverImage('assets/pcd/reel_prime29.jpg'),
          IgnorePointer(
            child: CustomPaint(
              painter: StripePainter(
                color: c.deep.withValues(alpha: 0.35),
                gap: 9,
                width: 5,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  c.deep.withValues(alpha: 0.3),
                  c.deep.withValues(alpha: 0.55),
                  c.deep.withValues(alpha: 0.92),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 34),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const BrandMark(
                    PcdAssets.theCut,
                    width: 270,
                    label: 'The Cut',
                  ),
                  SizedBox(height: s.s3 + 2),
                  Text(
                    'Members only',
                    style: t.titleL.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  SizedBox(height: s.s6),
                  if (!signedIn)
                    PrimaryButton(
                      label: 'Sign In',
                      onPressed: () =>
                          unawaited(const SignInRoute().push<bool>(context)),
                    )
                  else
                    PrimaryButton(
                      label: 'Discover The Cut',
                      onPressed: () => setState(() => _info = true),
                    ),
                  SizedBox(height: s.s3),
                  if (!signedIn)
                    SecondaryButton(
                      label: 'Discover The Cut',
                      onPressed: () => setState(() => _info = true),
                    ),
                  SizedBox(height: s.s4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Invited? ',
                        style: t.bodyL.copyWith(fontSize: 17, color: c.soft),
                      ),
                      GestureDetector(
                        onTap: () => unawaited(
                          const ActivateRoute().push<void>(context),
                        ),
                        child: Text(
                          'Activate it',
                          style: t.bodyL.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: c.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// About The Cut: the two levels, what members get, how invitations work
/// and this year's progress toward one.
class _Discover extends ConsumerWidget {
  const new({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final signedIn = ref.watch(currentUserProvider) != null;
    final spent = ref.watch(yearSpendProvider);
    final left = (cutInviteCents - spent).clamp(0, cutInviteCents);
    Widget level(
      String name,
      List<(String, String)> rows, {
      bool diamond = false,
    }) => PcdCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(name, style: t.titleM.copyWith(fontWeight: FontWeight.w700)),
              if (diamond) ...[
                SizedBox(width: s.s1 + 2),
                Icon(Prime29Icons.diamondFill, size: 16, color: c.ink),
              ],
            ],
          ),
          for (final (i, r) in rows.indexed)
            DetailRow(r.$1, r.$2, last: i == rows.length - 1),
        ],
      ),
    );

    return PcdPage(
      title: 'The Cut',
      subtitle: 'PCD’s private dining club, by invitation only.',
      onBack: onBack,
      bottom: signedIn
          ? null
          : PrimaryButton(
              label: 'Log In',
              onPressed: () =>
                  unawaited(const SignInRoute().push<bool>(context)),
            ),
      children: [
        StripePanel(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          child: Column(
            children: [
              const BrandMark(PcdAssets.theCut, height: 56, label: 'The Cut'),
              SizedBox(height: s.s2),
              Kicker('Exclusive · Members Only', color: c.soft),
            ],
          ),
        ),
        SizedBox(height: s.s4),
        Text(
          'The Cut rewards the guests who dine with us most. Members save on '
          'every meal at every Prime Concepts Detroit restaurant, earn money '
          'back and get first call on our best nights.',
          style: t.bodyL.copyWith(height: 1.55),
        ),
        SizedBox(height: s.s5),
        const Kicker('Two Levels'),
        SizedBox(height: s.s2 + 2),
        level('The Cut', const [
          ('Food discount', '5% off'),
          ('Points credit', r'$125 every 2,500 pts'),
          ('Birthday credit', r'$50'),
        ]),
        SizedBox(height: s.s2 + 2),
        level('Diamond', const [
          ('Food discount', '10% off'),
          ('Points credit', r'$250 every 2,500 pts'),
          ('Birthday credit', r'$75'),
          ('First in line', 'Priority seating'),
        ], diamond: true),
        SizedBox(height: s.s5),
        const Kicker('Every Member Gets'),
        SizedBox(height: s.s2 - 2),
        Text(
          'Members-only events like The Cut. Socials · Your member discount '
          'applied to the bill automatically · Savings at every PCD '
          'restaurant, for carry out and delivery too.',
          style: t.bodyM.copyWith(height: 1.6),
        ),
        SizedBox(height: s.s5),
        const Kicker('How to Be Invited'),
        for (final (n, line) in const [
          ('01', r'Every $1 at a PCD restaurant earns a point.'),
          ('02', 'Status counts from Jan 1 to Dec 31.'),
          ('03', r'Reach $5,000 & watch your inbox.'),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    n,
                    style: t.label.copyWith(
                      fontWeight: FontWeight.w700,
                      color: c.red,
                    ),
                  ),
                ),
                SizedBox(width: s.s3),
                Expanded(child: Text(line, style: t.bodyM)),
              ],
            ),
          ),
        if (signedIn) ...[
          SizedBox(height: s.s2),
          PcdCard(
            onTap: () => unawaited(const WalletRoute().push<void>(context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Your ${DateTime.now().year} progress',
                        style: t.label,
                      ),
                    ),
                    Text(
                      '${Money(spent).format()} of $cutInviteLabel',
                      style: t.bodyS.copyWith(fontSize: 13, color: c.soft),
                    ),
                  ],
                ),
                SizedBox(height: s.s2),
                RedProgress(value: spent / cutInviteCents, height: 6),
                SizedBox(height: s.s2),
                Text(
                  left == 0
                      ? 'You’re there. Watch your inbox.'
                      : '${Money(left).format()} more this year to be '
                            'considered.',
                  style: t.bodyS.copyWith(color: c.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
