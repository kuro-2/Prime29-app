import 'dart:async';
import 'dart:convert';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/account/application/account_controller.dart';
import 'package:customer/features/auth/application/auth_controller.dart';
import 'package:customer/features/cut/application/cut_providers.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/reserve/application/reserve_draft.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

final NumberFormat _n = NumberFormat.decimalPattern('en_US');

/// Member team line for tier changes.
const String memberTeamPhone = '+12484639000';

/// Your profile: details, reservations and account essentials. Members also
/// manage family, preferences and their member profile here.
class ProfileScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return PcdPage(
        title: 'Profile',
        children: [
          EmptyState(
            icon: Prime29Icons.account,
            title: 'Sign in to see your profile',
            message: 'Track orders, keep your reservations and earn points.',
            actionLabel: 'Sign In',
            onAction: () => unawaited(const SignInRoute().push<bool>(context)),
          ),
          SizedBox(height: s.s6),
          const _Legal(),
        ],
      );
    }
    final profile = ref.watch(myProfileProvider).value;
    final member = ref.watch(isMemberProvider);
    final name = profile?.fullName ?? user.email ?? user.phone ?? 'Guest';
    final points = ref.watch(cutPointsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            s.screenPhone,
            s.s3,
            s.screenPhone,
            s.s8,
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: PcdBackButton(
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            SizedBox(height: s.s4),
            Row(
              children: [
                InitialsAvatar(InitialsAvatar.initialsOf(name), size: 56),
                SizedBox(width: s.s3 + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: t.titleL.copyWith(fontSize: 22)),
                      Text(
                        member
                            ? 'The Cut · Diamond member'
                            : 'PCD Profile · ${_n.format(points)} points',
                        style: t.bodyS.copyWith(
                          fontSize: 13,
                          color: c.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: s.s5),
            if (member) ...[
              const _Membership(),
              SizedBox(height: s.s5),
              const _Family(),
              SizedBox(height: s.s5),
              const _MemberProfile(),
            ] else ...[
              if (profile != null) _Details(profile: profile),
              SizedBox(height: s.s4),
              const _OnYourWay(),
              SizedBox(height: s.s5),
              const _History(),
            ],
            SizedBox(height: s.s5),
            if (profile != null) _Consent(profile: profile),
            SizedBox(height: s.s3),
            _LinkRow(
              'Reservations & orders',
              onTap: () =>
                  unawaited(const ReservationsRoute().push<void>(context)),
            ),
            _LinkRow(
              'Saved cards',
              subtitle: 'Managed securely by Stripe at checkout',
              onTap: () => unawaited(const CheckoutRoute().push<void>(context)),
              trailing: false,
            ),
            if (member) const _TierRow(),
            const _Privacy(),
            _LinkRow(
              'Log Out',
              color: c.red,
              strong: true,
              onTap: () {
                ref.read(experienceProvider.notifier).clear();
                unawaited(ref.read(authControllerProvider.notifier).signOut());
                const HomeRoute().go(context);
              },
            ),
            SizedBox(height: s.s6),
            const _Legal(),
          ],
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const new(
    this.label, {
    required this.onTap,
    this.subtitle,
    this.color,
    this.strong = false,
    this.trailing = true,
    this.busy = false,
  });

  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color? color;
  final bool strong;
  final bool trailing;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    return InkWell(
      onTap: busy ? null : onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: t.bodyL.copyWith(
                      fontSize: 15,
                      color: color,
                      fontWeight: strong ? FontWeight.w600 : null,
                    ),
                  ),
                  if (subtitle != null)
                    Text(subtitle!, style: t.bodyS.copyWith(color: c.inkMuted)),
                ],
              ),
            ),
            if (busy)
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator.adaptive(strokeWidth: 2),
              )
            else if (trailing)
              Text('›', style: t.titleM.copyWith(color: color ?? c.inkMuted)),
          ],
        ),
      ),
    );
  }
}

/// Two outlined/filled half-width buttons used under inline forms.
class _CancelSave extends StatelessWidget {
  const new({required this.onCancel, required this.onSave, this.saveLabel});

  final VoidCallback onCancel;
  final VoidCallback onSave;
  final String? saveLabel;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: PillButton(
          label: 'Cancel',
          outlined: true,
          height: 42,
          expand: true,
          onPressed: onCancel,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: PillButton(
          label: saveLabel ?? 'Save',
          height: 42,
          expand: true,
          onPressed: onSave,
        ),
      ),
    ],
  );
}

class _Details extends ConsumerStatefulWidget {
  const new({required this.profile});

  final Profile profile;

  @override
  ConsumerState<_Details> createState() => _DetailsState();
}

class _DetailsState extends ConsumerState<_Details> {
  bool _editing = false;
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _edit() {
    final parts = (widget.profile.fullName ?? '').trim().split(RegExp(r'\s+'));
    _first.text = parts.isEmpty ? '' : parts.first;
    _last.text = parts.length < 2 ? '' : parts.sublist(1).join(' ');
    _phone.text = widget.profile.phone ?? '';
    setState(() => _editing = true);
  }

  Future<void> _save() async {
    final full = '${_first.text.trim()} ${_last.text.trim()}'.trim();
    final phone = _phone.text.trim();
    final e164 = phone.isEmpty ? null : toE164(phone);
    if (phone.isNotEmpty && e164 == null) {
      showPrime29Snackbar(context, 'Enter a 10-digit US phone number.');
      return;
    }
    final error = await ref
        .read(accountControllerProvider)
        .update(
          (p) => p.copyWith(fullName: full.isEmpty ? null : full, phone: e164),
        );
    if (!mounted) return;
    if (error != null) {
      showPrime29Snackbar(context, error);
    } else {
      setState(() => _editing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final p = widget.profile;
    final rows = [
      ('Name', p.fullName),
      ('Phone', p.phone == null ? null : UsFormat.phone(p.phone!)),
      ('Email', p.email),
    ];
    return PcdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: Kicker('PCD Profile')),
              if (!_editing)
                GestureDetector(
                  onTap: _edit,
                  child: Text('Edit', style: t.label),
                ),
            ],
          ),
          SizedBox(height: s.s1),
          Text(
            'Your details across every Prime Concepts Detroit restaurant, for '
            'reservations, orders and rewards.',
            style: t.bodyS.copyWith(color: c.soft, height: 1.5),
          ),
          SizedBox(height: s.s2),
          if (!_editing)
            for (final (i, r) in rows.indexed)
              DetailRow(
                r.$1,
                r.$2 ?? 'Add',
                last: i == rows.length - 1,
                valueColor: r.$2 == null ? c.inkMuted : null,
              )
          else ...[
            Row(
              children: [
                Expanded(
                  child: PcdField(
                    label: 'First name',
                    controller: _first,
                    autofillHints: const [AutofillHints.givenName],
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                SizedBox(width: s.s2),
                Expanded(
                  child: PcdField(
                    label: 'Last name',
                    controller: _last,
                    autofillHints: const [AutofillHints.familyName],
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
              ],
            ),
            SizedBox(height: s.s2 + 2),
            PcdField(
              label: 'Phone number',
              controller: _phone,
              hint: '(000) 000-0000',
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
            ),
            SizedBox(height: s.s2),
            Text(
              'Email is your sign-in, so it can’t be changed here.',
              style: t.bodyS.copyWith(color: c.inkMuted),
            ),
            SizedBox(height: s.s3),
            _CancelSave(
              onCancel: () => setState(() => _editing = false),
              onSave: () => unawaited(_save()),
            ),
          ],
        ],
      ),
    );
  }
}

class _OnYourWay extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final spent = ref.watch(yearSpendProvider);
    final left = (cutInviteCents - spent).clamp(0, cutInviteCents);
    return GestureDetector(
      onTap: () => const CutRoute().go(context),
      child: StripePanel(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const BrandMark(PcdAssets.theCut, height: 30),
                const Spacer(),
                Kicker('On Your Way', color: c.soft),
              ],
            ),
            const SizedBox(height: 12),
            RedProgress(value: spent / cutInviteCents, height: 6),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${Money(spent).format()} of $cutInviteLabel '
                    'in ${DateTime.now().year}',
                    style: t.bodyS.copyWith(color: c.soft),
                  ),
                ),
                Text(
                  left == 0 ? 'Reached' : '${Money(left).format()} to go',
                  style: t.bodyS.copyWith(color: c.soft),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _History extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final bookings = [...ref.watch(experienceProvider).bookings]
      ..sort((a, b) => b.at.compareTo(a.at));
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Kicker('Reservation History')),
            GestureDetector(
              onTap: () =>
                  unawaited(const ReservationsRoute().push<void>(context)),
              child: Text(
                'See all',
                style: t.bodyS.copyWith(fontSize: 13, color: c.soft),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (bookings.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'No reservations yet. Book a table from Reserve.',
              style: t.bodyS.copyWith(color: c.inkMuted),
            ),
          ),
        for (final b in bookings.take(3))
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        venueById(b.venueId).name,
                        style: t.bodyL.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '${UsFormat.dayTime(b.at, now: now)} · '
                        '${guestsLabel(b.party)}',
                        style: t.bodyS.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
                StatusTag(
                  b.cancelled
                      ? 'Cancelled'
                      : b.at.isAfter(now)
                      ? 'Upcoming'
                      : 'Dined',
                  filled: false,
                  color: b.at.isAfter(now) && !b.cancelled ? c.ink : c.inkMuted,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Membership extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final since =
        ref.watch(experienceProvider).memberSince ?? DateTime.now().year;
    return PcdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Kicker('Membership'),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text('Diamond', style: t.titleM.copyWith(fontSize: 18)),
              ),
              Icon(Prime29Icons.diamondFill, size: 16, color: c.ink),
            ],
          ),
          Text(
            'By invitation, member since $since. Your perks apply '
            'automatically at every PCD restaurant.',
            style: t.bodyS.copyWith(fontSize: 13, color: c.soft, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _Family extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_Family> createState() => _FamilyState();
}

class _FamilyState extends ConsumerState<_Family> {
  static const _relations = ['Spouse', 'Partner', 'Child', 'Parent'];
  bool _open = false;
  final _name = TextEditingController();
  final _bday = TextEditingController();
  String _rel = _relations.first;
  final Set<String> _diet = {};

  @override
  void dispose() {
    _name.dispose();
    _bday.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showPrime29Snackbar(context, 'Add their full name.');
      return;
    }
    ref
        .read(experienceProvider.notifier)
        .addFamily(
          FamilyMember(
            name: name,
            relation: _rel,
            birthday: _bday.text.trim().isEmpty ? null : _bday.text.trim(),
            diet: [..._diet],
          ),
        );
    _name.clear();
    _bday.clear();
    setState(() {
      _diet.clear();
      _open = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final family = ref.watch(experienceProvider).family;
    final me = ref.watch(myProfileProvider).value?.fullName ?? 'You';
    Widget person(String name, String sub, {VoidCallback? onRemove}) =>
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              InitialsAvatar(InitialsAvatar.initialsOf(name), size: 40),
              SizedBox(width: s.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: t.bodyL.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(sub, style: t.bodyS.copyWith(color: c.inkMuted)),
                  ],
                ),
              ),
              if (onRemove != null)
                GestureDetector(
                  onTap: onRemove,
                  child: Text(
                    'Remove',
                    style: t.bodyS.copyWith(color: c.inkMuted),
                  ),
                ),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Kicker('Family on Your Membership'),
        const SizedBox(height: 6),
        person(me, 'Primary member'),
        for (final (i, f) in family.indexed)
          person(
            f.name,
            [
              f.relation,
              if (f.birthday != null) 'Birthday ${f.birthday}',
              if (f.diet.isNotEmpty) f.diet.join(', '),
            ].join(' · '),
            onRemove: () =>
                ref.read(experienceProvider.notifier).removeFamily(i),
          ),
        if (!_open)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _open = true),
              child: const Text('+ Add a family member'),
            ),
          )
        else ...[
          SizedBox(height: s.s3),
          PcdCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Add a family member', style: t.titleS),
                SizedBox(height: s.s2 + 2),
                PcdField(
                  label: 'Full name',
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                ),
                SizedBox(height: s.s2 + 2),
                PillChoices<String>(
                  options: _relations,
                  selected: {_rel},
                  labelOf: (r) => r,
                  onSelected: (r) => setState(() => _rel = r),
                ),
                SizedBox(height: s.s2 + 2),
                PcdField(
                  label: 'Birthday (optional)',
                  controller: _bday,
                  hint: 'e.g. March 4',
                ),
                SizedBox(height: s.s2 + 2),
                Text(
                  'Dietary needs (optional)',
                  style: t.bodyS.copyWith(color: c.inkMuted),
                ),
                SizedBox(height: s.s1 + 2),
                PillChoices<String>(
                  options: dietaryOptions,
                  selected: _diet,
                  labelOf: (d) => d,
                  onSelected: (d) => setState(
                    () => _diet.contains(d) ? _diet.remove(d) : _diet.add(d),
                  ),
                ),
                SizedBox(height: s.s3),
                _CancelSave(
                  onCancel: () => setState(() => _open = false),
                  onSave: _save,
                  saveLabel: 'Add',
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MemberProfile extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_MemberProfile> createState() => _MemberProfileState();
}

class _MemberProfileState extends ConsumerState<_MemberProfile> {
  static const _nutrition = ['Show all', 'Calories', 'Hide'];
  static const _invites = [
    ('socials', 'The Cut. Socials', 'Members-only nights, every season'),
    ('tastings', 'Tastings & wine dinners', 'Chef’s tables and pairings'),
    ('openings', 'New openings', 'First look at new PCD restaurants'),
  ];

  String? _editing;
  final _value = TextEditingController();

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final e = ref.watch(experienceProvider);
    final x = ref.read(experienceProvider.notifier);
    final done = ref.watch(profileDoneProvider);
    final total = profileTotal();
    final groups =
        <
          String,
          List<({String group, String id, String label, String hint})>
        >{};
    for (final q in memberQuestions) {
      (groups[q.group] ??= []).add(q);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(color: c.line, height: 1),
        SizedBox(height: s.s3),
        Text('Member Profile', style: t.titleL.copyWith(fontSize: 20)),
        SizedBox(height: s.s1 + 2),
        Text(
          'Share what you like. Our teams use it to have your table, drink '
          'and welcome ready before you arrive.',
          style: t.bodyS.copyWith(fontSize: 13, color: c.soft, height: 1.5),
        ),
        SizedBox(height: s.s2),
        Text.rich(
          TextSpan(
            text: '$done of $total done',
            style: const TextStyle(fontWeight: FontWeight.w600),
            children: [
              if (done < total)
                TextSpan(
                  text: ' · ${total - done} to go',
                  style: TextStyle(
                    color: c.inkMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
          style: t.bodyS,
        ),
        SizedBox(height: s.s2),
        RedProgress(value: done / total, height: 5),
        SizedBox(height: s.s4),
        PcdCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Nutrition on menus', style: t.titleS),
              SizedBox(height: s.s2),
              SegmentedSwitch<String>(
                options: [
                  for (final o in _nutrition) SegmentOption(value: o, label: o),
                ],
                value: e.nutrition,
                onChanged: x.setNutrition,
              ),
              SizedBox(height: s.s2),
              Text(switch (e.nutrition) {
                'Show all' => 'Calories, macros and allergens on every dish.',
                'Calories' => 'Calories only, as required on menus.',
                _ => 'Menus stay clean. Allergens are always a tap away.',
              }, style: t.bodyS.copyWith(color: c.soft, height: 1.5)),
              SizedBox(height: s.s3),
              Text('Dietary needs', style: t.label),
              SizedBox(height: s.s2),
              PillChoices<String>(
                options: dietaryOptions,
                selected: e.diet,
                labelOf: (d) => d,
                onSelected: x.toggleDiet,
              ),
              SizedBox(height: s.s2),
              Text(
                'Shared with the kitchen and your server. Each family member '
                'can have their own.',
                style: t.bodyS.copyWith(color: c.inkMuted),
              ),
            ],
          ),
        ),
        SizedBox(height: s.s3),
        PcdCard(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Invite me to', style: t.titleS),
              for (final (id, label, sub) in _invites)
                PcdSwitch(
                  value: e.invites.contains(id),
                  onChanged: (_) => x.toggleInvite(id),
                  label: label,
                  subtitle: sub,
                ),
            ],
          ),
        ),
        for (final MapEntry(key: group, value: qs) in groups.entries) ...[
          SizedBox(height: s.s5),
          Kicker(group),
          SizedBox(height: s.s1),
          for (final q in qs)
            if (_editing == q.id)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PcdField(
                      label: q.label,
                      controller: _value,
                      hint: q.hint,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    SizedBox(height: s.s2),
                    _CancelSave(
                      onCancel: () => setState(() => _editing = null),
                      onSave: () {
                        x.setDetail(q.id, _value.text.trim());
                        setState(() => _editing = null);
                      },
                    ),
                  ],
                ),
              )
            else
              _QuestionRow(
                label: q.label,
                value: e.details[q.id],
                hint: q.hint,
                onTap: () {
                  _value.text = e.details[q.id] ?? '';
                  setState(() => _editing = q.id);
                },
              ),
        ],
      ],
    );
  }
}

class _QuestionRow extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.hint,
    required this.onTap,
  });

  final String label;
  final String? value;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final filled = value != null && value!.isNotEmpty;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: t.bodyL.copyWith(fontSize: 15)),
                  Text(
                    filled ? value! : hint,
                    style: t.bodyS.copyWith(
                      color: filled ? c.soft : c.inkSubtle,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              filled ? 'Edit' : 'Add',
              style: t.bodyS.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: filled ? c.inkMuted : c.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TierRow extends StatefulWidget {
  const new();

  @override
  State<_TierRow> createState() => _TierRowState();
}

class _TierRowState extends State<_TierRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LinkRow(
          'Change membership level',
          onTap: () => setState(() => _open = !_open),
        ),
        if (_open)
          Container(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Memberships are changed by phone, so our member team can '
                  'walk you through it personally.',
                  style: t.bodyS.copyWith(fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: PillButton(
                        label: 'Call Us',
                        height: 40,
                        expand: true,
                        onPressed: () => unawaited(callPhone(memberTeamPhone)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: PillButton(
                        label: 'Concierge',
                        outlined: true,
                        height: 40,
                        expand: true,
                        onPressed: () => unawaited(
                          const ConciergeRoute(ask: 'membership')
                              .push<void>(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Consent extends ConsumerWidget {
  const new({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> save(Profile Function(Profile) change) async {
      final error = await ref.read(accountControllerProvider).update(change);
      if (error != null && context.mounted) {
        showPrime29Snackbar(context, error);
      }
    }

    return PcdCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Kicker('Notifications'),
          const SizedBox(height: 2),
          Text(
            'Order updates by push are always on.',
            style: context.text.bodyS.copyWith(color: context.tokens.inkMuted),
          ),
          PcdSwitch(
            label: 'Order updates by text',
            subtitle: 'Msg & data rates may apply. Reply STOP to opt out.',
            value: profile.smsTransactional,
            onChanged: (v) =>
                unawaited(save((p) => p.copyWith(smsTransactional: v))),
          ),
          PcdSwitch(
            label: 'News & offers by push',
            value: profile.marketingPush,
            onChanged: (v) =>
                unawaited(save((p) => p.copyWith(marketingPush: v))),
          ),
          PcdSwitch(
            label: 'News & offers by email',
            subtitle: 'Every email has an unsubscribe link.',
            value: profile.marketingEmail,
            onChanged: (v) =>
                unawaited(save((p) => p.copyWith(marketingEmail: v))),
          ),
          PcdSwitch(
            label: 'News & offers by text',
            subtitle:
                'Up to 4 texts a month. Consent is not a condition of '
                'purchase. Reply STOP to opt out.',
            value: profile.marketingSms,
            onChanged: (v) =>
                unawaited(save((p) => p.copyWith(marketingSms: v))),
          ),
        ],
      ),
    );
  }
}

class _Privacy extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_Privacy> createState() => _PrivacyState();
}

class _PrivacyState extends ConsumerState<_Privacy> {
  bool _exporting = false;
  bool _deleting = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    final res = await ref.read(accountControllerProvider).exportData();
    if (!mounted) return;
    setState(() => _exporting = false);
    switch (res) {
      case Err(:final failure):
        showPrime29Snackbar(context, failure.message);
      case Ok(:final value):
        final name = exportFileName(ref.read(clockProvider)());
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                utf8.encode(value),
                mimeType: 'application/json',
                name: name,
              ),
            ],
            fileNameOverrides: [name],
            subject: 'Your Prime Concepts Detroit data',
          ),
        );
    }
  }

  Future<void> _delete() async {
    final controller = ref.read(accountControllerProvider);
    setState(() => _deleting = true);
    final problem = await controller.deletionProblem();
    if (!mounted) return;
    setState(() => _deleting = false);
    if (problem != null) {
      showPrime29Snackbar(context, problem);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: const Text('Delete your account?'),
        content: const Text(
          'This deletes your profile, saved addresses, points and saved '
          'cards. It can’t be undone. Restaurants keep a record of past '
          'orders without your name or address.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep account'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _deleting = true);
    final error = await controller.deleteAccount();
    if (!mounted) return;
    setState(() => _deleting = false);
    if (error == null) ref.read(experienceProvider.notifier).clear();
    showPrime29Snackbar(context, error ?? 'Your account has been deleted.');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _LinkRow(
        'Download my data',
        subtitle: 'A copy of your orders, points and profile',
        busy: _exporting,
        onTap: () => unawaited(_export()),
      ),
      _LinkRow(
        'Delete my account',
        busy: _deleting,
        onTap: () => unawaited(_delete()),
      ),
    ],
  );
}

class _Legal extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: context.space.s4,
    children: [
      TextButton(
        onPressed: () => unawaited(launchUrl(Uri.parse(privacyPolicyUrl))),
        child: const Text('Privacy policy'),
      ),
      TextButton(
        onPressed: () => unawaited(launchUrl(Uri.parse(termsUrl))),
        child: const Text('Terms'),
      ),
    ],
  );
}
