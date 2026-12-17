import 'dart:async';

import 'package:customer/features/orders/application/order_providers.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// "How was dinner at …?" Three photo tiles; a good visit invites a public
/// review, a poor one goes privately to the restaurant's managers.
Future<void> showReviewSheet(BuildContext context, OrderDetail detail) =>
    showPrime29Sheet<void>(
      context,
      builder: (_) => _ReviewSheet(detail: detail),
    );

enum _Step { rate, share, sorry, thanks }

class _ReviewSheet extends ConsumerStatefulWidget {
  const new({required this.detail});

  final OrderDetail detail;

  @override
  ConsumerState<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<_ReviewSheet> {
  final _note = TextEditingController();
  _Step _step = _Step.rate;
  DiningMood? _mood;
  bool _busy = false;
  String? _error;

  String get _name => widget.detail.place.restaurantName;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _later() {
    ref.read(experienceProvider.notifier).markReviewed(widget.detail.order.id);
    Navigator.of(context).pop();
  }

  Future<void> _pick(DiningMood mood) async {
    setState(() {
      _mood = mood;
      _busy = true;
    });
    final error = await ref
        .read(orderActionsProvider)
        .rate(widget.detail.order, stars: mood.stars);
    if (!mounted) return;
    ref.read(experienceProvider.notifier).markReviewed(widget.detail.order.id);
    setState(() {
      _busy = false;
      _error = error;
      _step = mood == DiningMood.needsWork ? _Step.sorry : _Step.share;
    });
  }

  Future<void> _sendFix() async {
    setState(() => _busy = true);
    final error = await ref
        .read(orderActionsProvider)
        .help(widget.detail.order.id, TicketType.quality, _note.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      if (error == null) _step = _Step.thanks;
    });
  }

  Future<void> _open(String site) async {
    final q = Uri.encodeQueryComponent('$_name reviews');
    final url = switch (site) {
      'google' => 'https://www.google.com/search?q=$q',
      'opentable' => 'https://www.opentable.com/s?term=$q',
      _ => 'https://www.yelp.com/search?find_desc=$q',
    };
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (mounted) setState(() => _step = _Step.thanks);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final first = ref.watch(myProfileProvider).value?.firstName;
    Widget title(String text) => Text.rich(
      TextSpan(
        text: text,
        children: [
          TextSpan(
            text: '.',
            style: TextStyle(color: c.red),
          ),
        ],
      ),
      style: t.displayS.copyWith(fontSize: 22),
      textAlign: _step == _Step.sorry ? TextAlign.start : TextAlign.center,
    );
    final later = Center(
      child: QuietButton(
        label: switch (_step) {
          _Step.rate => 'Not now',
          _Step.share => 'Maybe later',
          _ => 'Skip',
        },
        color: c.soft,
        onPressed: _later,
      ),
    );

    final body = switch (_step) {
      _Step.rate => [
        Row(
          children: [
            const SizedBox(
              width: 56,
              height: 56,
              child: CoverImage('assets/pcd/venue_prime29.jpg'),
            ),
            SizedBox(width: s.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Kicker('You dined with us'),
                  SizedBox(height: s.s1),
                  Text(
                    'How was dinner at $_name?',
                    style: t.titleL.copyWith(height: 1.25),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: s.s5),
        Row(
          children: [
            for (final (i, m) in DiningMood.values.indexed) ...[
              if (i > 0) SizedBox(width: s.s2 + 2),
              Expanded(
                child: _MoodTile(
                  mood: m,
                  selected: _mood == m,
                  onTap: _busy ? null : () => unawaited(_pick(m)),
                ),
              ),
            ],
          ],
        ),
        SizedBox(height: s.s2),
        later,
      ],
      _Step.share => [
        title(
          _mood == DiningMood.prime
              ? 'So glad it was prime'
              : 'Glad you enjoyed it',
        ),
        SizedBox(height: s.s3),
        Text(
          'Share it in a review. It means the world to the $_name team.',
          style: t.bodyM.copyWith(color: c.soft, height: 1.5),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: s.s5),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ReviewSite(
              label: 'Review on Google',
              mark: 'G',
              fill: c.ink,
              onTap: () => unawaited(_open('google')),
            ),
            SizedBox(width: s.s4 + 2),
            _ReviewSite(
              label: 'Review on OpenTable',
              mark: 'OT',
              fill: c.red,
              onTap: () => unawaited(_open('opentable')),
            ),
            SizedBox(width: s.s4 + 2),
            _ReviewSite(
              label: 'Review on Yelp',
              mark: 'Y',
              fill: c.red,
              onTap: () => unawaited(_open('yelp')),
            ),
          ],
        ),
        SizedBox(height: s.s2),
        later,
      ],
      _Step.sorry => [
        title('We’re sorry we missed the mark'),
        SizedBox(height: s.s3),
        Text(
          'Tell us what happened. It goes straight to the $_name management '
          'team, not online.',
          style: t.bodyM.copyWith(color: c.soft, height: 1.5),
        ),
        SizedBox(height: s.s4),
        TextField(
          controller: _note,
          maxLines: 4,
          minLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'The service, the food, the timing, anything',
          ),
        ),
        SizedBox(height: s.s4),
        PillButton(
          label: 'Send to Our Team',
          height: 48,
          expand: true,
          onPressed: _busy ? null : () => unawaited(_sendFix()),
        ),
        later,
      ],
      _Step.thanks => [
        title(first == null ? 'Thank you' : 'Thank you, $first'),
        SizedBox(height: s.s3),
        Text(
          _mood == DiningMood.needsWork
              ? 'A manager will reach out personally. We’ll make it right.'
              : 'We can’t wait to have you back.',
          style: t.bodyM.copyWith(color: c.soft, height: 1.5),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: s.s5),
        PillButton(
          label: 'Done',
          height: 48,
          expand: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(
        s.s5,
        s.s2,
        s.s5,
        s.s6 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...body,
          if (_error != null) ...[
            SizedBox(height: s.s2),
            Text(_error!, style: t.bodyS.copyWith(color: c.chili)),
          ],
        ],
      ),
    );
  }
}

class _MoodTile extends StatelessWidget {
  const new({required this.mood, required this.selected, required this.onTap});

  final DiningMood mood;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final r = BorderRadius.circular(18);
    return Semantics(
      button: true,
      selected: selected,
      label: mood.label,
      excludeSemantics: true,
      child: Material(
        color: c.deep,
        shape: RoundedRectangleBorder(
          borderRadius: r,
          side: BorderSide(color: selected ? c.ink : c.lineStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            children: [
              AspectRatio(aspectRatio: 1, child: CoverImage(mood.image)),
              SizedBox(height: context.space.s2),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
                child: Text(
                  mood.label,
                  textAlign: TextAlign.center,
                  style: context.text.label.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewSite extends StatelessWidget {
  const new({
    required this.label,
    required this.mark,
    required this.fill,
    required this.onTap,
  });

  final String label;
  final String mark;
  final Color fill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: fill,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox.square(
          dimension: 72,
          child: Center(
            child: Text(
              mark,
              style: context.text.titleL.copyWith(
                color: fill == context.tokens.ink
                    ? context.tokens.onTomato
                    : context.tokens.ink,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
