import 'dart:async';

import 'package:customer/app/bootstrap.dart';
import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Shared demo invitation in the dev seed (shown in test builds only).
const String demoInviteCode = 'CUT2026';

enum _Step { code, terms, welcome }

/// "Invited? Activate it": the invitation email + code, the membership
/// terms, then "You Made The Cut".
///
/// The code is checked by `redeem_membership_invite` on the server.
class ActivateScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ActivateScreen> createState() => _ActivateScreenState();
}

class _ActivateScreenState extends ConsumerState<ActivateScreen> {
  final _code = TextEditingController();
  _Step _step = _Step.code;
  bool _agree = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  bool _busy = false;

  void _checkCode() {
    if (_code.text.trim().isEmpty) {
      setState(
        () => _error = 'Enter the activation code from your invitation.',
      );
    } else {
      setState(() {
        _error = null;
        _step = _Step.terms;
      });
    }
  }

  /// The server checks the code was sent to this guest's verified email.
  Future<void> _activate() async {
    if (!_agree) {
      setState(
        () => _error = 'Please agree to the Membership Terms to activate.',
      );
      return;
    }
    setState(() => _busy = true);
    final res = await ref
        .read(experienceProvider.notifier)
        .activateMembership(_code.text);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (res) {
      case Err(:final failure):
        setState(() {
          _error = failure.message;
          _step = _Step.code;
        });
      case Ok():
        Prime29Haptics.success();
        setState(() {
          _error = null;
          _step = _Step.welcome;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final user = ref.watch(currentUserProvider);
    final first = ref.watch(myProfileProvider).value?.firstName;
    final prod = ref.watch(appConfigProvider).isProd;

    Widget heading(String title, String body) => Column(
      children: [
        const BrandMark(PcdAssets.theCut, width: 180, label: 'The Cut'),
        SizedBox(height: s.s3),
        Text(
          title,
          textAlign: TextAlign.center,
          style: t.titleL.copyWith(fontSize: 22),
        ),
        SizedBox(height: s.s2),
        Text(
          body,
          textAlign: TextAlign.center,
          style: t.bodyM.copyWith(color: c.soft, height: 1.5),
        ),
      ],
    );

    final List<Widget> body;
    if (user == null) {
      body = [
        heading(
          'Activate your membership.',
          'First, sign in with the email your invitation was sent to. Then '
              'enter the activation code inside it.',
        ),
        SizedBox(height: s.s6),
        PrimaryButton(
          label: 'Sign In',
          onPressed: () => unawaited(const SignInRoute().push<bool>(context)),
        ),
      ];
    } else {
      body = switch (_step) {
        _Step.code => [
          heading(
            'Activate your membership.',
            'Enter the activation code from the invitation sent to '
                '${user.email ?? 'your email'}.',
          ),
          SizedBox(height: s.s6),
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            autofillHints: const [AutofillHints.oneTimeCode],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _checkCode(),
            decoration: const InputDecoration(hintText: 'Activation code'),
          ),
          if (!prod) ...[
            SizedBox(height: s.s2),
            Text(
              'Test build: use code $demoInviteCode.',
              style: t.bodyS.copyWith(color: c.inkSubtle),
            ),
          ],
          SizedBox(height: s.s4),
          PrimaryButton(label: 'Continue', onPressed: _checkCode),
          SizedBox(height: s.s3),
          Center(
            child: QuietButton(
              label: 'Can’t find the email? Ask the concierge',
              color: c.soft,
              onPressed: () => unawaited(
                const ConciergeRoute(ask: 'membership').push<void>(context),
              ),
            ),
          ),
        ],
        _Step.terms => [
          heading(
            first == null ? 'Welcome.' : 'Welcome, $first.',
            'Your invitation is confirmed. Agree to the terms to finish '
            'activating your membership.',
          ),
          SizedBox(height: s.s6),
          CheckRow(
            label:
                'I agree to The Cut Membership Terms. Prime Concepts Detroit '
                'may change or end the program at any time, with no penalty.',
            selected: _agree,
            onTap: () => setState(() => _agree = !_agree),
          ),
          SizedBox(height: s.s4),
          PrimaryButton(
            label: 'Activate Membership',
            loading: _busy,
            onPressed: _busy ? null : () => unawaited(_activate()),
          ),
        ],
        _Step.welcome => [
          Text(
            'YOU MADE',
            textAlign: TextAlign.center,
            style: t.displayL.copyWith(letterSpacing: 6, height: 1),
          ),
          SizedBox(height: s.s3),
          const Center(
            child: BrandMark(PcdAssets.theCut, width: 270, label: 'The Cut'),
          ),
          SizedBox(height: s.s3),
          Center(
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: c.tomato,
                borderRadius: context.radius.rFull,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Prime29Icons.diamondFill, size: 14, color: c.onTomato),
                  const SizedBox(width: 6),
                  Text(
                    'DIAMOND MEMBER',
                    style: t.labelS.copyWith(
                      color: c.onTomato,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: s.s4),
          Text(
            first == null ? 'Welcome.' : 'Welcome, $first.',
            textAlign: TextAlign.center,
            style: t.titleL,
          ),
          SizedBox(height: s.s2),
          Text(
            'Your membership is active at every Prime Concepts Detroit '
            'restaurant, starting tonight.',
            textAlign: TextAlign.center,
            style: t.bodyM.copyWith(height: 1.5),
          ),
          SizedBox(height: s.s5),
          const Center(child: Kicker('Finish Setting Up')),
          SizedBox(height: s.s2),
          for (final line in const [
            '✓ Membership activated',
            '2 · Add your family',
            '3 · Complete your member profile',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(line, textAlign: TextAlign.center, style: t.bodyM),
            ),
          SizedBox(height: s.s5),
          PrimaryButton(
            label: 'Complete Setup',
            onPressed: () => const AccountRoute().pushReplacement(context),
          ),
          SizedBox(height: s.s3),
          SecondaryButton(
            label: 'Explore',
            onPressed: () => const CutRoute().go(context),
          ),
        ],
      };
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(22, s.s3, 22, s.s8),
          children: [
            if (_step != _Step.welcome)
              Align(
                alignment: Alignment.centerLeft,
                child: PcdBackButton(
                  onPressed: () => _step == _Step.terms
                      ? setState(() => _step = _Step.code)
                      : Navigator.of(context).maybePop(),
                ),
              ),
            SizedBox(height: s.s8),
            ...body,
            if (_error != null) ...[
              SizedBox(height: s.s3),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: t.bodyS.copyWith(color: c.red),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
