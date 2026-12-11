import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/export.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/reports/application/ops_providers.dart';
import 'package:merchant/features/reports/domain/ops_text.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

String roleLabel(MemberRole r) => switch (r) {
  MemberRole.owner => 'Owner',
  MemberRole.manager => 'Manager',
  MemberRole.staff => 'Staff',
};

/// Staff management (PRD §5.11): invite, role & locations, PIN, deactivate.
class TeamPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final role = ref.watch(effectiveRoleProvider);
    final now = ref.watch(clockProvider)();
    final invites = ref.watch(invitesProvider).value ?? const [];
    final ctl = ref.read(opsControllerProvider);
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        PrimaryButton(
          label: 'Invite someone',
          onPressed: () => unawaited(
            showPrime29Sheet<void>(
              context,
              builder: (_) =>
                  _InviteSheet(canInviteManagers: role == MemberRole.owner),
            ),
          ),
        ),
        if (invites.isNotEmpty) ...[
          SizedBox(height: s.s4),
          const SectionHeader(
            title: 'Waiting to join',
            subtitle: 'They join when they sign in with this email.',
          ),
          for (final i in invites)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Prime29Icons.bell),
              title: Text(i.email),
              subtitle: Text(
                '${roleLabel(i.role)} · expires '
                '${UsFormat.day(i.expiresAt, now: now)}',
              ),
              trailing: QuietButton(
                label: 'Cancel',
                onPressed: () => unawaited(ctl.revokeInvite(i.id)),
              ),
            ),
        ],
        SizedBox(height: s.s4),
        const SectionHeader(title: 'Team'),
        asyncBody(
          context,
          ref.watch(staffProvider),
          onRetry: () => ref.invalidate(staffProvider),
          data: (list) => Column(
            children: [
              for (final m in list)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Prime29Icons.account),
                  title: Text(m.label),
                  subtitle: Text(
                    [
                      roleLabel(m.role),
                      if (m.locationIds?.length == 1)
                        '1 location'
                      else if (m.locationIds != null)
                        '${m.locationIds!.length} locations',
                      if (m.hasPin) 'PIN set' else 'no PIN',
                    ].join(' · '),
                  ),
                  trailing: m.active
                      ? const Icon(Prime29Icons.chevronRight)
                      : const Prime29Tag(label: 'Inactive'),
                  onTap: () => unawaited(
                    showPrime29Sheet<void>(
                      context,
                      builder: (_) => _MemberSheet(member: m, myRole: role),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LocationPicker extends ConsumerWidget {
  const new({required this.selected, required this.onChanged});

  /// null = all locations.
  final Set<String>? selected;
  final ValueChanged<Set<String>?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locations = ref.watch(restaurantLocationsProvider).value ?? const [];
    if (locations.length < 2) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ToggleRow(
          label: 'All locations',
          value: selected == null,
          onChanged: (all) => onChanged(all ? null : {locations.first.id}),
        ),
        if (selected != null)
          Wrap(
            spacing: context.space.s2,
            runSpacing: context.space.s2,
            children: [
              for (final l in locations)
                Prime29Chip(
                  label: l.name,
                  selected: selected!.contains(l.id),
                  onSelected: (on) {
                    final next = {...selected!};
                    on ? next.add(l.id) : next.remove(l.id);
                    if (next.isNotEmpty) onChanged(next);
                  },
                ),
            ],
          ),
      ],
    );
  }
}

class _InviteSheet extends ConsumerStatefulWidget {
  const new({required this.canInviteManagers});

  final bool canInviteManagers;

  @override
  ConsumerState<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends ConsumerState<_InviteSheet> {
  final _email = TextEditingController();
  MemberRole _role = MemberRole.staff;
  Set<String>? _locations;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref
        .read(opsControllerProvider)
        .invite(_email.text, _role, _locations?.toList());
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      Navigator.of(context).pop();
      showPrime29Snackbar(context, 'Invite sent to ${_email.text.trim()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return SingleChildScrollView(
      padding: EdgeInsets.all(s.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Invite to your team', style: context.text.titleL),
          SizedBox(height: s.s3),
          Prime29TextField(
            label: 'Email',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            error: _error,
          ),
          SizedBox(height: s.s3),
          for (final r in [
            MemberRole.staff,
            if (widget.canInviteManagers) ...[
              MemberRole.manager,
              MemberRole.owner,
            ],
          ])
            RadioRow(
              label: roleLabel(r),
              subtitle: switch (r) {
                MemberRole.staff => 'Runs the order board and 86es items.',
                MemberRole.manager => 'Plus menu, refunds, customers, reports.',
                MemberRole.owner => 'Everything, including payouts and team.',
              },
              selected: _role == r,
              onTap: () => setState(() => _role = r),
            ),
          _LocationPicker(
            selected: _locations,
            onChanged: (v) => setState(() => _locations = v),
          ),
          SizedBox(height: s.s4),
          PrimaryButton(
            label: 'Send invite',
            loading: _busy,
            onPressed: _busy ? null : () => unawaited(_send()),
          ),
        ],
      ),
    );
  }
}

class _MemberSheet extends ConsumerStatefulWidget {
  const new({required this.member, required this.myRole});

  final StaffMember member;
  final MemberRole myRole;

  @override
  ConsumerState<_MemberSheet> createState() => _MemberSheetState();
}

class _MemberSheetState extends ConsumerState<_MemberSheet> {
  late MemberRole _role = widget.member.role;
  late bool _active = widget.member.active;
  late Set<String>? _locations = widget.member.locationIds?.toSet();
  final _pin = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() body, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await body();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      Navigator.of(context).pop();
      showPrime29Snackbar(context, done);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final m = widget.member;
    final owner = widget.myRole == MemberRole.owner;
    final canPin = owner || m.role == MemberRole.staff;
    final ctl = ref.read(opsControllerProvider);
    return SingleChildScrollView(
      padding: EdgeInsets.all(s.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(m.label, style: context.text.titleL),
          if (m.email case final e?) Text(e, style: context.text.bodyS),
          if (_error case final e?) ...[
            SizedBox(height: s.s3),
            InfoBanner(tone: Tone.error, message: e),
          ],
          if (owner) ...[
            SizedBox(height: s.s4),
            for (final r in MemberRole.values.reversed)
              RadioRow(
                label: roleLabel(r),
                selected: _role == r,
                onTap: () => setState(() => _role = r),
              ),
            _LocationPicker(
              selected: _locations,
              onChanged: (v) => setState(() => _locations = v),
            ),
            ToggleRow(
              label: 'Active',
              help: 'Turn off when someone leaves. Their history stays.',
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            PrimaryButton(
              label: 'Save',
              loading: _busy,
              onPressed: _busy
                  ? null
                  : () => unawaited(
                      _run(
                        () => ctl.updateMember(
                          m,
                          role: _role,
                          active: _active,
                          locationIds: _locations?.toList(),
                        ),
                        'Saved',
                      ),
                    ),
            ),
          ],
          if (canPin) ...[
            SizedBox(height: s.s5),
            const SectionHeader(
              title: 'PIN',
              subtitle: 'Used to switch users on a shared tablet.',
            ),
            Prime29TextField(
              label: '4-digit PIN',
              controller: _pin,
              keyboardType: TextInputType.number,
              obscureText: true,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
            ),
            SizedBox(height: s.s2),
            SecondaryButton(
              label: m.hasPin ? 'Change PIN' : 'Set PIN',
              onPressed: _busy
                  ? null
                  : () => unawaited(
                      _run(
                        () => ctl.setPin(m.memberId, _pin.text),
                        'PIN saved',
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Audit log of sensitive actions (refunds, prices, points, team).
class ActivityLogPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ActivityLogPage> createState() => _ActivityLogPageState();
}

class _ActivityLogPageState extends ConsumerState<ActivityLogPage> {
  String? _prefix;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final now = ref.watch(clockProvider)();
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        Wrap(
          spacing: s.s2,
          runSpacing: s.s2,
          children: [
            for (final (label, prefix) in auditFilters)
              Prime29Chip(
                label: label,
                selected: _prefix == prefix,
                onSelected: (_) => setState(() => _prefix = prefix),
              ),
          ],
        ),
        SizedBox(height: s.s3),
        asyncBody(
          context,
          ref.watch(auditProvider(_prefix)),
          onRetry: () => ref.invalidate(auditProvider),
          data: (list) => list.isEmpty
              ? const EmptyState(
                  title: 'Nothing yet',
                  message:
                      'Refunds, price changes, point adjustments and '
                      'team changes show up here.',
                  icon: Prime29Icons.note,
                )
              : Column(
                  children: [
                    for (final e in list)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(auditLine(e)),
                        subtitle: Text(
                          '${e.actorName} · '
                          '${UsFormat.dayTime(e.createdAt, now: now)}',
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
