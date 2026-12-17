import 'dart:async';

import 'package:customer/app/router.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Where applications go (opens the guest's mail app, résumé attached
/// there).
const String careersEmail = 'careers@primeconceptsdetroit.com';

/// Prime Edit: the monthly magazine — openings, events, giving, people,
/// careers, and this week's specials.
class EditScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends ConsumerState<EditScreen> {
  String _cat = editCategories.first;
  bool _apply = false;

  void _go(EditStory story) {
    switch (story.action) {
      case 'rsvp':
        unawaited(const SocialsRoute().push<void>(context));
      case 'reserve':
        const ReserveRoute().go(context);
      case 'events':
        const ReserveRoute(tab: 'events').go(context);
      case 'apply':
        setState(() => _apply = true);
      default:
        final link = story.link;
        if (link != null) {
          unawaited(
            launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_apply) return _Apply(onClose: () => setState(() => _apply = false));
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final subscribed = ref.watch(experienceProvider).newsletter;
    final stories = [
      for (final st in editStories)
        if (_cat == 'All' || st.category == _cat) st,
    ];
    final showSpecials = _cat == 'All' || _cat == 'Specials';
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(0, s.s3, 0, s.s8),
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
              child: Row(
                children: [
                  PcdBackButton(onPressed: () => const HomeRoute().go(context)),
                  const Spacer(),
                  const Kicker(editIssue),
                ],
              ),
            ),
            SizedBox(height: s.s4),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
              child: SizedBox(
                height: 430,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CoverImage(
                      'assets/pcd/edit_hero.jpg',
                      radius: BorderRadius.circular(20),
                      semanticLabel:
                          'Inside a Prime Concepts Detroit '
                          'dining room',
                    ),
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: c.lineStrong),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              c.deep.withValues(alpha: 0.62),
                              c.deep.withValues(alpha: 0.28),
                              c.deep.withValues(alpha: 0.05),
                              c.deep.withValues(alpha: 0.35),
                              c.deep.withValues(alpha: 0.7),
                            ],
                            stops: const [0, 0.38, 0.58, 0.8, 1],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: 22,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const BrandMark(
                            PcdAssets.primeEdit,
                            width: 250,
                            label: 'Prime Edit',
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '● $editIssue · By Prime Concepts Detroit'
                                .toUpperCase(),
                            style: t.labelS.copyWith(
                              fontSize: 10,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w700,
                              color: c.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 18,
                      child: Text(
                        'Openings, events and first looks across every '
                        'Prime Concepts Detroit concept',
                        style: t.bodyM.copyWith(height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: s.s4),
            PillChoices<String>(
              options: editCategories,
              selected: {_cat},
              labelOf: (x) => x,
              onSelected: (x) => setState(() => _cat = x),
              scroll: true,
              padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
            ),
            if (showSpecials) ...[
              SizedBox(height: s.s5),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
                child: Row(
                  children: [
                    const Expanded(child: Kicker('Weekly Specials')),
                    Text(
                      'This week only',
                      style: t.bodyS.copyWith(color: c.inkMuted),
                    ),
                  ],
                ),
              ),
              SizedBox(height: s.s3),
              SizedBox(
                height: 330,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
                  itemCount: specials.length,
                  separatorBuilder: (_, _) => SizedBox(width: s.s3),
                  itemBuilder: (context, i) => _SpecialCard(specials[i]),
                ),
              ),
            ],
            for (final (i, st) in stories.indexed) ...[
              SizedBox(height: s.s4),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
                child: _StoryCard(
                  story: st,
                  number: editStories.indexOf(st) + 1,
                  onTap: () => _go(st),
                  key: ValueKey('story-$i-${st.headline}'),
                ),
              ),
            ],
            SizedBox(height: s.s5),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: s.screenPhone),
              child: StripePanel(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Kicker('The Newsletter'),
                    const SizedBox(height: 8),
                    const _Headline('Get the Edit', 'in your inbox.'),
                    const SizedBox(height: 8),
                    Text(
                      'Openings, events and first looks across Prime '
                      'Concepts Detroit, once a month.',
                      style: t.bodyS.copyWith(
                        fontSize: 13,
                        color: c.soft,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (subscribed)
                      Text(
                        '✓ You’re on the list.',
                        style: t.label.copyWith(color: c.success),
                      )
                    else
                      PillButton(
                        label: 'Subscribe',
                        height: 44,
                        onPressed: () => _subscribe(context),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: s.s5),
            Text(
              'Where hospitality meets a vibe.',
              textAlign: TextAlign.center,
              style: t.bodyS.copyWith(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: c.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _subscribe(BuildContext context) {
    final email = ref.read(myProfileProvider).value?.email;
    if (email == null) {
      unawaited(
        const SignInRoute(reason: 'Sign in so we know where to send the Edit.')
            .push<bool>(context),
      );
      return;
    }
    ref.read(experienceProvider.notifier).subscribe();
    showPrime29Snackbar(context, 'You’re on the list. Look for it at $email.');
  }
}

/// UPPERCASE headline with a light italic second line.
class _Headline extends StatelessWidget {
  const new(this.bold, this.italic);

  final String bold;
  final String italic;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Text.rich(
      TextSpan(
        text: '${bold.toUpperCase()}\n',
        children: [
          TextSpan(
            text: italic,
            style: const TextStyle(
              fontWeight: FontWeight.w300,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
      style: t.displayS.copyWith(
        fontSize: 26,
        height: 1.05,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _SpecialCard extends StatelessWidget {
  const new(this.special);

  final Special special;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    return SizedBox(
      width: 240,
      child: PcdCard(
        padding: EdgeInsets.zero,
        radius: BorderRadius.circular(18),
        onTap: () => const ReserveRoute().go(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CoverImage(
              special.image,
              height: 200,
              radius: const BorderRadius.vertical(top: Radius.circular(17)),
              semanticLabel: special.name,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    special.spot.toUpperCase(),
                    style: t.labelS.copyWith(
                      fontSize: 10,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w700,
                      color: c.red,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    special.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleM.copyWith(fontSize: 16, height: 1.25),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    special.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyS.copyWith(color: c.soft, height: 1.45),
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

class _StoryCard extends StatelessWidget {
  const new({
    required this.story,
    required this.number,
    required this.onTap,
    super.key,
  });

  final EditStory story;
  final int number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final hasAction = story.action != null || story.link != null;
    return PcdCard(
      padding: EdgeInsets.zero,
      radius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CoverImage(
            story.image,
            height: 210,
            radius: const BorderRadius.vertical(top: Radius.circular(17)),
            semanticLabel: story.alt,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${number.toString().padLeft(2, '0')} — ${story.category} · '
                          '${story.kicker}'
                      .toUpperCase(),
                  style: t.labelS.copyWith(
                    fontSize: 10,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700,
                    color: c.red,
                  ),
                ),
                const SizedBox(height: 8),
                _Headline(story.headline, story.headlineItalic),
                const SizedBox(height: 8),
                Text(story.body, style: t.bodyM.copyWith(height: 1.55)),
                if (hasAction && story.cta != null) ...[
                  const SizedBox(height: 10),
                  if (story.action == 'apply')
                    PillButton(label: story.cta!, height: 42, onPressed: onTap)
                  else
                    GestureDetector(
                      onTap: onTap,
                      child: Text(
                        '${story.cta!} ›',
                        style: t.label.copyWith(fontSize: 13),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Join the 500+": position, restaurant and contact, sent by email.
class _Apply extends ConsumerStatefulWidget {
  const new({required this.onClose});

  final VoidCallback onClose;

  @override
  ConsumerState<_Apply> createState() => _ApplyState();
}

class _ApplyState extends ConsumerState<_Apply> {
  String? _role;
  String? _spot;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  String? _error;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final p = ref.read(myProfileProvider).value;
    _name.text = p?.fullName ?? '';
    _email.text = p?.email ?? '';
    _phone.text = p?.phone ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final String? problem;
    if (_role == null) {
      problem = 'Pick a position.';
    } else if (_spot == null) {
      problem = 'Pick a restaurant.';
    } else if (name.isEmpty) {
      problem = 'Add your full name.';
    } else if (!email.contains('@')) {
      problem = 'Add an email we can reach you at.';
    } else {
      problem = null;
    }
    setState(() => _error = problem);
    if (problem != null) return;
    final uri = Uri(
      scheme: 'mailto',
      path: careersEmail,
      query: _query({
        'subject': 'Application: $_role at $_spot',
        'body':
            'Name: $name\nEmail: $email\nPhone: ${_phone.text.trim()}\n'
            'Position: $_role\nRestaurant: $_spot\n\n'
            '(Attach your résumé to this email.)',
      }),
    );
    final ok = await launchUrl(uri);
    if (!mounted) return;
    if (ok) {
      setState(() => _done = true);
    } else {
      setState(
        () => _error = 'We couldn’t open your mail app. Email $careersEmail.',
      );
    }
  }

  static String _query(Map<String, String> q) => q.entries
      .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
      .join('&');

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    if (_done) {
      final first = _name.text.trim().split(' ').first;
      return PcdPage(
        title: 'Thank you, $first',
        onBack: widget.onClose,
        bottom: PrimaryButton(
          label: 'Back to the Edit',
          onPressed: widget.onClose,
        ),
        children: [
          Text(
            'Your application for $_role at $_spot is ready in your mail '
            'app. Send it with your résumé and our team will reach out if '
            'it’s a fit.',
            style: t.bodyM.copyWith(color: c.soft, height: 1.5),
          ),
        ],
      );
    }
    return PcdPage(
      title: 'Join the 500+',
      subtitle: 'Apply to any Prime Concepts Detroit restaurant.',
      onBack: widget.onClose,
      bottom: PrimaryButton(
        label: 'Submit Application',
        onPressed: () => unawaited(_submit()),
      ),
      children: [
        const Kicker('Position'),
        SizedBox(height: s.s2),
        PillChoices<String>(
          options: careerRoles,
          selected: {?_role},
          labelOf: (x) => x,
          onSelected: (x) => setState(() => _role = x),
        ),
        SizedBox(height: s.s4),
        const Kicker('Restaurant'),
        SizedBox(height: s.s2),
        PillChoices<String>(
          options: careerSpots,
          selected: {?_spot},
          labelOf: (x) => x,
          onSelected: (x) => setState(() => _spot = x),
        ),
        SizedBox(height: s.s4),
        PcdField(
          label: 'Full name',
          controller: _name,
          autofillHints: const [AutofillHints.name],
          textCapitalization: TextCapitalization.words,
        ),
        SizedBox(height: s.s3),
        PcdField(
          label: 'Email',
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
        ),
        SizedBox(height: s.s3),
        PcdField(
          label: 'Phone',
          controller: _phone,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
        ),
        SizedBox(height: s.s3),
        Text(
          'Submitting opens your mail app so you can attach your résumé.',
          style: t.bodyS.copyWith(color: c.inkMuted),
        ),
        if (_error != null) ...[
          SizedBox(height: s.s3),
          Text(_error!, style: t.bodyS.copyWith(fontSize: 13, color: c.red)),
        ],
      ],
    );
  }
}
