import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:merchant/features/menu/presentation/section_editors.dart';
import 'package:merchant/features/onboarding/presentation/hours_editor.dart';
import 'package:merchant/features/settings/application/settings_controller.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// A pushed settings page (iOS swipe-back via the platform page route).
class SettingsPage extends StatelessWidget {
  const new({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  static Future<void> push(BuildContext context, String title, Widget child) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SettingsPage(title: title, child: child),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: context.space.maxContentWidth),
          child: child,
        ),
      ),
    ),
  );
}

/// Shows the settings row once loaded (spinner / error otherwise).
class _WithSettings extends ConsumerWidget {
  const new({required this.builder});

  final Widget Function(Map<String, dynamic> row) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(storeSettingsProvider)) {
        AsyncData(value: final row?) => builder(row),
        AsyncData() => const EmptyState(
          title: 'No store selected',
          message: 'Pick a store from the top bar.',
          icon: Prime29Icons.store,
        ),
        AsyncError() => EmptyState(
          title: "We couldn't load your settings",
          message: 'Check your connection and try again.',
          icon: Prime29Icons.warning,
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(storeSettingsProvider),
        ),
        _ => const Center(child: CircularProgressIndicator.adaptive()),
      };
}

// ----------------------------------------------------------------- hours

class HoursSettings extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) =>
      _WithSettings(builder: (row) => _HoursForm(row: row));
}

class _HoursForm extends ConsumerStatefulWidget {
  const new({required this.row});

  final Map<String, dynamic> row;

  @override
  ConsumerState<_HoursForm> createState() => _HoursFormState();
}

class _HoursFormState extends ConsumerState<_HoursForm> {
  late List<OpenRange> _hours = [
    for (final h in (widget.row['opening_hours'] as List? ?? const []))
      (
        weekday: ((h as Map)['weekday'] as num).toInt(),
        opens: (h['opens'] as String).substring(0, 5),
        closes: (h['closes'] as String).substring(0, 5),
      ),
  ];
  bool _saving = false;

  List<Map<String, dynamic>> get _special {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    return [
      for (final s in (widget.row['special_hours'] as List? ?? const []))
        if (!DateTime.parse((s as Map)['date'] as String).isBefore(start))
          s.cast<String, dynamic>(),
    ]..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final err = await ref.read(settingsControllerProvider).saveHours(_hours);
    if (!mounted) return;
    setState(() => _saving = false);
    reportError(context, err, ok: 'Hours saved');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return EditorFrame(
      saving: _saving,
      onSave: _save,
      children: [
        const SectionHeader(
          title: 'Regular hours',
          subtitle:
              'Add a second range for split shifts, e.g. lunch and dinner.',
        ),
        WeeklyHours(
          value: _hours,
          onChanged: (v) => setState(() => _hours = v),
        ),
        SectionHeader(
          title: 'Holidays & special days',
          subtitle: 'These replace regular hours on that date.',
          actionLabel: 'Add a day',
          onAction: () => unawaited(showSpecialDaySheet(context, ref)),
        ),
        if (_special.isEmpty)
          Text(
            'No special days coming up.',
            style: t.bodyM.copyWith(color: context.tokens.inkMuted),
          ),
        for (final d in _special)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Prime29Icons.calendar),
            title: Text(
              UsFormat.day(
                DateTime.parse(d['date'] as String),
                now: DateTime.now(),
              ),
            ),
            subtitle: Text(
              [
                if (d['closed'] == true) 'Closed' else _range(d),
                if ((d['note'] as String?)?.isNotEmpty ?? false)
                  d['note'] as String,
              ].join(' · '),
            ),
            trailing: Prime29IconButton(
              icon: Prime29Icons.delete,
              semanticLabel: 'Remove',
              onPressed: () async {
                final err = await ref
                    .read(settingsControllerProvider)
                    .deleteSpecialDay(d['id'] as String);
                if (context.mounted) reportError(context, err);
              },
            ),
          ),
      ],
    );
  }
}

String _range(Map<String, dynamic> d) {
  final opens = hoursText(d['opens'] as String);
  return '$opens – ${hoursText(d['closes'] as String)}';
}

/// "13:30:00" → "1:30 PM".
String hoursText(String hhmmss) {
  final p = hhmmss.split(':');
  return UsFormat.time(DateTime(2000, 1, 1, int.parse(p[0]), int.parse(p[1])));
}

String _hhmm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:'
    '${t.minute.toString().padLeft(2, '0')}';

Future<void> showSpecialDaySheet(BuildContext context, WidgetRef ref) async {
  final now = DateTime.now();
  final date = await showDatePicker(
    context: context,
    firstDate: DateTime(now.year, now.month, now.day),
    lastDate: now.add(const Duration(days: 365)),
    helpText: 'Special day',
  );
  if (date == null || !context.mounted) return;
  var closed = true;
  var opens = const TimeOfDay(hour: 11, minute: 0);
  var closes = const TimeOfDay(hour: 15, minute: 0);
  final note = TextEditingController();
  final save = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) {
        final s = ctx.space;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            s.s5,
            0,
            s.s5,
            s.s5 + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                UsFormat.day(date, now: DateTime.now()),
                style: ctx.text.titleM,
              ),
              ToggleRow(
                label: 'Closed all day',
                value: closed,
                onChanged: (v) => set(() => closed = v),
              ),
              if (!closed)
                Row(
                  children: [
                    TextButton(
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: ctx,
                          initialTime: opens,
                        );
                        if (t != null) set(() => opens = t);
                      },
                      child: Text('Opens ${opens.format(ctx)}'),
                    ),
                    TextButton(
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: ctx,
                          initialTime: closes,
                        );
                        if (t != null) set(() => closes = t);
                      },
                      child: Text('Closes ${closes.format(ctx)}'),
                    ),
                  ],
                ),
              Prime29TextField(
                label: 'Note (optional)',
                hint: 'e.g. Thanksgiving',
                controller: note,
              ),
              SizedBox(height: s.s4),
              PrimaryButton(
                label: 'Save day',
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        );
      },
    ),
  );
  if (save != true || !context.mounted) return;
  final err = await ref
      .read(settingsControllerProvider)
      .saveSpecialDay(
        date: date,
        closed: closed,
        opens: _hhmm(opens),
        closes: _hhmm(closes),
        note: note.text.trim().isEmpty ? null : note.text.trim(),
      );
  if (context.mounted) reportError(context, err, ok: 'Special day saved');
}

// -------------------------------------------------------------- ordering

class OrderingSettings extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) =>
      _WithSettings(builder: (row) => _OrderingForm(row: row));
}

class _OrderingForm extends ConsumerStatefulWidget {
  const new({required this.row});

  final Map<String, dynamic> row;

  @override
  ConsumerState<_OrderingForm> createState() => _OrderingFormState();
}

class _OrderingFormState extends ConsumerState<_OrderingForm> {
  late final Map<String, Object?> _v = {
    for (final k in const [
      'accepts_delivery',
      'accepts_pickup',
      'accepts_curbside',
      'auto_accept',
      'pickup_tipping',
      'default_prep_minutes',
      'lead_time_minutes',
      'scheduling_days_ahead',
      'auto_cancel_minutes',
      'max_orders_per_slot',
    ])
      k: widget.row[k],
  };
  bool _saving = false;

  bool _b(String k) => _v[k] == true;
  int _i(String k, int fallback) => (_v[k] as num?)?.toInt() ?? fallback;

  Future<void> _save() async {
    setState(() => _saving = true);
    final err = await ref.read(settingsControllerProvider).update(_v);
    if (!mounted) return;
    setState(() => _saving = false);
    reportError(context, err, ok: 'Ordering settings saved');
  }

  Widget _stepper(
    String label,
    String key, {
    required int fallback,
    required int min,
    required int max,
    String? help,
    int step = 1,
  }) {
    final t = context.text;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.space.s2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: t.bodyL),
                if (help != null)
                  Text(
                    help,
                    style: t.bodyS.copyWith(color: context.tokens.inkMuted),
                  ),
              ],
            ),
          ),
          QuantityStepper(
            value: _i(key, fallback) ~/ step,
            min: min ~/ step,
            max: max ~/ step,
            onChanged: (n) => setState(() => _v[key] = n * step),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final throttled = _v['max_orders_per_slot'] != null;
    return EditorFrame(
      saving: _saving,
      onSave: _save,
      children: [
        const SectionHeader(title: 'How guests can order'),
        for (final (key, label) in const [
          ('accepts_delivery', 'Delivery'),
          ('accepts_pickup', 'Pickup'),
          ('accepts_curbside', 'Curbside pickup'),
        ])
          ToggleRow(
            label: label,
            value: _b(key),
            onChanged: (v) => setState(() => _v[key] = v),
          ),
        const SectionHeader(title: 'Timing'),
        _stepper(
          'Default prep time (min)',
          'default_prep_minutes',
          fallback: 20,
          min: 5,
          max: 90,
          step: 5,
          help: 'Pre-selected when you accept an order.',
        ),
        _stepper(
          'Schedule-ahead lead time (min)',
          'lead_time_minutes',
          fallback: 30,
          min: 15,
          max: 240,
          step: 15,
        ),
        _stepper(
          'Days guests can schedule ahead',
          'scheduling_days_ahead',
          fallback: 3,
          min: 0,
          max: 14,
        ),
        _stepper(
          'Auto-cancel unaccepted orders after (min)',
          'auto_cancel_minutes',
          fallback: 8,
          min: 3,
          max: 30,
          help: 'The guest is refunded automatically.',
        ),
        ToggleRow(
          label: 'Accept orders automatically',
          help: 'Uses the default prep time. You still hear the chime.',
          value: _b('auto_accept'),
          onChanged: (v) => setState(() => _v['auto_accept'] = v),
        ),
        const SectionHeader(title: 'Busy times'),
        ToggleRow(
          label: 'Limit orders per 15 minutes',
          help: 'When a slot is full, guests are asked to pick a later time.',
          value: throttled,
          onChanged: (v) =>
              setState(() => _v['max_orders_per_slot'] = v ? 8 : null),
        ),
        if (throttled)
          _stepper(
            'Max orders per 15 minutes',
            'max_orders_per_slot',
            fallback: 8,
            min: 1,
            max: 60,
          ),
        const SectionHeader(title: 'Tips'),
        ToggleRow(
          label: 'Ask for a tip on pickup orders',
          help: '100% of tips go to your staff, and guests are told so.',
          value: _b('pickup_tipping'),
          onChanged: (v) => setState(() => _v['pickup_tipping'] = v),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ fees

const feeTypes = {
  'service': ('Service fee', 'Charged on every order.'),
  'small_order': (
    'Small-order fee',
    'Only when the subtotal is below a minimum.',
  ),
  'packaging': ('Packaging fee', 'Bags, boxes and cutlery.'),
};

class FeesSettings extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => _WithSettings(
    builder: (row) {
      final fees = {
        for (final f in (row['fees'] as List? ?? const []))
          (f as Map)['type'] as String: f.cast<String, dynamic>(),
      };
      return ListView(
        padding: EdgeInsets.all(context.space.s5),
        children: [
          const InfoBanner(
            message:
                'Every fee is shown to guests by name at checkout, before '
                'they pay.',
          ),
          for (final type in feeTypes.keys)
            _FeeCard(type: type, row: fees[type]),
        ],
      );
    },
  );
}

class _FeeCard extends ConsumerStatefulWidget {
  const new({required this.type, this.row});

  final String type;
  final Map<String, dynamic>? row;

  @override
  ConsumerState<_FeeCard> createState() => _FeeCardState();
}

class _FeeCardState extends ConsumerState<_FeeCard> {
  late bool _active = widget.row?['active'] as bool? ?? false;
  late String _mode = widget.row?['mode'] as String? ?? 'flat';
  late final _flat = TextEditingController(
    text: _cents(widget.row?['flat_cents']),
  );
  late final _pct = TextEditingController(
    text: widget.row?['pct_bps'] == null
        ? ''
        : ((widget.row!['pct_bps'] as num) / 100).toString(),
  );
  late final _cap = TextEditingController(
    text: _cents(widget.row?['cap_cents']),
  );
  late final _threshold = TextEditingController(
    text: _cents(widget.row?['threshold_cents']),
  );
  bool _saving = false;
  String? _error;

  static String _cents(Object? v) =>
      v == null ? '' : centsText((v as num).toInt());

  @override
  void dispose() {
    for (final c in [_flat, _pct, _cap, _threshold]) {
      c.dispose();
    }
    super.dispose();
  }

  FeeSetting get _setting {
    final pct = double.tryParse(_pct.text.trim().replaceAll('%', ''));
    return (
      type: widget.type,
      active: _active,
      mode: _mode,
      flatCents: parsePriceCents(_flat.text),
      pctBps: pct == null ? null : (pct * 100).round(),
      capCents: parsePriceCents(_cap.text),
      thresholdCents: parsePriceCents(_threshold.text),
    );
  }

  Future<void> _save() async {
    final problem = feeProblem(_setting);
    setState(() => _error = problem);
    if (problem != null) return;
    setState(() => _saving = true);
    final err = await ref
        .read(settingsControllerProvider)
        .saveFee(_setting, id: widget.row?['id'] as String?);
    if (!mounted) return;
    setState(() => _saving = false);
    reportError(context, err, ok: '${feeTypes[widget.type]!.$1} saved');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final (title, help) = feeTypes[widget.type]!;
    return Padding(
      padding: EdgeInsets.only(top: s.s4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.tokens.surface,
          borderRadius: context.radius.rL,
          border: Border.all(color: context.tokens.line),
        ),
        child: Padding(
          padding: EdgeInsets.all(s.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ToggleRow(
                label: title,
                help: help,
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
              if (_active) ...[
                SegmentedSwitch<String>(
                  options: const [
                    SegmentOption(value: 'flat', label: r'$ flat'),
                    SegmentOption(value: 'percent', label: '% of subtotal'),
                    SegmentOption(value: 'percent_capped', label: '% with cap'),
                  ],
                  value: _mode,
                  onChanged: (v) => setState(() => _mode = v),
                ),
                SizedBox(height: s.s3),
                if (_mode == 'flat')
                  Prime29TextField(
                    label: 'Amount',
                    prefix: const Text(r'$'),
                    controller: _flat,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  )
                else
                  Prime29TextField(
                    label: 'Percent',
                    suffix: const Text('%'),
                    controller: _pct,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                if (_mode == 'percent_capped')
                  Prime29TextField(
                    label: 'Cap',
                    prefix: const Text(r'$'),
                    controller: _cap,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                if (widget.type == 'small_order')
                  Prime29TextField(
                    label: 'Applies to orders under',
                    prefix: const Text(r'$'),
                    controller: _threshold,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
              ],
              if (_error != null)
                Padding(
                  padding: EdgeInsets.only(top: s.s2),
                  child: InfoBanner(message: _error!, tone: Tone.error),
                ),
              SizedBox(height: s.s3),
              SecondaryButton(
                label: _saving ? 'Saving…' : 'Save',
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
