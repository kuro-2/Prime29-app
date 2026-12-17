import 'dart:async';
import 'dart:math' as math;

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

/// Members: the flip card with the member code, credits and cards.
/// Everyone signed in: Scan & Pay with their rewards code and status.
class WalletScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return PcdPage(
        title: 'Scan & Pay',
        children: [
          EmptyState(
            icon: Prime29Icons.qrCode,
            title: 'Sign in for your code',
            message: 'Your server scans it to add points to every visit.',
            actionLabel: 'Sign In',
            onAction: () => unawaited(const SignInRoute().push<bool>(context)),
          ),
        ],
      );
    }
    return ref.watch(isMemberProvider)
        ? _MemberWallet(userId: user.id)
        : _GuestWallet(userId: user.id, email: user.email);
  }
}

String _code(String userId) => 'PCD-${userId.toUpperCase()}';

void _comingSoon(BuildContext context, String title, String body) {
  final s = context.space;
  unawaited(
    showPrime29Sheet<void>(
      context,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(s.s5, s.s2, s.s5, s.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PcdTitle(title, large: false),
            SizedBox(height: s.s3),
            Text(
              body,
              style: context.text.bodyM.copyWith(
                color: context.tokens.soft,
                height: 1.5,
              ),
            ),
            SizedBox(height: s.s5),
            PrimaryButton(
              label: 'Got it',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MemberWallet extends ConsumerStatefulWidget {
  const new({required this.userId});

  final String userId;

  @override
  ConsumerState<_MemberWallet> createState() => _MemberWalletState();
}

class _MemberWalletState extends ConsumerState<_MemberWallet> {
  bool _back = false;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final profile = ref.watch(myProfileProvider).value;
    final name = profile?.fullName ?? 'Member';
    final since =
        ref.watch(experienceProvider).memberSince ?? DateTime.now().year;
    final points = ref.watch(cutPointsProvider);
    final credits = points ~/ cutCreditPoints;
    final birthday = profile?.birthday;
    final birthMonth =
        birthday != null && birthday.month == DateTime.now().month;

    return PcdPage(
      title: 'Wallet',
      subtitle:
          'Your check, credits and cards. Member perks apply '
          'automatically.',
      children: [
        DashedBox(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Prime29Icons.dine, color: c.inkMuted),
              SizedBox(width: s.s3),
              Expanded(
                child: Text(
                  'When you dine with us, show your card and your perks are '
                  'applied to the check.',
                  style: t.bodyS.copyWith(
                    fontSize: 13,
                    color: c.soft,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: s.s4),
        Semantics(
          button: true,
          label: _back
              ? 'Member code for $name. Tap to see the front of the card'
              : 'Diamond member card, $name. Tap to show your member code',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => setState(() => _back = !_back),
            child: AspectRatio(
              aspectRatio: 350 / 221,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: _back ? math.pi : 0),
                duration: context.reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, a, _) {
                  final showBack = a > math.pi / 2;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateY(a),
                    child: showBack
                        ? Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.rotationY(math.pi),
                            child: _CardBack(
                              name: name,
                              code: _code(widget.userId),
                            ),
                          )
                        : _CardFront(name: name, since: since),
                  );
                },
              ),
            ),
          ),
        ),
        SizedBox(height: s.s2),
        Text(
          _back ? 'Tap to flip back' : 'Tap your card for your member code',
          textAlign: TextAlign.center,
          style: t.bodyS.copyWith(color: c.inkMuted),
        ),
        SizedBox(height: s.s4),
        PrimaryButton(
          label: 'Scan Receipt to Pay',
          icon: Prime29Icons.scan,
          onPressed: () => _comingSoon(
            context,
            'Pay at the table',
            'Scanning your check to pay from your phone is coming soon. For '
                'now, show your member code and your server applies your '
                'perks.',
          ),
        ),
        SizedBox(height: s.s2),
        Text(
          'Scan the code on your check and pay from your phone.',
          textAlign: TextAlign.center,
          style: t.bodyS.copyWith(color: c.inkMuted),
        ),
        SizedBox(height: s.s5),
        const Kicker('Credits'),
        SizedBox(height: s.s2 + 2),
        _CreditRow(
          title: r'$250 points credit',
          subtitle: credits > 0
              ? '$credits ready · applies at checkout'
              : '${_n.format(pointsToNextCredit(points))} pts to go',
          ready: credits > 0,
          onTap: credits > 0 ? () => const OrderTabRoute().go(context) : null,
        ),
        SizedBox(height: s.s2),
        _CreditRow(
          title: r'$75 birthday credit',
          subtitle: birthday == null
              ? 'Add your birthday to unlock it'
              : birthMonth
              ? 'Happy birthday · applies at checkout'
              : 'Unlocks in ${DateFormat('MMMM', 'en_US').format(birthday)}',
          ready: birthMonth,
          onTap: birthday == null
              ? () => unawaited(const AccountRoute().push<void>(context))
              : null,
        ),
        SizedBox(height: s.s5),
        const Kicker('Gift Cards'),
        SizedBox(height: s.s2 + 2),
        _GiftRow(
          onAdd: () => _comingSoon(
            context,
            'Gift cards',
            'Adding a PCD gift card to your Wallet is coming soon. Gift '
                'cards work at every restaurant in the meantime.',
          ),
        ),
      ],
    );
  }
}

class _CardFront extends StatelessWidget {
  const new({required this.name, required this.since});

  final String name;
  final int since;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: context.radius.rM,
        boxShadow: context.elevation.e2,
      ),
      child: StripePanel(
        radius: context.radius.rM,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const BrandMark(PcdAssets.theCut, height: 44),
                const Spacer(),
                Text(
                  'DIAMOND',
                  style: t.labelS.copyWith(
                    fontSize: 10,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w700,
                    color: c.soft,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Prime29Icons.diamondFill, size: 14, color: c.soft),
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
                        name.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleS.copyWith(letterSpacing: 2),
                      ),
                      Text(
                        'MEMBER SINCE $since',
                        style: t.labelS.copyWith(
                          fontSize: 10,
                          letterSpacing: 2,
                          color: c.inkMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                const Opacity(
                  opacity: 0.85,
                  child: BrandMark(PcdAssets.logo, height: 16),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CardBack extends StatelessWidget {
  const new({required this.name, required this.code});

  final String name;
  final String code;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: context.radius.rM,
        border: Border.all(color: c.lineStrong),
        boxShadow: context.elevation.e2,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.ink,
                borderRadius: context.radius.rS,
              ),
              child: LayoutBuilder(
                builder: (context, box) =>
                    MemberCode(data: code, size: math.min(140, box.maxHeight)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SCAN AT\nYOUR TABLE',
                    style: t.labelS.copyWith(
                      fontSize: 10,
                      letterSpacing: 3,
                      height: 1.6,
                      fontWeight: FontWeight.w700,
                      color: c.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(name, style: t.titleS.copyWith(height: 1.3)),
                  const SizedBox(height: 6),
                  Text(
                    'Earns points &\napplies 10% off food',
                    style: t.bodyS.copyWith(color: c.soft, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreditRow extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.ready,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final bool ready;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    return PcdCard(
      radius: BorderRadius.circular(14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleS),
                Text(subtitle, style: t.bodyS.copyWith(color: c.inkMuted)),
              ],
            ),
          ),
          if (ready)
            const StatusTag('Ready')
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Prime29Icons.lock, size: 14, color: c.inkMuted),
                const SizedBox(width: 4),
                Text('Locked', style: t.bodyS.copyWith(color: c.inkMuted)),
              ],
            ),
        ],
      ),
    );
  }
}

class _GiftRow extends StatelessWidget {
  const new({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    return PcdCard(
      radius: BorderRadius.circular(14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 41,
            child: CoverImage(
              'assets/pcd/gift_card_small.jpg',
              radius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PCD Gift Card', style: t.titleS),
                Text(
                  'Balance ${const Money(0).format()}',
                  style: t.bodyS.copyWith(color: c.inkMuted),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onAdd, child: const Text('Add')),
        ],
      ),
    );
  }
}

class _GuestWallet extends ConsumerWidget {
  const new({required this.userId, required this.email});

  final String userId;
  final String? email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final name =
        ref.watch(myProfileProvider).value?.fullName ?? email ?? 'Guest';
    final points = ref.watch(cutPointsProvider);
    final spent = ref.watch(yearSpendProvider);
    final left = (cutInviteCents - spent).clamp(0, cutInviteCents);
    return PcdPage(
      title: 'Scan & Pay',
      subtitle: 'Show this at your table. Your server scans it.',
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.ink,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              MemberCode(
                data: _code(userId),
                size: 120,
                semanticLabel: 'Your rewards code',
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: t.titleS.copyWith(color: c.onTomato)),
                    Text(
                      '${_n.format(points)} points',
                      style: t.titleS.copyWith(color: c.onTomato),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      r'Earns 1 point for every $1',
                      style: t.bodyS.copyWith(color: c.inkSubtle),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: s.s5),
        const Kicker('Your Rewards'),
        SizedBox(height: s.s2 + 2),
        PcdCard(
          radius: BorderRadius.circular(14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: () => const CutRoute().go(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${DateTime.now().year} status',
                      style: t.titleS,
                    ),
                  ),
                  Text(
                    '${Money(spent).format()} of $cutInviteLabel',
                    style: t.bodyS.copyWith(color: c.inkMuted),
                  ),
                ],
              ),
              SizedBox(height: s.s2),
              RedProgress(value: spent / cutInviteCents, height: 6),
              SizedBox(height: s.s2),
              Text(
                left == 0
                    ? 'You’re there. Watch your inbox for The Cut.'
                    : '${Money(left).format()} more this year to be '
                          'considered for The Cut',
                style: t.bodyS.copyWith(color: c.soft),
              ),
            ],
          ),
        ),
        SizedBox(height: s.s2 + 2),
        _GiftRow(
          onAdd: () => _comingSoon(
            context,
            'Gift cards',
            'Adding a PCD gift card to your Wallet is coming soon. Gift '
                'cards work at every restaurant in the meantime.',
          ),
        ),
      ],
    );
  }
}
