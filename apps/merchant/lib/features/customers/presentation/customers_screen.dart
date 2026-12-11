import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/export.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/reports/application/ops_providers.dart';
import 'package:merchant/features/reports/domain/ops_text.dart';
import 'package:merchant/features/reports/presentation/reports_screen.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Customers (CRM-lite, PRD §5.8): list + detail, two panes on tablets.
class CustomersScreen extends ConsumerStatefulWidget {
  const new({super.key});

  static const twoPaneBreakpoint = 900.0;

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final _search = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final (csv, error) = await ref
        .read(opsControllerProvider)
        .exportCustomers();
    if (!mounted) return;
    if (csv == null) {
      showPrime29Snackbar(context, error ?? "We couldn't export customers.");
      return;
    }
    await saveCsv(context, 'customers.csv', csv);
  }

  @override
  Widget build(BuildContext context) {
    if (!canManage(ref.watch(effectiveRoleProvider))) {
      return const ManagersOnly();
    }
    final s = context.space;
    final wide =
        MediaQuery.sizeOf(context).width >= CustomersScreen.twoPaneBreakpoint;
    final selected = ref.watch(selectedCustomerProvider);
    final now = ref.watch(clockProvider)();

    final list = Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(s.s4, s.s4, s.s4, s.s2),
          child: Row(
            children: [
              Expanded(
                child: SearchField(
                  hint: 'Name, email or phone',
                  controller: _search,
                  onChanged: (v) {
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 350),
                      () => setState(() => _query = v.trim()),
                    );
                  },
                ),
              ),
              SizedBox(width: s.s2),
              Prime29IconButton(
                icon: Prime29Icons.share,
                semanticLabel: 'Export customers as CSV',
                onPressed: () => unawaited(_export()),
              ),
            ],
          ),
        ),
        Expanded(
          child: asyncBody(
            context,
            ref.watch(customersProvider(_query)),
            onRetry: () => ref.invalidate(customersProvider),
            data: (rows) => rows.isEmpty
                ? EmptyState(
                    title: _query.isEmpty
                        ? 'No customers yet'
                        : 'No one matches',
                    message: _query.isEmpty
                        ? 'Guests show up here after their first order.'
                        : 'Try their email or phone number.',
                    icon: Prime29Icons.customers,
                  )
                : ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, i) {
                      final c = rows[i];
                      return ListTile(
                        selected: wide && c.userId == selected,
                        title: Text(c.label),
                        subtitle: Text(
                          [
                            if (c.ordersCount == 1)
                              '1 order'
                            else
                              '${c.ordersCount} orders',
                            Money(c.lifetimeCents).format(),
                            if (c.lastOrderAt case final t?)
                              'last ${UsFormat.day(t, now: now)}',
                          ].join(' · '),
                        ),
                        trailing: c.member
                            ? Prime29Tag(
                                label: c.tier ?? '${grouped(c.points)} pts',
                                tone: Tone.rewards,
                              )
                            : null,
                        onTap: () {
                          ref
                              .read(selectedCustomerProvider.notifier)
                              .select(c.userId);
                          if (!wide) {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => Scaffold(
                                  appBar: AppBar(title: Text(c.label)),
                                  body: CustomerDetailView(userId: c.userId),
                                ),
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
          ),
        ),
      ],
    );

    if (!wide) return list;
    return Row(
      children: [
        SizedBox(width: 380, child: list),
        VerticalDivider(width: 1, color: context.tokens.line),
        Expanded(
          child: selected == null
              ? const EmptyState(
                  title: 'Pick a customer',
                  message: 'See their orders, points, notes and requests.',
                  icon: Prime29Icons.customers,
                )
              : CustomerDetailView(key: ValueKey(selected), userId: selected),
        ),
      ],
    );
  }
}

class CustomerDetailView extends ConsumerWidget {
  const new({required this.userId, super.key});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final now = ref.watch(clockProvider)();
    return asyncBody(
      context,
      ref.watch(customerDetailProvider(userId)),
      onRetry: () => ref.invalidate(customerDetailProvider(userId)),
      data: (c) {
        final good = c.orders.where(
          (o) => !const [
            'rejected',
            'cancelled',
            'cancelled_by_store',
            'refunded',
          ].contains(o.status),
        );
        final spend = good.fold<int>(
          0,
          (t, o) => t + o.totalCents - o.refundedCents,
        );
        return ListView(
          padding: EdgeInsets.all(s.s5),
          children: [
            Text(c.label, style: context.text.displayS),
            SizedBox(height: s.s1),
            Text(
              [?c.email, ?c.phone].join(' · '),
              style: context.text.bodyS.copyWith(
                color: context.tokens.inkMuted,
              ),
            ),
            SizedBox(height: s.s2),
            Wrap(
              spacing: s.s2,
              runSpacing: s.s2,
              children: [
                if (c.customerSince case final t?)
                  Prime29Tag(label: 'Since ${UsFormat.day(t, now: now)}'),
                if (c.marketingEmail)
                  const Prime29Tag(
                    label: 'Email offers OK',
                    tone: Tone.success,
                  ),
                if (c.marketingSms)
                  const Prime29Tag(label: 'Text offers OK', tone: Tone.success),
                if (c.flaggedAt != null)
                  const Prime29Tag(label: 'Rewards paused', tone: Tone.warning),
              ],
            ),
            SizedBox(height: s.s4),
            Wrap(
              spacing: s.s3,
              runSpacing: s.s3,
              children: [
                MetricTile(label: 'Orders', value: grouped(good.length)),
                MetricTile(label: 'Spent', value: Money(spend).format()),
                if (c.accountId != null)
                  MetricTile(
                    label: c.tier ?? 'Points',
                    value: '${grouped(c.points)} pts',
                  ),
              ],
            ),
            if (c.accountId case final account?) ...[
              SizedBox(height: s.s3),
              SecondaryButton(
                label: 'Add or remove points',
                onPressed: () => unawaited(
                  showPrime29Sheet<void>(
                    context,
                    builder: (_) =>
                        _AdjustSheet(userId: c.userId, accountId: account),
                  ),
                ),
              ),
            ],
            SizedBox(height: s.s5),
            _Notes(detail: c),
            if (c.tickets.isNotEmpty) ...[
              SizedBox(height: s.s4),
              const SectionHeader(title: 'Support requests'),
              for (final t in c.tickets)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(t.typeLabel),
                  subtitle: Text(t.message, maxLines: 2),
                  trailing: Prime29Tag(
                    label: t.status == TicketStatus.open ? 'Open' : 'Resolved',
                    tone: t.status == TicketStatus.open
                        ? Tone.warning
                        : Tone.success,
                  ),
                ),
            ],
            SizedBox(height: s.s4),
            const SectionHeader(title: 'Orders'),
            if (c.orders.isEmpty) Text('No orders.', style: context.text.bodyS),
            for (final o in c.orders)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '#${o.shortCode} · ${Money(o.totalCents).format()}',
                ),
                subtitle: Text(
                  '${UsFormat.dayTime(o.createdAt, now: now)} · '
                  '${o.mode} · ${o.status.replaceAll('_', ' ')}'
                  '${o.refundedCents > 0 ? ' · refunded ' : ''}'
                  '${o.refundedCents > 0 ? centsLabel(o.refundedCents) : ''}',
                ),
              ),
            if (c.ledger.any((l) => l.visible)) ...[
              SizedBox(height: s.s4),
              const SectionHeader(title: 'Points history'),
              for (final l in c.ledger.where((l) => l.visible))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.reason ?? l.type.replaceAll('_', ' ')),
                  subtitle: Text(UsFormat.day(l.createdAt, now: now)),
                  trailing: Text(
                    '${l.points >= 0 ? '+' : ''}${grouped(l.points)}',
                    style: context.text.label,
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _Notes extends ConsumerStatefulWidget {
  const new({required this.detail});

  final CustomerDetail detail;

  @override
  ConsumerState<_Notes> createState() => _NotesState();
}

class _NotesState extends ConsumerState<_Notes> {
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    setState(() => _busy = true);
    final error = await ref
        .read(opsControllerProvider)
        .addNote(widget.detail.userId, _note.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      showPrime29Snackbar(context, error);
    } else {
      _note.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final now = ref.watch(clockProvider)();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: 'Notes',
          subtitle: 'Only your team sees these.',
        ),
        Row(
          children: [
            Expanded(
              child: Prime29TextField(
                label: 'Add a note',
                controller: _note,
                hint: 'Allergic to sesame',
              ),
            ),
            SizedBox(width: s.s2),
            QuietButton(
              label: 'Add',
              onPressed: _busy ? null : () => unawaited(_add()),
            ),
          ],
        ),
        for (final n in widget.detail.notes)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(n.note),
            subtitle: Text(
              '${n.author ?? 'Team'} · ${UsFormat.day(n.createdAt, now: now)}',
            ),
            trailing: Prime29IconButton(
              icon: Prime29Icons.close,
              semanticLabel: 'Delete note',
              onPressed: () => unawaited(
                ref
                    .read(opsControllerProvider)
                    .deleteNote(widget.detail.userId, n.id),
              ),
            ),
          ),
      ],
    );
  }
}

class _AdjustSheet extends ConsumerStatefulWidget {
  const new({required this.userId, required this.accountId});

  final String userId;
  final String accountId;

  @override
  ConsumerState<_AdjustSheet> createState() => _AdjustSheetState();
}

class _AdjustSheetState extends ConsumerState<_AdjustSheet> {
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
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref
        .read(opsControllerProvider)
        .adjustPoints(
          widget.userId,
          widget.accountId,
          _remove ? -n : n,
          _reason.text,
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Padding(
      padding: EdgeInsets.all(s.s5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Adjust points', style: context.text.titleL),
          SizedBox(height: s.s3),
          Wrap(
            spacing: s.s2,
            children: [
              Prime29Chip(
                label: 'Add',
                selected: !_remove,
                onSelected: (_) => setState(() => _remove = false),
              ),
              Prime29Chip(
                label: 'Remove',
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

/// "$4.00".
String centsLabel(int cents) => Money(cents).format();
