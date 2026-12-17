import 'dart:async';

import 'package:customer/app/router.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/reserve/application/reserve_draft.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// The Cut. Socials · Vol. 01: details, member registration (+1), and
/// "You're on the list."
class SocialsScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SocialsScreen> createState() => _SocialsScreenState();
}

class _SocialsScreenState extends ConsumerState<SocialsScreen> {
  final _phone = TextEditingController();
  final _guestName = TextEditingController();
  final _guestContact = TextEditingController();
  final _notes = TextEditingController();
  bool _guest = false;
  bool _release = true;
  bool _editing = false;

  @override
  void dispose() {
    for (final c in [_phone, _guestName, _guestContact, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_guest && _guestName.text.trim().isEmpty) {
      showPrime29Snackbar(context, 'Add your guest’s name for the list.');
      return;
    }
    if (!_release) {
      showPrime29Snackbar(
        context,
        'Please agree to release your spot if you can’t make it.',
      );
      return;
    }
    final res = await ref.read(experienceProvider.notifier).rsvp(guest: _guest);
    if (!mounted) return;
    if (res case Err(:final failure)) {
      showPrime29Snackbar(context, failure.message);
      return;
    }
    Prime29Haptics.success();
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final rsvp = ref.watch(experienceProvider.select((e) => e.rsvpGuest));
    if (rsvp != null && !_editing) return _done(context, guest: rsvp);
    return _details(context);
  }

  Widget _details(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final member = ref.watch(isMemberProvider);
    final name = ref.watch(myProfileProvider).value?.fullName ?? 'Member';
    Widget fact(IconData icon, String label, String value) => DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: c.inkMuted),
            SizedBox(width: s.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Kicker(label, spacing: 2),
                  Text(
                    value,
                    style: t.bodyM.copyWith(
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 240 + MediaQuery.paddingOf(context).top,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const CoverImage(
                  Socials.image,
                  semanticLabel: 'Members dancing at The Cut. Socials',
                ),
                Positioned(
                  left: 16,
                  top: MediaQuery.paddingOf(context).top + 8,
                  child: PcdBackButton(
                    onMedia: true,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(s.s5, s.s5, s.s5, s.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Kicker(Socials.kicker, color: c.red),
                SizedBox(height: s.s1),
                Text(Socials.title, style: t.displayM.copyWith(height: 1.15)),
                SizedBox(height: s.s3),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: c.line)),
                  ),
                  child: Column(
                    children: [
                      fact(Prime29Icons.calendar, 'When', Socials.when),
                      fact(
                        Prime29Icons.location,
                        'Where',
                        '${Socials.whereLine1}\n${Socials.whereLine2}',
                      ),
                      fact(Prime29Icons.sparkle, 'Dress code', Socials.dress),
                      fact(
                        Prime29Icons.clock,
                        'RSVP closes',
                        '${Socials.closes} · ${Socials.spotsLeft} spots left',
                      ),
                    ],
                  ),
                ),
                SizedBox(height: s.s3),
                Text(
                  'Members only. Your name is on the list, and you may bring '
                  'one guest.',
                  style: t.bodyS.copyWith(color: c.inkMuted, height: 1.5),
                ),
                SizedBox(height: s.s5),
                if (!member) ...[
                  PcdCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const BrandMark(PcdAssets.theCut, height: 26),
                        SizedBox(height: s.s3),
                        Text(
                          'The Socials are for members of The Cut. Sign in '
                          'or activate your invitation to RSVP.',
                          style: t.bodyM.copyWith(color: c.soft),
                        ),
                        SizedBox(height: s.s4),
                        PrimaryButton(
                          label: 'Discover The Cut',
                          onPressed: () => const CutRoute().go(context),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  const Kicker('Register'),
                  SizedBox(height: s.s1),
                  Text(
                    'Filled in from your member profile.',
                    style: t.bodyS.copyWith(color: c.inkMuted),
                  ),
                  SizedBox(height: s.s4),
                  PcdField(
                    label: 'Member',
                    initialValue: '$name · Diamond',
                    enabled: false,
                  ),
                  SizedBox(height: s.s4),
                  PcdField(
                    label: 'Mobile for event updates',
                    controller: _phone,
                    hint: '(000) 000-0000',
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                  ),
                  SizedBox(height: s.s4),
                  Text(
                    'Bringing a guest?',
                    style: t.bodyS.copyWith(color: c.inkMuted),
                  ),
                  SizedBox(height: s.s2 - 2),
                  SegmentedSwitch<bool>(
                    options: const [
                      SegmentOption(value: false, label: 'Just me'),
                      SegmentOption(value: true, label: 'Me + 1'),
                    ],
                    value: _guest,
                    onChanged: (v) => setState(() => _guest = v),
                  ),
                  SizedBox(height: s.s2 - 2),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'One guest per member. Bringing a bigger group? ',
                        style: t.bodyS.copyWith(color: c.inkMuted),
                      ),
                      GestureDetector(
                        onTap: () => unawaited(
                          const ConciergeRoute(
                            ask: 'Socials for a bigger group',
                          ).push<void>(context),
                        ),
                        child: Text(
                          'Ask the Concierge',
                          style: t.bodyS.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  if (_guest) ...[
                    SizedBox(height: s.s4),
                    PcdField(
                      label: 'Guest’s full name',
                      controller: _guestName,
                      hint: 'As it should appear on the guest list',
                      textCapitalization: TextCapitalization.words,
                    ),
                    SizedBox(height: s.s4),
                    PcdField(
                      label: 'Guest’s phone or email',
                      controller: _guestContact,
                      hint: 'We’ll send their personal invite',
                    ),
                  ],
                  SizedBox(height: s.s4),
                  PcdField(
                    label: 'Anything we should know?',
                    controller: _notes,
                    hint: 'Allergies, a celebration, seating',
                  ),
                  SizedBox(height: s.s4),
                  CheckRow(
                    label:
                        'I’ll release my spot by the RSVP close date if I '
                        'can’t make it, so another member can come.',
                    selected: _release,
                    onTap: () => setState(() => _release = !_release),
                  ),
                  SizedBox(height: s.s4),
                  PrimaryButton(
                    label: 'Confirm RSVP',
                    onPressed: () => unawaited(_confirm()),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _done(BuildContext context, {required bool guest}) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(s.s5, s.s16, s.s5, s.s8),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.ink, width: 2),
                ),
                child: Icon(Prime29Icons.check, color: c.ink, size: 28),
              ),
            ),
            SizedBox(height: s.s4),
            Text.rich(
              TextSpan(
                text: 'You’re on the list',
                children: [
                  TextSpan(
                    text: '.',
                    style: TextStyle(color: c.red),
                  ),
                ],
              ),
              style: t.displayM.copyWith(height: 1.15),
            ),
            SizedBox(height: s.s1),
            Text(
              '${Socials.title} · Vol. 01',
              style: t.bodyM.copyWith(color: c.soft),
            ),
            SizedBox(height: s.s5),
            StripePanel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  const DetailRow('When', 'Fri, Jan 15 · 8:00 PM'),
                  const DetailRow('Where', 'II at Sexy Steak'),
                  DetailRow(
                    'Party',
                    guest ? 'You + 1 guest' : 'Just you',
                    last: true,
                  ),
                ],
              ),
            ),
            SizedBox(height: s.s4),
            Text(
              guest
                  ? 'Your guest gets a personal invite. Check in together at '
                        'the door on the second floor.'
                  : 'Check in at the door on the second floor. Your name is '
                        'on the list.',
              style: t.bodyM.copyWith(color: c.soft, height: 1.5),
            ),
            SizedBox(height: s.s3),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => unawaited(
                  addToCalendar(
                    title: '${Socials.title} · Vol. 01',
                    start: Socials.start,
                    location: Socials.whereLine2,
                    length: const Duration(hours: 4),
                  ),
                ),
                child: const Text('Add to calendar'),
              ),
            ),
            SizedBox(height: s.s8),
            PrimaryButton(
              label: 'Done',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            SizedBox(height: s.s2),
            Center(
              child: QuietButton(
                label: 'Change RSVP',
                color: c.soft,
                onPressed: () => setState(() {
                  _guest = guest;
                  _editing = true;
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
