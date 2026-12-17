import 'dart:async';

import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/reserve/application/reserve_draft.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:url_launcher/url_launcher.dart';

const String _eventsEmail = 'events@primeconceptsdetroit.com';

enum _View { list, inquiry, sent }

/// Private Events: the venues, the latest concepts, and an event inquiry
/// that goes to the events team by email.
class PrivateEventsScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<PrivateEventsScreen> createState() => _PrivateEventsState();
}

class _PrivateEventsState extends ConsumerState<PrivateEventsScreen> {
  _View _view = _View.list;
  final _guests = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();
  String _type = occasionTypes.first;
  String _venue = 'No preference';
  String _time = timesOfDay[1];
  String _reach = reachBy.first;
  DateTime? _date;
  String? _error;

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
    for (final c in [_guests, _name, _email, _phone, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _dateLabel => _date == null
      ? 'Pick a date'
      : DateFormat('EEE, MMM d, y', 'en_US').format(_date!);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 2, 12, 31),
      initialDate: _date ?? now.add(const Duration(days: 30)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final phone = _phone.text.trim();
    String? error;
    if (name.isEmpty) {
      error = 'Add your full name.';
    } else if (!email.contains('@') && phone.length < 10) {
      error = 'Add an email or phone so we can reach you.';
    } else if (_date == null) {
      error = 'Pick an event date.';
    }
    setState(() => _error = error);
    if (error != null) return;
    final body = [
      'Occasion: $_type',
      'Preferred venue: $_venue',
      'Date: $_dateLabel ($_time)',
      'Guests: ${_guests.text.trim().isEmpty ? '—' : _guests.text.trim()}',
      'Name: $name',
      if (email.isNotEmpty) 'Email: $email',
      if (phone.isNotEmpty) 'Phone: $phone',
      'Best way to reach me: $_reach',
      if (_notes.text.trim().isNotEmpty) '\n${_notes.text.trim()}',
    ].join('\n');
    final ok = await launchUrl(
      Uri(
        scheme: 'mailto',
        path: _eventsEmail,
        query:
            'subject=${Uri.encodeComponent('Event inquiry: $_type')}'
            '&body=${Uri.encodeComponent(body)}',
      ),
    );
    if (!mounted) return;
    if (!ok) {
      setState(
        () => _error =
            'No email app found. Write to $_eventsEmail and we’ll take it '
            'from there.',
      );
      return;
    }
    setState(() => _view = _View.sent);
  }

  @override
  Widget build(BuildContext context) => switch (_view) {
    _View.list => _list(context),
    _View.inquiry => _inquiry(context),
    _View.sent => _sent(context),
  };

  Widget _list(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    return PcdPage(
      title: 'Private Events',
      subtitle: 'One hospitality group. Every kind of occasion.',
      bottom: PrimaryButton(
        label: 'Book an Event',
        onPressed: () => setState(() => _view = _View.inquiry),
      ),
      children: [
        Text(
          'Daytime and evening bookings throughout the week, with dedicated '
          'support from our event coordinators.',
          style: t.bodyM.copyWith(color: c.soft, height: 1.5),
        ),
        SizedBox(height: s.s4),
        const Kicker('Our Venues'),
        SizedBox(height: s.s3),
        for (final v in eventSpaces) ...[
          _SpaceCard(space: v),
          SizedBox(height: s.s4),
        ],
        const Kicker('The Latest Concepts'),
        SizedBox(height: s.s3),
        PcdCard(
          padding: EdgeInsets.zero,
          radius: BorderRadius.circular(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AspectRatio(
                aspectRatio: 1200 / 599,
                child: CoverImage('assets/pcd/pe_latest.jpg'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'The Boat House. Prime Concepts Detroit has acquired The '
                      'Beach Tiki Bar & Boil on the shores of Walled Lake. '
                      'Renovation begins in spring 2027.',
                      style: t.bodyM.copyWith(height: 1.5),
                    ),
                    SizedBox(height: s.s2 + 2),
                    Text(
                      'Stoli’s. A neighborhood tavern named for our own Stoli, '
                      'with pool tables, darts and trivia on Tuesdays. Full '
                      'buyouts for up to 160 guests.',
                      style: t.bodyM.copyWith(height: 1.5),
                    ),
                    SizedBox(height: s.s2),
                    GestureDetector(
                      onTap: () => unawaited(
                        launchUrl(
                          Uri.parse('https://eatatstolis.com/'),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                      child: Text(
                        'eatatstolis.com',
                        style: t.label.copyWith(
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _inquiry(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    Widget group(
      String label,
      List<String> options,
      String value,
      ValueChanged<String> pick,
    ) => Padding(
      padding: EdgeInsets.only(bottom: s.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Kicker(label),
          SizedBox(height: s.s2 + 2),
          PillChoices<String>(
            options: options,
            selected: {value},
            labelOf: (x) => x,
            onSelected: pick,
          ),
        ],
      ),
    );
    return PcdPage(
      title: 'Event Inquiry',
      subtitle:
          'Tell us about your occasion and our events team will be in '
          'touch.',
      onBack: () => setState(() => _view = _View.list),
      bottom: PrimaryButton(
        label: 'Send Inquiry',
        onPressed: () => unawaited(_submit()),
      ),
      children: [
        group(
          'The Occasion',
          occasionTypes,
          _type,
          (v) => setState(() => _type = v),
        ),
        group(
          'Preferred Venue',
          ['No preference', for (final v in eventSpaces) v.name],
          _venue,
          (v) => setState(() => _venue = v),
        ),
        const Kicker('Date & Guests'),
        SizedBox(height: s.s3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Event date', style: t.label),
                  SizedBox(height: s.s2 - 2),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      alignment: Alignment.centerLeft,
                      shape: RoundedRectangleBorder(
                        borderRadius: context.radius.rS,
                      ),
                      textStyle: t.bodyM,
                    ),
                    onPressed: () => unawaited(_pickDate()),
                    child: Text(_dateLabel, maxLines: 1),
                  ),
                ],
              ),
            ),
            SizedBox(width: s.s2 + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Guests', style: t.label),
                  SizedBox(height: s.s2 - 2),
                  TextField(
                    controller: _guests,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'e.g. 40'),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: s.s3),
        Text('Time of day', style: t.label),
        SizedBox(height: s.s2),
        PillChoices<String>(
          options: timesOfDay,
          selected: {_time},
          labelOf: (x) => x,
          onSelected: (v) => setState(() => _time = v),
        ),
        SizedBox(height: s.s5),
        const Kicker('Your Details'),
        SizedBox(height: s.s3),
        PcdField(
          label: 'Full name',
          controller: _name,
          hint: 'First and last name',
          autofillHints: const [AutofillHints.name],
          textCapitalization: TextCapitalization.words,
        ),
        SizedBox(height: s.s3),
        PcdField(
          label: 'Email',
          controller: _email,
          hint: 'you@email.com',
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
        ),
        SizedBox(height: s.s3),
        PcdField(
          label: 'Phone',
          controller: _phone,
          hint: '(248) 000-0000',
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
        ),
        SizedBox(height: s.s3),
        Text('Best way to reach you', style: t.label),
        SizedBox(height: s.s2),
        PillChoices<String>(
          options: reachBy,
          selected: {_reach},
          labelOf: (x) => x,
          onSelected: (v) => setState(() => _reach = v),
        ),
        SizedBox(height: s.s5),
        PcdField(
          label: 'Tell Us More',
          controller: _notes,
          maxLines: 4,
          hint:
              'Menu ideas, budget, A/V, décor or anything else we should know',
          textCapitalization: TextCapitalization.sentences,
        ),
        if (_error != null) ...[
          SizedBox(height: s.s3),
          Text(_error!, style: t.bodyS.copyWith(color: c.red, fontSize: 13)),
        ],
      ],
    );
  }

  Widget _sent(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final first = _name.text.trim().split(RegExp(r'\s+')).first;
    final rows = [
      ('Occasion', _type),
      ('Venue', _venue),
      ('Date', _dateLabel),
      ('Time', _time),
      if (_guests.text.trim().isNotEmpty) ('Guests', _guests.text.trim()),
    ];
    return PcdPage(
      title: 'Thank you, $first',
      showBack: false,
      bottom: PrimaryButton(
        label: 'Back to Private Events',
        onPressed: () => setState(() => _view = _View.list),
      ),
      children: [
        Text(
          'Send the email we opened for you and our events team will reach '
          'out by ${_reach.toLowerCase()} to start planning.',
          style: t.bodyM.copyWith(color: c.soft, height: 1.5),
        ),
        SizedBox(height: s.s4),
        PcdCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            children: [
              for (final (i, r) in rows.indexed)
                DetailRow(r.$1, r.$2, last: i == rows.length - 1),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpaceCard extends StatelessWidget {
  const new({required this.space});

  final EventSpace space;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    return PcdCard(
      padding: EdgeInsets.zero,
      radius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1076 / 651,
            child: CoverImage(space.image, semanticLabel: space.name),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(space.name, style: t.titleM),
                SizedBox(height: s.s1),
                Kicker(space.kicker, spacing: 2, color: c.red),
                SizedBox(height: s.s2),
                Text(space.body, style: t.bodyM.copyWith(height: 1.5)),
                SizedBox(height: s.s2),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final cap in space.capacities)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: context.radius.rFull,
                          border: Border.all(color: c.lineStrong),
                        ),
                        child: Text(cap, style: t.bodyS),
                      ),
                  ],
                ),
                SizedBox(height: s.s3),
                Row(
                  children: [
                    Expanded(
                      child: PillButton(
                        label: 'Email',
                        icon: Prime29Icons.email,
                        height: 40,
                        expand: true,
                        onPressed: () => unawaited(
                          sendEmail(
                            space.email,
                            subject: 'Private event at ${space.name}',
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: s.s2),
                    Expanded(
                      child: PillButton(
                        label: 'Call',
                        icon: Prime29Icons.phone,
                        height: 40,
                        outlined: true,
                        expand: true,
                        onPressed: () => unawaited(callPhone(space.phone)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
