import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/integrations/application/toast_controller.dart';
import 'package:merchant/features/menu/presentation/section_editors.dart';
import 'package:merchant/features/settings/presentation/settings_pages.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Human label for a link status.
String toastStatusLabel(String status) => switch (status) {
  'draft' || 'mapping' => 'Setting up',
  'testing' => 'Testing',
  'live' => 'Live',
  'paused' => 'Paused',
  'error' => 'Needs attention',
  _ => 'Not linked',
};

/// Integrations → Toast (docs/TOAST_INTEGRATION.md §8).
class ToastSettings extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    return switch (ref.watch(toastHealthProvider)) {
      AsyncData(value: final h) => RefreshIndicator.adaptive(
        onRefresh: () => ref.refresh(toastHealthProvider.future),
        child: ListView(
          padding: EdgeInsets.all(s.s5),
          children: [
            if (h == null || !h.linked)
              const _LinkForm()
            else
              _Linked(health: h),
          ],
        ),
      ),
      AsyncError(:final error) => Padding(
        padding: EdgeInsets.all(s.s5),
        child: EmptyState(
          title: "Couldn't load Toast",
          message: error is AppFailure
              ? error.message
              : 'Check your connection and try again.',
          icon: Prime29Icons.warning,
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(toastHealthProvider),
        ),
      ),
      _ => const Center(child: CircularProgressIndicator.adaptive()),
    };
  }
}

class _LinkForm extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_LinkForm> createState() => _LinkFormState();
}

class _LinkFormState extends ConsumerState<_LinkForm> {
  final _guid = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _guid.dispose();
    super.dispose();
  }

  Future<void> _link() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref.read(toastControllerProvider).link(_guid.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final owner = ref.watch(effectiveRoleProvider) == MemberRole.owner;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const InfoBanner(
          title: 'Send app orders straight to Toast',
          message:
              'Once linked, every paid order prints in your kitchen and shows '
              'in Toast reports. Your menu, prices and stock come from Toast.',
        ),
        SizedBox(height: s.s4),
        const SectionHeader(
          title: 'Link this store',
          subtitle:
              'First enable the Prime29 integration in Toast Web → '
              'Integrations. Then paste the restaurant GUID here.',
        ),
        Prime29TextField(
          label: 'Toast restaurant GUID',
          controller: _guid,
          hint: '8f0e…-…',
          error: _error,
          enabled: owner && !_busy,
          onSubmitted: (_) => unawaited(_link()),
        ),
        SizedBox(height: s.s4),
        PrimaryButton(
          label: owner ? 'Link to Toast' : 'Only an owner can link Toast',
          loading: _busy,
          onPressed: owner && !_busy ? () => unawaited(_link()) : null,
        ),
      ],
    );
  }
}

class _Linked extends ConsumerStatefulWidget {
  const new({required this.health});

  final ToastHealth health;

  @override
  ConsumerState<_Linked> createState() => _LinkedState();
}

class _LinkedState extends ConsumerState<_Linked> {
  bool _syncing = false;

  void _say(String message) => showPrime29Snackbar(context, message);

  Future<void> _sync() async {
    setState(() => _syncing = true);
    final r = await ref.read(toastControllerProvider).syncMenu();
    if (!mounted) return;
    setState(() => _syncing = false);
    _say(r.error ?? r.summary!);
  }

  Future<void> _status(String status, {String? kitchen}) async {
    final error = await ref
        .read(toastControllerProvider)
        .setStatus(status, kitchenSource: kitchen);
    if (mounted && error != null) _say(error);
  }

  Future<void> _unlink() async {
    final ok = await confirmDelete(
      context,
      'Unlink Toast?',
      'New orders will stop going to Toast. Menu items stay, '
          'and you can edit them here again.',
    );
    if (!ok) return;
    final error = await ref.read(toastControllerProvider).unlink();
    if (mounted && error != null) _say(error);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final h = widget.health;
    final now = ref.watch(clockProvider)();
    final owner = ref.watch(effectiveRoleProvider) == MemberRole.owner;
    String when(String key) => switch (h.at(key)) {
      final t? => UsFormat.dayTime(t, now: now),
      null => 'Never',
    };
    final dead = h.issues.where((i) => i.dead).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            PosSyncBadge(
              ok: h.status == 'live' && h.issues.isEmpty,
              label: 'Toast · ${toastStatusLabel(h.status)}',
            ),
          ],
        ),
        SizedBox(height: s.s4),
        if (dead > 0) ...[
          InfoBanner(
            tone: Tone.error,
            title: '$dead order${dead == 1 ? '' : 's'} not in Toast',
            message:
                'We stopped retrying. Retry below, or ring them into Toast '
                'by hand and mark them entered.',
          ),
          SizedBox(height: s.s4),
        ],
        if (h.lastError case final e?) ...[
          InfoBanner(tone: Tone.warning, title: 'Last Toast error', message: e),
          SizedBox(height: s.s4),
        ],
        Wrap(
          spacing: s.s3,
          runSpacing: s.s3,
          children: [
            MetricTile(label: 'Items from Toast', value: '${h.mappedItems}'),
            MetricTile(label: 'Orders waiting', value: '${h.pendingJobs}'),
            MetricTile(label: 'Need attention', value: '${h.issues.length}'),
          ],
        ),
        SizedBox(height: s.s4),
        const SectionHeader(title: 'Sync'),
        _Fact('Menu synced', when('menu_last_synced_at')),
        _Fact('Stock synced', when('stock_last_synced_at')),
        _Fact('Last order sent', when('last_order_synced_at')),
        _Fact('Last update from Toast', when('last_webhook_at')),
        SizedBox(height: s.s3),
        SecondaryButton(
          label: _syncing ? 'Syncing…' : 'Sync menu now',
          icon: Prime29Icons.menu,
          onPressed: _syncing ? null : () => unawaited(_sync()),
        ),
        if (h.issues.isNotEmpty) ...[
          SizedBox(height: s.s5),
          const SectionHeader(
            title: 'Orders that need attention',
            subtitle: 'Paid orders that have not reached Toast yet.',
          ),
          for (final issue in h.issues) _IssueRow(issue: issue, now: now),
        ],
        SizedBox(height: s.s5),
        SectionHeader(
          title: 'Setup',
          actionLabel: owner ? 'Edit mapping' : null,
          onAction: owner
              ? () => unawaited(
                  SettingsPage.push(
                    context,
                    'Toast mapping',
                    ToastMappingEditor(link: h.link!),
                  ),
                )
              : null,
        ),
        for (final (status, label, help) in const [
          (
            'testing',
            'Testing',
            'Orders go to Toast; check them, then go live.',
          ),
          ('live', 'Live', 'Every paid order goes to Toast.'),
          ('paused', 'Paused', 'Orders stay in Prime29 only.'),
        ])
          RadioRow(
            label: label,
            subtitle: help,
            selected: h.status == status,
            enabled: owner,
            onTap: () => unawaited(_status(status)),
          ),
        SizedBox(height: s.s4),
        const SectionHeader(
          title: 'Kitchen runs on',
          subtitle: 'Where staff move orders to Preparing and Ready.',
        ),
        for (final (source, label, help) in const [
          (
            'prime29',
            'Prime29 board',
            'Toast gets tickets; staff use this board.',
          ),
          (
            'toast',
            'Toast KDS',
            'Status follows Toast; the board is view-only.',
          ),
        ])
          RadioRow(
            label: label,
            subtitle: help,
            selected: h.kitchenSource == source,
            enabled: owner,
            onTap: () => unawaited(_status(h.status, kitchen: source)),
          ),
        if (owner) ...[
          SizedBox(height: s.s6),
          DestructiveButton(
            label: 'Unlink Toast',
            onPressed: () => unawaited(_unlink()),
          ),
        ],
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const new(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: context.space.s1),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, style: context.text.bodyS),
      ],
    ),
  );
}

String _kindLabel(String kind) =>
    kind == 'void_order' ? 'Cancel in Toast' : 'Send to Toast';

class _IssueRow extends ConsumerStatefulWidget {
  const new({required this.issue, required this.now});

  final PosJobIssue issue;
  final DateTime now;

  @override
  ConsumerState<_IssueRow> createState() => _IssueRowState();
}

class _IssueRowState extends ConsumerState<_IssueRow> {
  bool _busy = false;

  Future<void> _do(Future<String?> Function(ToastController c) action) async {
    setState(() => _busy = true);
    final error = await action(ref.read(toastControllerProvider));
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) showPrime29Snackbar(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final i = widget.issue;
    return Padding(
      padding: EdgeInsets.only(bottom: s.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${i.shortCode} · ${_kindLabel(i.kind)}',
                  style: context.text.titleS,
                ),
              ),
              Prime29Tag(
                label: i.dead ? 'Stopped' : 'Retrying (${i.attempts})',
                tone: i.dead ? Tone.error : Tone.warning,
              ),
            ],
          ),
          if (i.error case final e?)
            Text(e, style: context.text.bodyS, maxLines: 3),
          if (i.at case final t?)
            Text(
              UsFormat.dayTime(t, now: widget.now),
              style: context.text.bodyS,
            ),
          SizedBox(height: s.s2),
          Wrap(
            spacing: s.s3,
            children: [
              QuietButton(
                label: 'Retry now',
                onPressed: _busy
                    ? null
                    : () => unawaited(_do((c) => c.retry(i.orderId))),
              ),
              if (i.kind == 'create_order')
                QuietButton(
                  label: 'Mark entered in Toast',
                  onPressed: _busy
                      ? null
                      : () => unawaited(_do((c) => c.markManual(i.orderId))),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Maps Toast dining options, payment type, discounts and charges.
class ToastMappingEditor extends ConsumerStatefulWidget {
  const new({required this.link, super.key});

  final Map<String, dynamic> link;

  @override
  ConsumerState<ToastMappingEditor> createState() => _MappingState();
}

class _MappingState extends ConsumerState<ToastMappingEditor> {
  late final Map<String, String?> _values = {
    for (final (key, _, _) in toastMappingFields)
      key: widget.link[key] as String?,
  };
  Result<ToastConfig>? _config;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final c = await ref.read(toastControllerProvider).config();
    if (mounted) setState(() => _config = c);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final error = await ref.read(toastControllerProvider).saveMapping(_values);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      showPrime29Snackbar(context, error);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return switch (_config) {
      null => const Center(child: CircularProgressIndicator.adaptive()),
      Err(:final failure) => Padding(
        padding: EdgeInsets.all(s.s5),
        child: EmptyState(
          title: "Couldn't reach Toast",
          message: failure.message,
          icon: Prime29Icons.warning,
          actionLabel: 'Try again',
          onAction: () {
            setState(() => _config = null);
            unawaited(_load());
          },
        ),
      ),
      Ok(value: final config) => ListView(
        padding: EdgeInsets.all(s.s5),
        children: [
          const InfoBanner(
            message:
                'Create a "Prime29 App" payment type, two open discounts and '
                'open service charges in Toast Web first, then pick them here.',
          ),
          SizedBox(height: s.s4),
          for (final (key, label, list) in toastMappingFields) ...[
            DropdownButtonFormField<String?>(
              initialValue:
                  optionsFor(config, list).any((o) => o.guid == _values[key])
                  ? _values[key]
                  : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: label),
              items: [
                const DropdownMenuItem(child: Text('Not set')),
                for (final o in optionsFor(config, list))
                  DropdownMenuItem(value: o.guid, child: Text(o.name)),
              ],
              onChanged: (v) => setState(() => _values[key] = v),
            ),
            SizedBox(height: s.s3),
          ],
          SizedBox(height: s.s3),
          PrimaryButton(
            label: 'Save mapping',
            loading: _saving,
            onPressed: _saving ? null : () => unawaited(_save()),
          ),
        ],
      ),
    };
  }
}
