import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/menu/application/menu_controller.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:merchant/features/menu/presentation/section_editors.dart';
import 'package:merchant/features/promotions/application/promotions_controller.dart';
import 'package:merchant/features/promotions/domain/promotion_draft.dart';
import 'package:merchant/features/settings/presentation/settings_pages.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Promotions with redemptions, discount cost and revenue (PRD §5.6).
class PromotionsSettings extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final now = ref.watch(clockProvider)();
    void open(PromotionDraft? p) => unawaited(
      SettingsPage.push(
        context,
        p == null ? 'New offer' : p.name,
        PromotionEditor(initial: p ?? const PromotionDraft()),
      ),
    );

    return switch (ref.watch(promotionsProvider)) {
      AsyncData(value: final list) => ListView(
        padding: EdgeInsets.all(s.s5),
        children: [
          if (list.isNotEmpty) ...[
            Wrap(
              spacing: s.s3,
              runSpacing: s.s3,
              children: [
                MetricTile(
                  label: 'Redemptions',
                  value: '${list.fold(0, (a, p) => a + p.stats.redemptions)}',
                ),
                MetricTile(
                  label: 'Orders with offers',
                  value: Money(list.fold(0, (a, p) => a + p.stats.revenueCents))
                      .formatCompact(),
                ),
                MetricTile(
                  label: 'Discounts given',
                  value: Money(
                    list.fold(0, (a, p) => a + p.stats.discountCents),
                  ).formatCompact(),
                ),
              ],
            ),
            SizedBox(height: s.s4),
          ],
          SectionHeader(
            title: 'Offers',
            subtitle: 'Codes guests type, or automatic deals.',
            actionLabel: 'New offer',
            onAction: () => open(null),
          ),
          if (list.isEmpty)
            EmptyState(
              title: 'No offers yet',
              message: r'Try 10% off a first order, or free delivery over $30.',
              icon: Prime29Icons.promotions,
              actionLabel: 'Create an offer',
              onAction: () => open(null),
            ),
          for (final (:promo, :stats) in list)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Prime29Icons.percent),
              title: Text(promo.name),
              subtitle: Text(
                [
                  promo.summary,
                  promo.code ?? 'Automatic',
                  '${stats.redemptions} used',
                  if (stats.discountCents > 0)
                    '${Money(stats.discountCents).formatCompact()} off given',
                ].join(' · '),
              ),
              trailing: switch (promoState(promo, now)) {
                PromoState.live => const Prime29Tag(
                  label: 'Live',
                  tone: Tone.success,
                ),
                PromoState.scheduled => const Prime29Tag(
                  label: 'Scheduled',
                  tone: Tone.info,
                ),
                PromoState.ended => const Prime29Tag(label: 'Ended'),
                PromoState.paused => const Prime29Tag(
                  label: 'Paused',
                  tone: Tone.warning,
                ),
              },
              onTap: () => open(promo),
            ),
        ],
      ),
      AsyncError() => EmptyState(
        title: "We couldn't load your offers",
        message: 'Check your connection and try again.',
        icon: Prime29Icons.warning,
        actionLabel: 'Try again',
        onAction: () => ref.invalidate(promotionsProvider),
      ),
      _ => const Center(child: CircularProgressIndicator.adaptive()),
    };
  }
}

class PromotionEditor extends ConsumerStatefulWidget {
  const new({required this.initial, super.key});

  final PromotionDraft initial;

  @override
  ConsumerState<PromotionEditor> createState() => _PromotionEditorState();
}

class _PromotionEditorState extends ConsumerState<PromotionEditor> {
  late PromotionDraft _p = widget.initial;
  late final _name = TextEditingController(text: _p.name);
  late final _code = TextEditingController(text: _p.code ?? '');
  late final _value = TextEditingController(
    text: switch (_p.type) {
      PromoType.percentOff => '${_p.value / 100}'.replaceAll(
        RegExp(r'\.0$'),
        '',
      ),
      PromoType.amountOff => centsText(_p.value),
      _ => '',
    },
  );
  late final _min = TextEditingController(
    text: _p.minSubtotalCents == 0 ? '' : centsText(_p.minSubtotalCents),
  );
  late final _limit = TextEditingController(text: '${_p.usageLimit ?? ''}');
  late final _perGuest = TextEditingController(
    text: '${_p.perCustomerLimit ?? ''}',
  );
  bool _saving = false;
  String? _error;

  String _day(DateTime d) => UsFormat.day(d, now: DateTime.now());

  @override
  void dispose() {
    for (final c in [_name, _code, _value, _min, _limit, _perGuest]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Reads the text fields into the draft.
  PromotionDraft get _draft {
    final raw = _value.text.trim().replaceAll('%', '');
    final value = switch (_p.type) {
      PromoType.percentOff => ((double.tryParse(raw) ?? 0) * 100).round(),
      PromoType.amountOff => parsePriceCents(raw) ?? 0,
      _ => 0,
    };
    int? count(TextEditingController c) => int.tryParse(c.text.trim());
    return _p.copyWith(
      name: _name.text,
      code: () => _code.text.trim().isEmpty ? null : _code.text.trim(),
      value: value,
      minSubtotalCents: parsePriceCents(_min.text) ?? 0,
      usageLimit: () => count(_limit),
      perCustomerLimit: () => count(_perGuest),
    );
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await ref.read(promotionsControllerProvider).save(_draft);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = err;
    });
    if (err == null) {
      reportError(context, null, ok: 'Offer saved');
      Navigator.of(context).pop();
    }
  }

  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    final current = start ? _p.startsAt : _p.endsAt;
    final d = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (d == null) return;
    // Starts at the beginning of the day, ends at the end of it.
    final v = start ? d : DateTime(d.year, d.month, d.day, 23, 59);
    setState(
      () => _p = start
          ? _p.copyWith(startsAt: () => v)
          : _p.copyWith(endsAt: () => v),
    );
  }

  Future<void> _pickItems() async {
    final menus = ref.read(merchantMenusProvider).value ?? const <Menu>[];
    var items = {..._p.itemIds};
    var categories = {..._p.categoryIds};
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          builder: (ctx, scroll) => ListView(
            controller: scroll,
            padding: EdgeInsets.all(ctx.space.s4),
            children: [
              Text('Which items?', style: ctx.text.titleM),
              for (final m in menus)
                for (final c in m.categories) ...[
                  CheckRow(
                    label: 'All of ${c.name}',
                    subtitle: m.name,
                    selected: categories.contains(c.id),
                    onTap: () => set(
                      () => categories = categories.contains(c.id)
                          ? ({...categories}..remove(c.id))
                          : {...categories, c.id},
                    ),
                  ),
                  if (!categories.contains(c.id))
                    for (final i in c.items)
                      Padding(
                        padding: EdgeInsets.only(left: ctx.space.s5),
                        child: CheckRow(
                          label: i.name,
                          selected: items.contains(i.id),
                          onTap: () => set(
                            () => items = items.contains(i.id)
                                ? ({...items}..remove(i.id))
                                : {...items, i.id},
                          ),
                        ),
                      ),
                ],
            ],
          ),
        ),
      ),
    );
    setState(
      () => _p = _p.copyWith(
        itemIds: items.toList(),
        categoryIds: categories.toList(),
      ),
    );
  }

  Future<void> _addWindow() async {
    final starts = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 15, minute: 0),
      helpText: 'Starts',
    );
    if (starts == null || !mounted) return;
    final ends = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 18, minute: 0),
      helpText: 'Ends',
    );
    if (ends == null) return;
    String hhmm(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
    // Same window every day; operators can remove days after.
    setState(
      () => _p = _p.copyWith(
        schedule: [
          for (var d = 0; d < 7; d++)
            (weekday: d, starts: hhmm(starts), ends: hhmm(ends)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final t = context.text;
    final scope = _p.itemIds.length + _p.categoryIds.length;
    const dayNames = HoursEditor.weekdays;
    return EditorFrame(
      saving: _saving,
      onSave: _save,
      children: [
        Prime29TextField(
          label: 'Name guests see',
          hint: 'e.g. 10% off your first order',
          controller: _name,
        ),
        const SectionHeader(title: 'Offer'),
        Wrap(
          spacing: s.s2,
          runSpacing: s.s2,
          children: [
            for (final type in PromoType.values)
              Prime29Chip(
                label: type.label,
                selected: _p.type == type,
                onSelected: (_) => setState(() => _p = _p.copyWith(type: type)),
              ),
          ],
        ),
        SizedBox(height: s.s3),
        if (_p.type == PromoType.percentOff)
          Prime29TextField(
            label: 'Percent off',
            suffix: const Text('%'),
            controller: _value,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        if (_p.type == PromoType.amountOff)
          Prime29TextField(
            label: 'Amount off',
            prefix: const Text(r'$'),
            controller: _value,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        Prime29TextField(
          label: 'Minimum subtotal (optional)',
          prefix: const Text(r'$'),
          controller: _min,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Prime29Icons.food),
          title: Text(
            scope == 0 ? 'Whole menu' : '$scope items and categories',
          ),
          subtitle: Text(
            _p.needsItems
                ? 'Required: the free or BOGO item.'
                : 'Limit the offer to some items (optional).',
          ),
          trailing: const Icon(Prime29Icons.chevronRight),
          onTap: _pickItems,
        ),
        const SectionHeader(title: 'How guests get it'),
        ToggleRow(
          label: 'Apply automatically',
          help:
              'No code needed: the best automatic offer is applied at '
              'checkout.',
          value: _p.autoApply,
          onChanged: (v) => setState(() => _p = _p.copyWith(autoApply: v)),
        ),
        Prime29TextField(
          label: _p.autoApply ? 'Code (optional)' : 'Code',
          hint: 'e.g. WELCOME10',
          controller: _code,
          textCapitalization: TextCapitalization.characters,
        ),
        Wrap(
          spacing: s.s2,
          children: [
            for (final (mode, label) in const [
              ('delivery', 'Delivery'),
              ('pickup', 'Pickup'),
              ('curbside', 'Curbside'),
            ])
              Prime29Chip(
                label: label,
                selected: _p.modes.contains(mode),
                onSelected: (on) => setState(
                  () => _p = _p.copyWith(
                    modes: on
                        ? {..._p.modes, mode}
                        : ({..._p.modes}..remove(mode)),
                  ),
                ),
              ),
          ],
        ),
        ToggleRow(
          label: 'First order only',
          value: _p.firstOrderOnly,
          onChanged: (v) => setState(() => _p = _p.copyWith(firstOrderOnly: v)),
        ),
        ToggleRow(
          label: 'Rewards members only',
          value: _p.membersOnly,
          onChanged: (v) => setState(() => _p = _p.copyWith(membersOnly: v)),
        ),
        const SectionHeader(title: 'When'),
        Wrap(
          spacing: s.s2,
          children: [
            TextButton(
              onPressed: () => unawaited(_pickDate(start: true)),
              child: Text(
                _p.startsAt == null
                    ? 'Starts now'
                    : 'Starts ${_day(_p.startsAt!)}',
              ),
            ),
            TextButton(
              onPressed: () => unawaited(_pickDate(start: false)),
              child: Text(
                _p.endsAt == null ? 'No end date' : 'Ends ${_day(_p.endsAt!)}',
              ),
            ),
            if (_p.endsAt != null)
              QuietButton(
                label: 'Remove end',
                onPressed: () =>
                    setState(() => _p = _p.copyWith(endsAt: () => null)),
              ),
          ],
        ),
        if (_p.schedule.isEmpty)
          QuietButton(
            label: 'Only at certain times (happy hour)',
            onPressed: () => unawaited(_addWindow()),
          )
        else ...[
          Text(
            'Times: ${hoursText(_p.schedule.first.starts)} – '
            '${hoursText(_p.schedule.first.ends)}',
            style: t.bodyM,
          ),
          Wrap(
            spacing: s.s2,
            children: [
              for (var d = 0; d < 7; d++)
                Prime29Chip(
                  // Schedule uses 0 = Sunday; the names list starts Monday.
                  label: dayNames[(d + 6) % 7].substring(0, 3),
                  selected: _p.schedule.any((w) => w.weekday == d),
                  onSelected: (on) {
                    final w = _p.schedule.first;
                    setState(
                      () => _p = _p.copyWith(
                        schedule: on
                            ? [
                                ..._p.schedule,
                                (weekday: d, starts: w.starts, ends: w.ends),
                              ]
                            : [
                                for (final x in _p.schedule)
                                  if (x.weekday != d) x,
                              ],
                      ),
                    );
                  },
                ),
            ],
          ),
          QuietButton(
            label: 'Any time',
            onPressed: () =>
                setState(() => _p = _p.copyWith(schedule: const [])),
          ),
        ],
        const SectionHeader(title: 'Limits'),
        Row(
          children: [
            Expanded(
              child: Prime29TextField(
                label: 'Total uses',
                hint: 'Unlimited',
                controller: _limit,
                keyboardType: TextInputType.number,
              ),
            ),
            SizedBox(width: s.s3),
            Expanded(
              child: Prime29TextField(
                label: 'Per guest',
                hint: 'Unlimited',
                controller: _perGuest,
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        ToggleRow(
          label: 'Active',
          value: _p.active,
          onChanged: (v) => setState(() => _p = _p.copyWith(active: v)),
        ),
        if (_error != null)
          Padding(
            padding: EdgeInsets.only(top: s.s3),
            child: InfoBanner(message: _error!, tone: Tone.error),
          ),
        if (_p.id != null) ...[
          SizedBox(height: s.s4),
          DestructiveButton(
            label: 'Delete offer',
            onPressed: () async {
              final ok = await confirmDelete(
                context,
                'Delete this offer?',
                'Past orders keep their discount. Guests can no longer use it.',
              );
              if (!ok || !context.mounted) return;
              final err = await ref
                  .read(promotionsControllerProvider)
                  .delete(_p.id!);
              if (!context.mounted) return;
              reportError(context, err, ok: 'Offer deleted');
              if (err == null) Navigator.of(context).pop();
            },
          ),
        ],
      ],
    );
  }
}
