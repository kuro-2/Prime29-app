import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/export.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:merchant/features/reports/application/ops_providers.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Support requests (PRD §5.9): refund full/partial, give points, reply.
class SupportPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends ConsumerState<SupportPage> {
  TicketStatus? _status = TicketStatus.open;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final now = ref.watch(clockProvider)();
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        Wrap(
          spacing: s.s2,
          children: [
            for (final (label, status) in const [
              ('Open', TicketStatus.open),
              ('Resolved', TicketStatus.resolved),
              ('All', null),
            ])
              Prime29Chip(
                label: label,
                selected: _status == status,
                onSelected: (_) => setState(() => _status = status),
              ),
          ],
        ),
        SizedBox(height: s.s3),
        asyncBody(
          context,
          ref.watch(ticketsProvider(_status)),
          onRetry: () => ref.invalidate(ticketsProvider),
          data: (list) => list.isEmpty
              ? EmptyState(
                  title: _status == TicketStatus.open
                      ? 'No open requests'
                      : 'Nothing here',
                  message:
                      'Guests can report missing or wrong items from '
                      'their order.',
                  icon: Prime29Icons.support,
                )
              : Column(
                  children: [
                    for (final t in list)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${t.typeLabel}'
                          '${t.shortCode == null ? '' : ' · #${t.shortCode}'}',
                        ),
                        subtitle: Text(
                          '${t.customerName ?? 'Guest'}: ${t.message}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              UsFormat.day(t.createdAt, now: now),
                              style: context.text.labelS,
                            ),
                            if (t.escalatedAt != null)
                              const Prime29Tag(
                                label: 'Escalated',
                                tone: Tone.warning,
                              ),
                          ],
                        ),
                        onTap: () => unawaited(
                          showPrime29Sheet<void>(
                            context,
                            builder: (_) => TicketSheet(ticket: t),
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

class TicketSheet extends ConsumerStatefulWidget {
  const new({required this.ticket, super.key});

  final SupportTicket ticket;

  @override
  ConsumerState<TicketSheet> createState() => _TicketSheetState();
}

class _TicketSheetState extends ConsumerState<TicketSheet> {
  final _reply = TextEditingController();
  final _refund = TextEditingController();
  final _points = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reply.dispose();
    _refund.dispose();
    _points.dispose();
    super.dispose();
  }

  Future<void> _resolve() async {
    final t = widget.ticket;
    final refund = _refund.text.trim().isEmpty
        ? 0
        : parsePriceCents(_refund.text);
    if (refund == null) {
      setState(() => _error = 'Enter the refund in dollars, like 4.99.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref
        .read(opsControllerProvider)
        .resolveTicket(
          t,
          reply: _reply.text,
          refundCents: refund,
          points: int.tryParse(_points.text.trim()) ?? 0,
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      Navigator.of(context).pop();
      showPrime29Snackbar(context, 'Reply sent');
    }
  }

  Future<void> _escalate() async {
    final note = _reply.text.trim();
    setState(() => _busy = true);
    final error = await ref
        .read(opsControllerProvider)
        .escalate(widget.ticket.id, note);
    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.of(context).pop();
    showPrime29Snackbar(context, error ?? 'Sent to Prime29 support');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final t = widget.ticket;
    final open = t.status == TicketStatus.open;
    return SingleChildScrollView(
      padding: EdgeInsets.all(s.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.typeLabel, style: context.text.titleL),
          SizedBox(height: s.s1),
          Text(
            [
              t.customerName ?? 'Guest',
              if (t.shortCode case final c?) 'order #$c',
              if (t.orderTotalCents case final total?) Money(total).format(),
            ].join(' · '),
            style: context.text.bodyS.copyWith(color: context.tokens.inkMuted),
          ),
          SizedBox(height: s.s3),
          InfoBanner(message: t.message),
          if (!open) ...[
            SizedBox(height: s.s3),
            InfoBanner(
              tone: Tone.success,
              title: 'Your reply',
              message: [
                t.reply ?? '',
                if (t.refundCents > 0)
                  'Refunded ${Money(t.refundCents).format()}.',
                if (t.pointsGiven > 0) 'Gave ${t.pointsGiven} points.',
              ].join(' '),
            ),
          ] else ...[
            SizedBox(height: s.s4),
            Prime29TextField(
              label: 'Reply to the guest',
              controller: _reply,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              hint: "So sorry — we've refunded the garlic knots.",
            ),
            SizedBox(height: s.s3),
            if (t.refundableCents > 0) ...[
              Prime29TextField(
                label: 'Refund (optional)',
                helper:
                    'Up to ${Money(t.refundableCents).format()}. '
                    'Goes back to their card in 5–10 days.',
                controller: _refund,
                hint: '4.99',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: QuietButton(
                  label: 'Refund everything',
                  onPressed: () => _refund.text = centsText(t.refundableCents),
                ),
              ),
              SizedBox(height: s.s2),
            ],
            if (t.loyaltyAccountId != null)
              Prime29TextField(
                label: 'Give points (optional)',
                controller: _points,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
            if (_error case final e?) ...[
              SizedBox(height: s.s3),
              InfoBanner(tone: Tone.error, message: e),
            ],
            SizedBox(height: s.s4),
            PrimaryButton(
              label: 'Send reply & resolve',
              loading: _busy,
              onPressed: _busy ? null : () => unawaited(_resolve()),
            ),
            if (t.escalatedAt == null) ...[
              SizedBox(height: s.s2),
              QuietButton(
                label: 'Escalate to Prime29',
                onPressed: _busy ? null : () => unawaited(_escalate()),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
