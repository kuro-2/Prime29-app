import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/concierge/domain/concierge_brain.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/reserve/application/reserve_draft.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Book a table: date, guests, time, a word with the concierge, seating,
/// occasion and requests, then Confirm Reservation.
class BookScreen extends ConsumerStatefulWidget {
  const new({required this.venueId, this.party, super.key});

  final String venueId;
  final String? party;

  @override
  ConsumerState<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends ConsumerState<BookScreen> {
  final _requests = TextEditingController();
  String _seating = seatingOptions.first;
  String _occasion = occasions.first;
  late bool _tableCard = ref.read(experienceProvider).tableCard;
  String? _asked;

  Venue get _venue => venueById(widget.venueId);

  @override
  void initState() {
    super.initState();
    if (widget.party case final p?) {
      unawaited(
        Future.microtask(
          () => ref.read(reserveDraftProvider.notifier).setParty(p),
        ),
      );
    }
  }

  @override
  void dispose() {
    _requests.dispose();
    super.dispose();
  }

  bool _busy = false;

  Future<void> _confirm(ReserveDraft d, String time) async {
    if (ref.read(currentUserProvider) == null) {
      final ok = await const SignInRoute(
        reason: 'Sign in to book, so your table is saved to your account.',
      ).push<bool>(context);
      if (ok != true || !mounted) return;
    }
    setState(() => _busy = true);
    final res = await ref
        .read(experienceProvider.notifier)
        .book(
          venueId: _venue.id,
          at: atTime(d.day, time),
          party: d.party,
          seating: _seating,
          occasion: _occasion,
          requests: _requests.text,
          tableCard: ref.read(isMemberProvider) && _tableCard,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (res) {
      case Err(:final failure):
        showPrime29Snackbar(context, failure.message);
      case Ok(value: final booking):
        Prime29Haptics.success();
        BookedRoute(id: booking.id).pushReplacement(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final v = _venue;
    final d = ref.watch(reserveDraftProvider);
    final ctl = ref.read(reserveDraftProvider.notifier);
    final member = ref.watch(isMemberProvider);
    final name = ref.watch(myProfileProvider).value?.fullName;
    final now = DateTime.now();
    final days = bookableDays(now);
    final times = openTimes(d.day, now);
    final time = times.contains(d.time)
        ? d.time
        : (times.isEmpty ? null : times.first);

    Widget section(String label, Widget child) => Padding(
      padding: EdgeInsets.only(bottom: s.s4 + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Kicker(label),
          SizedBox(height: s.s2),
          child,
        ],
      ),
    );

    const chips = [
      'What’s good here?',
      'Dress code?',
      'Where do I park?',
      'Best seat?',
    ];

    return PcdPage(
      title: v.name,
      subtitle: v.type,
      bottom: PrimaryButton(
        label: 'Confirm Reservation',
        onPressed: time == null || _busy
            ? null
            : () => unawaited(_confirm(d, time)),
      ),
      children: [
        CoverImage(v.image, height: 170, radius: context.radius.rM),
        SizedBox(height: s.s4 + 2),
        section(
          'Date',
          PillChoices<DateTime>(
            scroll: true,
            options: days,
            selected: {d.day},
            labelOf: (x) => dayLabel(x, now),
            onSelected: ctl.setDay,
          ),
        ),
        section(
          'Guests',
          PillChoices<String>(
            scroll: true,
            options: partySizes,
            selected: {d.party},
            labelOf: (x) => x,
            onSelected: ctl.setParty,
          ),
        ),
        section(
          'Time',
          times.isEmpty
              ? Text(
                  'Tonight is fully booked. Try tomorrow.',
                  style: t.bodyM.copyWith(color: c.inkMuted),
                )
              : GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: s.s2,
                  crossAxisSpacing: s.s2,
                  childAspectRatio: 2.4,
                  children: [
                    for (final x in times)
                      ChoicePill(
                        label: x,
                        square: true,
                        height: 44,
                        selected: x == time,
                        onTap: () => ctl.setTime(x),
                      ),
                  ],
                ),
        ),
        // Concierge, before you book.
        PcdCard(
          padding: EdgeInsets.all(s.s3 + 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: c.deep,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.lineStrong),
                    ),
                    alignment: Alignment.center,
                    child: const BrandMark(PcdAssets.logo, width: 22),
                  ),
                  SizedBox(width: s.s2 + 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: 'Concierge',
                            children: [
                              TextSpan(
                                text: '.',
                                style: TextStyle(color: c.red),
                              ),
                            ],
                          ),
                          style: t.titleS.copyWith(fontSize: 14),
                        ),
                        Text(
                          'Ask me before you book.',
                          style: t.bodyS.copyWith(color: c.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: s.s2 + 2),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final q in chips)
                    ChoicePill(
                      label: q,
                      height: 34,
                      selected: _asked == q,
                      onTap: () => setState(() => _asked = q),
                    ),
                ],
              ),
              if (_asked != null) ...[
                SizedBox(height: s.s2 + 2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.75,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: c.paper,
                      border: Border.all(color: c.lineStrong),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                        bottomLeft: Radius.circular(6),
                      ),
                    ),
                    child: Text(
                      ConciergeBrain.reply('$_asked ${v.name}').text,
                      style: t.bodyS.copyWith(fontSize: 13, height: 1.45),
                    ),
                  ),
                ),
              ],
              SizedBox(height: s.s2 + 2),
              Material(
                color: c.paper,
                shape: StadiumBorder(side: BorderSide(color: c.lineStrong)),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () =>
                      unawaited(const ConciergeRoute().push<void>(context)),
                  child: SizedBox(
                    height: 42,
                    child: Row(
                      children: [
                        SizedBox(width: s.s3 + 2),
                        Expanded(
                          child: Text(
                            'Ask the concierge anything…',
                            style: t.bodyS.copyWith(
                              fontSize: 13,
                              color: c.inkMuted,
                            ),
                          ),
                        ),
                        Container(
                          width: 32,
                          height: 32,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: c.tomato,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Prime29Icons.arrowUp,
                            size: 16,
                            color: c.onTomato,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: s.s4 + 2),
        section(
          'Seating',
          PillChoices<String>(
            scroll: true,
            options: seatingOptions,
            selected: {_seating},
            labelOf: (x) => x,
            onSelected: (x) => setState(() => _seating = x),
          ),
        ),
        section(
          'Occasion',
          PillChoices<String>(
            scroll: true,
            options: occasions,
            selected: {_occasion},
            labelOf: (x) => x,
            onSelected: (x) => setState(() => _occasion = x),
          ),
        ),
        section(
          'Special Requests',
          TextField(
            controller: _requests,
            maxLines: 3,
            minLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Allergies, a surprise, anything we should know',
            ),
          ),
        ),
        if (member) ...[
          PcdCard(
            radius: BorderRadius.circular(14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(Prime29Icons.diamond, size: 18, color: c.red),
                SizedBox(width: s.s2 + 2),
                Expanded(
                  child: Text(
                    'Diamond: priority seating and 10% off food apply.',
                    style: t.bodyS.copyWith(fontSize: 13, color: c.soft),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: s.s2 + 2),
          PcdCard(
            radius: BorderRadius.circular(14),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: PcdSwitch(
              value: _tableCard,
              onChanged: (on) => setState(() => _tableCard = on),
              label: 'Table card for this visit',
              subtitle:
                  'Reserved for The Cut · Diamond Member'
                  '${name == null ? '' : ' $name'}',
            ),
          ),
        ],
      ],
    );
  }
}
