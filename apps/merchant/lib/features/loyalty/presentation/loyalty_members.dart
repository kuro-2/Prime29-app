import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/loyalty/application/loyalty_controller.dart';
import 'package:merchant/features/loyalty/domain/loyalty_drafts.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Look up members, adjust points (Manager+, with a reason), clear flags.
class LoyaltyMembersPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<LoyaltyMembersPage> createState() => _MembersState();
}

class _MembersState extends ConsumerState<LoyaltyMembersPage> {
  final _search = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _changed(String v) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => setState(() => _query = v.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final now = ref.watch(clockProvider)();
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        Prime29TextField(
          label: 'Search by name, email, phone or code',
          controller: _search,
          onChanged: _changed,
        ),
        SizedBox(height: s.s4),
        switch (ref.watch(membersProvider(_query))) {
          AsyncData(value: final list) when list.isEmpty => EmptyState(
            title: _query.isEmpty ? 'No members yet' : 'No one matches',
            message: _query.isEmpty
                ? 'Guests join automatically with their first order.'
                : 'Try their email or the phone number on their account.',
            icon: Prime29Icons.customers,
          ),
          AsyncData(value: final list) => Column(
            children: [
              for (final m in list)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(m.label),
                  subtitle: Text(
                    [
                      '${groupDigits(m.available)} pts',
                      if (m.pending > 0) '${groupDigits(m.pending)} pending',
                      ?m.tier,
                      if (m.lastActivityAt case final t?)
                        'last order ${UsFormat.day(t, now: now)}',
                    ].join(' · '),
                  ),
                  trailing: m.flaggedAt != null
                      ? const Prime29Tag(label: 'Paused', tone: Tone.warning)
                      : const Icon(Prime29Icons.chevronRight),
                  onTap: () => unawaited(
                    showPrime29Sheet<void>(
                      context,
                      builder: (_) => _MemberSheet(member: m),
                    ),
                  ),
                ),
            ],
          ),
          AsyncError(:final error) => InfoBanner(
            tone: Tone.error,
            message: error is AppFailure
                ? error.message
                : "Couldn't load members.",
          ),
          _ => const Center(child: CircularProgressIndicator.adaptive()),
        },
      ],
    );
  }
}

class _MemberSheet extends ConsumerStatefulWidget {
  const new({required this.member});

  final LoyaltyMember member;

  @override
  ConsumerState<_MemberSheet> createState() => _MemberSheetState();
}

class _MemberSheetState extends ConsumerState<_MemberSheet> {
  final _points = TextEditingController();
  final _reason = TextEditingController();
  bool _remove = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _points.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final n = int.tryParse(_points.text.trim()) ?? 0;
    if (n <= 0) {
      setState(() => _error = 'Enter how many points.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref
        .read(loyaltyControllerProvider)
        .adjust(widget.member.accountId, _remove ? -n : n, _reason.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      Navigator.of(context).pop();
      showPrime29Snackbar(
        context,
        '${_remove ? 'Removed' : 'Added'} ${groupDigits(n)} points',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final m = widget.member;
    return Padding(
      padding: EdgeInsets.all(s.s5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(m.label, style: context.text.titleL),
          Text(
            ['${groupDigits(m.available)} points', ?m.tier].join(' · '),
            style: context.text.bodyS,
          ),
          if (m.flaggedAt != null) ...[
            SizedBox(height: s.s3),
            InfoBanner(
              tone: Tone.warning,
              title: 'Rewards paused',
              message: m.flagReason ?? 'Unusual activity.',
              actionLabel: 'Resume rewards',
              onAction: () async {
                final error = await ref
                    .read(loyaltyControllerProvider)
                    .clearFlag(m.accountId);
                if (context.mounted) {
                  Navigator.of(context).pop();
                  showPrime29Snackbar(context, error ?? 'Rewards resumed');
                }
              },
            ),
          ],
          SizedBox(height: s.s4),
          Wrap(
            spacing: s.s2,
            children: [
              Prime29Chip(
                label: 'Add points',
                selected: !_remove,
                onSelected: (_) => setState(() => _remove = false),
              ),
              Prime29Chip(
                label: 'Remove points',
                selected: _remove,
                onSelected: (_) => setState(() => _remove = true),
              ),
            ],
          ),
          SizedBox(height: s.s3),
          Prime29TextField(
            label: 'Points',
            controller: _points,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          SizedBox(height: s.s3),
          Prime29TextField(
            label: 'Reason (your team sees this)',
            controller: _reason,
            hint: 'Order arrived cold',
            error: _error,
          ),
          SizedBox(height: s.s4),
          PrimaryButton(
            label: 'Save',
            loading: _busy,
            onPressed: _busy ? null : () => unawaited(_save()),
          ),
        ],
      ),
    );
  }
}
