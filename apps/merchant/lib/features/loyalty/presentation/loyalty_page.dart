import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/loyalty/application/loyalty_controller.dart';
import 'package:merchant/features/loyalty/domain/loyalty_drafts.dart';
import 'package:merchant/features/loyalty/presentation/loyalty_members.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:merchant/features/menu/presentation/section_editors.dart';
import 'package:merchant/features/settings/presentation/settings_pages.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

void _open(BuildContext context, String title, Widget page) =>
    unawaited(SettingsPage.push(context, title, page));

/// Settings → Loyalty (PRD §6, DESIGN.md §9.4).
class LoyaltySettings extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    return switch (ref.watch(loyaltyConfigProvider)) {
      AsyncData(value: null) => const _Templates(firstRun: true),
      AsyncData(value: final config?) => _Overview(config: config),
      AsyncError(:final error) => Padding(
        padding: EdgeInsets.all(s.s5),
        child: EmptyState(
          title: "Couldn't load loyalty",
          message: error is AppFailure
              ? error.message
              : 'Check your connection and try again.',
          icon: Prime29Icons.warning,
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(loyaltyConfigProvider),
        ),
      ),
      _ => const Center(child: CircularProgressIndicator.adaptive()),
    };
  }
}

class _Templates extends ConsumerStatefulWidget {
  const new({required this.firstRun});

  final bool firstRun;

  @override
  ConsumerState<_Templates> createState() => _TemplatesState();
}

class _TemplatesState extends ConsumerState<_Templates> {
  String? _busy;

  Future<void> _apply(String id) async {
    if (!widget.firstRun) {
      final ok = await confirmDelete(
        context,
        'Reset from this template?',
        'Earn rate, expiry, referrals and tiers are replaced. Rewards stay. '
            "Customers' points don't change.",
      );
      if (!ok) return;
    }
    setState(() => _busy = id);
    final error = await ref.read(loyaltyControllerProvider).applyTemplate(id);
    if (!mounted) return;
    setState(() => _busy = null);
    if (error != null) {
      showPrime29Snackbar(context, error);
    } else if (!widget.firstRun) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        if (widget.firstRun) ...[
          const InfoBanner(
            title: 'Reward your regulars',
            message:
                'Pick a starting point. You can change every number later, '
                'and the preview shows what customers see.',
          ),
          SizedBox(height: s.s4),
        ],
        for (final (id, name, help) in loyaltyTemplates)
          Padding(
            padding: EdgeInsets.only(bottom: s.s3),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Prime29Icons.rewards),
              title: Text(name),
              subtitle: Text(help),
              trailing: _busy == id
                  ? const CircularProgressIndicator.adaptive()
                  : const Icon(Prime29Icons.chevronRight),
              onTap: _busy == null ? () => unawaited(_apply(id)) : null,
            ),
          ),
      ],
    );
  }
}

String _topTierNote(ProgramDraft p, TierDraft? top) {
  if (top == null || top.multiplier <= 1) return '';
  final pts = groupDigits(p.earnFor(2500, multiplier: top.multiplier));
  return ' (${top.name}: $pts)';
}

String _eventLabel(BonusEventDraft e) => e.kind == 'multiplier'
    ? '${e.multiplier}× points'
    : '+${e.points} pts per item';

class _Overview extends ConsumerWidget {
  const new({required this.config});

  final LoyaltyConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final p = config.program;
    final place = ref.watch(workplaceProvider);
    final liability = ref.watch(liabilityProvider).value;
    final top = config.tiers.isEmpty ? null : config.tiers.last;
    final cheapest = ([
      ...config.rewards.where((r) => r.active),
    ]..sort((a, b) => a.pointsCost.compareTo(b.pointsCost))).firstOrNull;
    final now = ref.watch(clockProvider)();

    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        if (!p.active) ...[
          const InfoBanner(
            tone: Tone.warning,
            title: 'Loyalty is off',
            message: "Customers don't earn or redeem points right now.",
          ),
          SizedBox(height: s.s4),
        ],
        // Live preview (DESIGN.md §9.4).
        LoyaltyCard(
          restaurantName: place?.restaurantName ?? 'Your restaurant',
          points: p.earnFor(2500) * 3,
          tierName: config.tiers.firstOrNull?.name ?? 'Member',
          nextRewardLabel: cheapest == null
              ? 'Add a reward'
              : '${groupDigits(cheapest.pointsCost)} pts = ${cheapest.name}',
          progress: cheapest == null
              ? 0
              : (p.earnFor(2500) * 3 / cheapest.pointsCost).clamp(0, 1),
        ),
        SizedBox(height: s.s3),
        Text(p.summary(config.rewards), style: context.text.bodyM),
        SizedBox(height: s.s2),
        Text(
          r'On a $25 order: '
          '${groupDigits(p.earnFor(2500))} points'
          '${_topTierNote(p, top)}.',
          style: context.text.bodyS,
        ),
        if (liability != null) ...[
          SizedBox(height: s.s5),
          Wrap(
            spacing: s.s3,
            runSpacing: s.s3,
            children: [
              MetricTile(
                label: 'Members',
                value: groupDigits(liability.members),
              ),
              MetricTile(
                label: 'Points outstanding',
                value: groupDigits(liability.available),
              ),
              MetricTile(
                label: 'Worth (liability)',
                value: Money(liability.valueCents).format(),
              ),
              MetricTile(
                label: 'Earned, 30 days',
                value: groupDigits(liability.earned30d),
              ),
              MetricTile(
                label: 'Redeemed, 30 days',
                value: groupDigits(liability.redeemed30d),
              ),
              if (liability.expiring30d case final e?)
                MetricTile(label: 'Expiring in 30 days', value: groupDigits(e)),
            ],
          ),
          if (liability.flagged > 0) ...[
            SizedBox(height: s.s3),
            InfoBanner(
              tone: Tone.warning,
              title:
                  '${liability.flagged} '
                  '${liability.flagged == 1 ? 'account' : 'accounts'} paused',
              message: 'Unusual redemptions. Review them in Members.',
              actionLabel: 'Review',
              onAction: () =>
                  _open(context, 'Members', const LoyaltyMembersPage()),
            ),
          ],
        ],
        SizedBox(height: s.s5),
        SectionHeader(
          title: 'Program',
          actionLabel: 'Edit',
          onAction: () =>
              _open(context, 'Program', ProgramEditor(config: config)),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Prime29Icons.customers),
          title: const Text('Members & adjustments'),
          subtitle: const Text('Look up a guest, add or remove points'),
          trailing: const Icon(Prime29Icons.chevronRight),
          onTap: () => _open(context, 'Members', const LoyaltyMembersPage()),
        ),
        SizedBox(height: s.s4),
        SectionHeader(
          title: 'Tiers',
          subtitle: 'Based on points earned in the last 12 months.',
          actionLabel: 'Add tier',
          onAction: () => _open(
            context,
            'New tier',
            TierEditor(
              programId: p.id!,
              initial: TierDraft(position: config.tiers.length),
            ),
          ),
        ),
        for (final t in config.tiers)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Prime29Icons.crown),
            title: Text(t.name),
            subtitle: Text(
              '${groupDigits(t.thresholdPoints)}+ points · '
              '${t.multiplier}× points',
            ),
            trailing: const Icon(Prime29Icons.chevronRight),
            onTap: () => _open(
              context,
              t.name,
              TierEditor(programId: p.id!, initial: t),
            ),
          ),
        SizedBox(height: s.s4),
        SectionHeader(
          title: 'Rewards',
          actionLabel: 'Add reward',
          onAction: () => _open(
            context,
            'New reward',
            RewardEditor(
              programId: p.id!,
              tiers: config.tiers,
              initial: const RewardDraft(),
            ),
          ),
        ),
        if (config.rewards.isEmpty)
          Text(
            'Add a reward so points have a goal.',
            style: context.text.bodyS,
          ),
        for (final r in config.rewards)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Prime29Icons.rewards),
            title: Text(r.name),
            subtitle: Text(
              '${groupDigits(r.pointsCost)} pts · ${r.detail}'
              '${r.id == p.birthdayRewardId ? ' · birthday gift' : ''}',
            ),
            trailing: r.active
                ? const Icon(Prime29Icons.chevronRight)
                : const Prime29Tag(label: 'Hidden'),
            onTap: () => _open(
              context,
              r.name,
              RewardEditor(programId: p.id!, tiers: config.tiers, initial: r),
            ),
          ),
        SizedBox(height: s.s4),
        SectionHeader(
          title: 'Bonus events',
          subtitle: 'Double points days and item bonuses.',
          actionLabel: 'Add event',
          onAction: () => _open(
            context,
            'New event',
            EventEditor(
              programId: p.id!,
              initial: BonusEventDraft(
                name: 'Double points weekend',
                startsAt: now,
                endsAt: now.add(const Duration(days: 2)),
              ),
            ),
          ),
        ),
        for (final e in config.events)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Prime29Icons.star),
            title: Text(e.name),
            subtitle: Text(
              '${_eventLabel(e)} · ${UsFormat.day(e.startsAt, now: now)} – '
              '${UsFormat.day(e.endsAt, now: now)}',
            ),
            trailing: e.endsAt.isBefore(now)
                ? const Prime29Tag(label: 'Ended')
                : const Icon(Prime29Icons.chevronRight),
            onTap: () => _open(
              context,
              e.name,
              EventEditor(programId: p.id!, initial: e),
            ),
          ),
        SizedBox(height: s.s6),
        SecondaryButton(
          label: 'Reset from a template',
          onPressed: () =>
              _open(context, 'Templates', const _Templates(firstRun: false)),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------- editors

/// Shared save/error plumbing for the editors below.
mixin _Saving<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool saving = false;
  String? error;

  Future<void> run(Future<String?> Function() body) async {
    setState(() {
      saving = true;
      error = null;
    });
    final e = await body();
    if (!mounted) return;
    setState(() {
      saving = false;
      error = e;
    });
    if (e == null) Navigator.of(context).pop();
  }

  List<Widget> footer(String label, VoidCallback onSave) => [
    if (error case final e?) ...[
      SizedBox(height: context.space.s3),
      InfoBanner(tone: Tone.error, message: e),
    ],
    SizedBox(height: context.space.s4),
    PrimaryButton(
      label: label,
      loading: saving,
      onPressed: saving ? null : onSave,
    ),
  ];
}

final List<TextInputFormatter> _digits = [
  FilteringTextInputFormatter.digitsOnly,
];

int _num(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

class ProgramEditor extends ConsumerStatefulWidget {
  const new({required this.config, super.key});

  final LoyaltyConfig config;

  @override
  ConsumerState<ProgramEditor> createState() => _ProgramEditorState();
}

class _ProgramEditorState extends ConsumerState<ProgramEditor>
    with _Saving<ProgramEditor> {
  late ProgramDraft _p = widget.config.program;
  late final _name = TextEditingController(text: _p.name);
  late final _ppd = TextEditingController(
    text: _p.pointsPerDollar.toString().replaceAll(RegExp(r'\.0$'), ''),
  );
  late final _min = TextEditingController(
    text: _p.minOrderToEarnCents == 0 ? '' : centsText(_p.minOrderToEarnCents),
  );
  late final _months = TextEditingController(text: '${_p.expiryMonths}');
  late final _refA = TextEditingController(
    text: '${_p.referralPointsReferrer}',
  );
  late final _refB = TextEditingController(text: '${_p.referralPointsReferee}');
  late final _refMin = TextEditingController(
    text: _p.referralMinOrderCents == 0
        ? ''
        : centsText(_p.referralMinOrderCents),
  );
  late final _cap = TextEditingController(
    text: _p.earnCapPerDay == 0 ? '' : '${_p.earnCapPerDay}',
  );
  late final _first = TextEditingController(text: '${_p.firstOrderBonus}');
  late final _maxRewards = TextEditingController(
    text: '${_p.maxRewardsPerOrder}',
  );
  late final _value = TextEditingController(
    text: (_p.pointValueMillicents / 1000).toString(),
  );

  late final List<TextEditingController> _all = [
    _name, _ppd, _min, _months, _refA, _refB, _refMin, _cap, _first, //
    _maxRewards, _value,
  ];

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  ProgramDraft get _draft => _p.copyWith(
    name: _name.text,
    pointsPerDollar: double.tryParse(_ppd.text.trim()) ?? 0,
    minOrderToEarnCents: parsePriceCents(_min.text) ?? 0,
    expiryMonths: _num(_months),
    referralPointsReferrer: _num(_refA),
    referralPointsReferee: _num(_refB),
    referralMinOrderCents: parsePriceCents(_refMin.text) ?? 0,
    earnCapPerDay: _num(_cap),
    firstOrderBonus: _num(_first),
    maxRewardsPerOrder: _num(_maxRewards),
    pointValueMillicents: ((double.tryParse(_value.text.trim()) ?? 0.1) * 1000)
        .round(),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final rewards = widget.config.rewards.where((r) => r.active).toList();
    final preview = _draft;
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        Text(preview.summary(widget.config.rewards), style: context.text.bodyM),
        SizedBox(height: s.s4),
        ToggleRow(
          label: 'Loyalty on',
          help: 'Turn off to pause earning and redeeming.',
          value: _p.active,
          onChanged: (v) => setState(() => _p = _p.copyWith(active: v)),
        ),
        Prime29TextField(
          label: 'Program name',
          controller: _name,
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: r'Points per $1',
          controller: _ppd,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'Minimum order to earn (optional)',
          controller: _min,
          hint: '10.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'First-order bonus points',
          controller: _first,
          keyboardType: TextInputType.number,
          inputFormatters: _digits,
        ),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'Daily points cap per guest (optional)',
          helper: 'Stops unusual earning. Leave empty for no cap.',
          controller: _cap,
          keyboardType: TextInputType.number,
          inputFormatters: _digits,
        ),
        SizedBox(height: s.s5),
        const SectionHeader(title: 'Expiry'),
        for (final (policy, label, help) in const [
          (
            'inactivity',
            'After inactivity',
            'All points expire after this many months without an order.',
          ),
          (
            'rolling',
            'Per batch',
            'Each batch of points expires this many months after earning.',
          ),
        ])
          RadioRow(
            label: label,
            subtitle: help,
            selected: _p.expiryPolicy == policy,
            onTap: () => setState(() => _p = _p.copyWith(expiryPolicy: policy)),
          ),
        Prime29TextField(
          label: 'Months',
          controller: _months,
          keyboardType: TextInputType.number,
          inputFormatters: _digits,
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: s.s5),
        const SectionHeader(title: 'Redeeming'),
        Prime29TextField(
          label: 'Rewards per order',
          controller: _maxRewards,
          keyboardType: TextInputType.number,
          inputFormatters: _digits,
        ),
        ToggleRow(
          label: 'Rewards stack with promo codes',
          value: _p.stackWithPromos,
          onChanged: (v) =>
              setState(() => _p = _p.copyWith(stackWithPromos: v)),
        ),
        DropdownButtonFormField<String?>(
          initialValue: rewards.any((r) => r.id == _p.birthdayRewardId)
              ? _p.birthdayRewardId
              : null,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Birthday gift'),
          items: [
            const DropdownMenuItem(child: Text('No birthday gift')),
            for (final r in rewards)
              DropdownMenuItem(value: r.id, child: Text(r.name)),
          ],
          onChanged: (v) =>
              setState(() => _p = _p.copyWith(birthdayRewardId: () => v)),
        ),
        SizedBox(height: s.s5),
        const SectionHeader(
          title: 'Referrals',
          subtitle: "Paid after the friend's first completed order.",
        ),
        Prime29TextField(
          label: 'Points for the referrer',
          controller: _refA,
          keyboardType: TextInputType.number,
          inputFormatters: _digits,
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'Points for the friend',
          controller: _refB,
          keyboardType: TextInputType.number,
          inputFormatters: _digits,
        ),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: "Friend's minimum first order (optional)",
          controller: _refMin,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        SizedBox(height: s.s5),
        const SectionHeader(title: 'Reporting'),
        Prime29TextField(
          label: 'What one point costs you, in cents',
          helper: r'Used for the liability report. 0.1 = 1,000 points is $1.',
          controller: _value,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        ...footer('Save program', () {
          final d = _draft;
          unawaited(
            run(() => ref.read(loyaltyControllerProvider).saveProgram(d)),
          );
        }),
      ],
    );
  }
}

class TierEditor extends ConsumerStatefulWidget {
  const new({required this.programId, required this.initial, super.key});

  final String programId;
  final TierDraft initial;

  @override
  ConsumerState<TierEditor> createState() => _TierEditorState();
}

class _TierEditorState extends ConsumerState<TierEditor>
    with _Saving<TierEditor> {
  late final _name = TextEditingController(text: widget.initial.name);
  late final _threshold = TextEditingController(
    text: '${widget.initial.thresholdPoints}',
  );
  late final _mult = TextEditingController(
    text: '${widget.initial.multiplier}',
  );
  late final _benefits = TextEditingController(
    text: widget.initial.benefits.join('\n'),
  );

  @override
  void dispose() {
    for (final c in [_name, _threshold, _mult, _benefits]) {
      c.dispose();
    }
    super.dispose();
  }

  TierDraft get _draft => TierDraft(
    id: widget.initial.id,
    name: _name.text,
    thresholdPoints: _num(_threshold),
    multiplier: double.tryParse(_mult.text.trim()) ?? 1,
    benefits: [
      for (final b in _benefits.text.split('\n'))
        if (b.trim().isNotEmpty) b.trim(),
    ],
    position: widget.initial.position,
  );

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = ref.read(loyaltyControllerProvider);
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        Prime29TextField(label: 'Name', controller: _name, hint: 'Gold'),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'Points in 12 months to reach it',
          controller: _threshold,
          keyboardType: TextInputType.number,
          inputFormatters: _digits,
        ),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'Earn multiplier',
          helper: '1.25 = 25% more points on every order.',
          controller: _mult,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'Perks (one per line, shown to guests)',
          controller: _benefits,
          keyboardType: TextInputType.multiline,
        ),
        ...footer('Save tier', () {
          final d = _draft;
          unawaited(run(() => c.saveTier(widget.programId, d)));
        }),
        if (widget.initial.id case final id?) ...[
          SizedBox(height: s.s3),
          DestructiveButton(
            label: 'Delete tier',
            onPressed: () async {
              final ok = await confirmDelete(
                context,
                'Delete ${widget.initial.name}?',
                'Members in it move to the tier their points qualify for.',
              );
              if (ok) unawaited(run(() => c.deleteTier(id)));
            },
          ),
        ],
      ],
    );
  }
}

class RewardEditor extends ConsumerStatefulWidget {
  const new({
    required this.programId,
    required this.tiers,
    required this.initial,
    super.key,
  });

  final String programId;
  final List<TierDraft> tiers;
  final RewardDraft initial;

  @override
  ConsumerState<RewardEditor> createState() => _RewardEditorState();
}

class _RewardEditorState extends ConsumerState<RewardEditor>
    with _Saving<RewardEditor> {
  late RewardDraft _r = widget.initial;
  late final _name = TextEditingController(text: _r.name);
  late final _desc = TextEditingController(text: _r.description ?? '');
  late final _cost = TextEditingController(text: '${_r.pointsCost}');
  late final _value = TextEditingController(
    text: _r.type == 'amount_off' ? centsText(_r.value) : '${_r.value}',
  );
  late final _min = TextEditingController(
    text: _r.minSubtotalCents == 0 ? '' : centsText(_r.minSubtotalCents),
  );

  @override
  void dispose() {
    for (final c in [_name, _desc, _cost, _value, _min]) {
      c.dispose();
    }
    super.dispose();
  }

  RewardDraft get _draft => _r.copyWith(
    name: _name.text,
    description: () => _desc.text,
    pointsCost: _num(_cost),
    value: _r.type == 'amount_off'
        ? parsePriceCents(_value.text) ?? 0
        : int.tryParse(_value.text.trim().replaceAll('%', '')) ?? 0,
    minSubtotalCents: parsePriceCents(_min.text) ?? 0,
  );

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final items = ref.watch(loyaltyItemsProvider).value ?? const [];
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        Prime29TextField(label: 'Name', controller: _name, hint: r'$5 off'),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'Points cost',
          controller: _cost,
          keyboardType: TextInputType.number,
          inputFormatters: _digits,
        ),
        SizedBox(height: s.s4),
        Wrap(
          spacing: s.s2,
          children: [
            for (final (type, label) in rewardTypes)
              Prime29Chip(
                label: label,
                selected: _r.type == type,
                onSelected: (_) => setState(() => _r = _r.copyWith(type: type)),
              ),
          ],
        ),
        SizedBox(height: s.s3),
        if (_r.type == 'amount_off' || _r.type == 'percent_off')
          Prime29TextField(
            label: _r.type == 'amount_off' ? 'Dollars off' : 'Percent off',
            controller: _value,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        if (_r.type == 'free_item')
          DropdownButtonFormField<String?>(
            initialValue: items.any((i) => i.id == _r.itemId)
                ? _r.itemId
                : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Free item'),
            items: [
              for (final i in items)
                DropdownMenuItem(value: i.id, child: Text(i.name)),
            ],
            onChanged: (v) => setState(() => _r = _r.copyWith(itemId: () => v)),
          ),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'Minimum order (optional)',
          controller: _min,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        SizedBox(height: s.s3),
        Prime29TextField(label: 'Description (optional)', controller: _desc),
        SizedBox(height: s.s3),
        DropdownButtonFormField<String?>(
          initialValue: widget.tiers.any((t) => t.id == _r.tierId)
              ? _r.tierId
              : null,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Only for tier'),
          items: [
            const DropdownMenuItem(child: Text('Everyone')),
            for (final t in widget.tiers)
              DropdownMenuItem(value: t.id, child: Text('${t.name} and up')),
          ],
          onChanged: (v) => setState(() => _r = _r.copyWith(tierId: () => v)),
        ),
        ToggleRow(
          label: 'Show to customers',
          help: 'Hide instead of deleting: points already saved are kept.',
          value: _r.active,
          onChanged: (v) => setState(() => _r = _r.copyWith(active: v)),
        ),
        ...footer('Save reward', () {
          final d = _draft;
          unawaited(
            run(
              () => ref
                  .read(loyaltyControllerProvider)
                  .saveReward(widget.programId, d),
            ),
          );
        }),
      ],
    );
  }
}

class EventEditor extends ConsumerStatefulWidget {
  const new({required this.programId, required this.initial, super.key});

  final String programId;
  final BonusEventDraft initial;

  @override
  ConsumerState<EventEditor> createState() => _EventEditorState();
}

class _EventEditorState extends ConsumerState<EventEditor>
    with _Saving<EventEditor> {
  late BonusEventDraft _e = widget.initial;
  late final _name = TextEditingController(text: _e.name);
  late final _mult = TextEditingController(text: '${_e.multiplier}');
  late final _points = TextEditingController(text: '${_e.points}');

  @override
  void dispose() {
    for (final c in [_name, _mult, _points]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick({required bool start}) async {
    final now = ref.read(clockProvider)();
    final current = start ? _e.startsAt : _e.endsAt;
    final day = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 366)),
    );
    if (day == null) return;
    final at = start
        ? DateTime(day.year, day.month, day.day)
        : DateTime(day.year, day.month, day.day, 23, 59);
    setState(
      () => _e = start ? _e.copyWith(startsAt: at) : _e.copyWith(endsAt: at),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final now = ref.watch(clockProvider)();
    final items = ref.watch(loyaltyItemsProvider).value ?? const [];
    final c = ref.read(loyaltyControllerProvider);
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        Prime29TextField(label: 'Name', controller: _name),
        SizedBox(height: s.s3),
        for (final (kind, label) in const [
          ('multiplier', 'Multiply points on every order'),
          ('item', 'Bonus points on one item'),
        ])
          RadioRow(
            label: label,
            selected: _e.kind == kind,
            onTap: () => setState(() => _e = _e.copyWith(kind: kind)),
          ),
        if (_e.kind == 'multiplier')
          Prime29TextField(
            label: 'Multiplier',
            helper: '2 = double points.',
            controller: _mult,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          )
        else ...[
          DropdownButtonFormField<String?>(
            initialValue: items.any((i) => i.id == _e.itemId)
                ? _e.itemId
                : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Item'),
            items: [
              for (final i in items)
                DropdownMenuItem(value: i.id, child: Text(i.name)),
            ],
            onChanged: (v) => setState(() => _e = _e.copyWith(itemId: () => v)),
          ),
          SizedBox(height: s.s3),
          Prime29TextField(
            label: 'Bonus points per item',
            controller: _points,
            keyboardType: TextInputType.number,
            inputFormatters: _digits,
          ),
        ],
        SizedBox(height: s.s3),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Starts'),
          trailing: Text(UsFormat.day(_e.startsAt, now: now)),
          onTap: () => unawaited(_pick(start: true)),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Ends'),
          trailing: Text(UsFormat.day(_e.endsAt, now: now)),
          onTap: () => unawaited(_pick(start: false)),
        ),
        ToggleRow(
          label: 'On',
          value: _e.active,
          onChanged: (v) => setState(() => _e = _e.copyWith(active: v)),
        ),
        ...footer('Save event', () {
          final d = _e.copyWith(
            name: _name.text,
            multiplier: double.tryParse(_mult.text.trim()) ?? 1,
            points: _num(_points),
          );
          unawaited(run(() => c.saveEvent(widget.programId, d)));
        }),
        if (widget.initial.id case final id?) ...[
          SizedBox(height: s.s3),
          DestructiveButton(
            label: 'Delete event',
            onPressed: () => unawaited(run(() => c.deleteEvent(id))),
          ),
        ],
      ],
    );
  }
}
