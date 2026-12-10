import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Pick a reason (with "Other" → free text). Returns null when dismissed.
Future<String?> showReasonSheet(
  BuildContext context, {
  required String title,
  required String confirm,
  required List<String> reasons,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) =>
      _ReasonSheet(title: title, confirm: confirm, reasons: reasons),
);

class _ReasonSheet extends StatefulWidget {
  const new({
    required this.title,
    required this.confirm,
    required this.reasons,
  });

  final String title;
  final String confirm;
  final List<String> reasons;

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  String? _choice;
  final _other = TextEditingController();

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  String? get _reason {
    if (_choice == null) return null;
    if (_choice != 'Other') return _choice;
    final text = _other.text.trim();
    return text.isEmpty ? null : text;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Padding(
      padding: EdgeInsets.only(
        left: s.s5,
        right: s.s5,
        bottom: MediaQuery.viewInsetsOf(context).bottom + s.s5,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: context.text.titleL),
          SizedBox(height: s.s1),
          Text(
            'The guest is refunded in full and told why.',
            style: context.text.bodyM.copyWith(color: context.tokens.inkMuted),
          ),
          SizedBox(height: s.s3),
          for (final r in widget.reasons)
            RadioRow(
              label: r,
              selected: _choice == r,
              onTap: () => setState(() => _choice = r),
            ),
          if (_choice == 'Other') ...[
            SizedBox(height: s.s2),
            Prime29TextField(
              label: 'Reason',
              controller: _other,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
            ),
          ],
          SizedBox(height: s.s4),
          DestructiveButton(
            label: widget.confirm,
            onPressed: _reason == null
                ? null
                : () => Navigator.pop(context, _reason),
          ),
        ],
      ),
    );
  }
}

/// A partial refund: removed items and/or an amount, with its reason.
typedef Adjustment = ({int amountCents, String reason});

/// Remove items (→ refund their line totals) or refund a custom amount.
Future<Adjustment?> showAdjustSheet(BuildContext context, Order order) =>
    showModalBottomSheet<Adjustment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _AdjustSheet(order: order),
    );

class _AdjustSheet extends StatefulWidget {
  const new({required this.order});

  final Order order;

  @override
  State<_AdjustSheet> createState() => _AdjustSheetState();
}

class _AdjustSheetState extends State<_AdjustSheet> {
  final _removed = <String>{};
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int get _remaining => widget.order.totalCents - widget.order.refundedCents;

  int get _extraCents {
    final v = double.tryParse(_amount.text.replaceAll(r'$', '').trim());
    return v == null ? 0 : (v * 100).round();
  }

  int get _total {
    final items = widget.order.orderItems
        .where((i) => _removed.contains(i.id))
        .fold<int>(0, (sum, i) => sum + i.lineTotalCents);
    final t = items + _extraCents;
    return t > _remaining ? _remaining : t;
  }

  String get _reason {
    final names = widget.order.orderItems
        .where((i) => _removed.contains(i.id))
        .map((i) => '${i.quantity}× ${i.nameSnapshot}');
    return names.isEmpty ? 'Adjustment' : 'Removed ${names.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Padding(
      padding: EdgeInsets.only(
        left: s.s5,
        right: s.s5,
        bottom: MediaQuery.viewInsetsOf(context).bottom + s.s5,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Adjust order', style: context.text.titleL),
          SizedBox(height: s.s1),
          Text(
            'Remove items or refund an amount. Up to '
            '${Money(_remaining).format()} can be refunded.',
            style: context.text.bodyM.copyWith(color: context.tokens.inkMuted),
          ),
          SizedBox(height: s.s3),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final i in widget.order.orderItems)
                  CheckRow(
                    label: '${i.quantity}× ${i.nameSnapshot}',
                    trailing: Money(i.lineTotalCents).format(),
                    selected: _removed.contains(i.id),
                    onTap: () => setState(
                      () => _removed.contains(i.id)
                          ? _removed.remove(i.id)
                          : _removed.add(i.id),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: s.s3),
          Prime29TextField(
            label: 'Other amount (optional)',
            hint: r'$0.00',
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: s.s4),
          PrimaryButton(
            label: _total > 0
                ? 'Refund ${Money(_total).format()}'
                : 'Choose what to refund',
            onPressed: _total <= 0
                ? null
                : () => Navigator.pop(context, (
                    amountCents: _total,
                    reason: _reason,
                  )),
          ),
        ],
      ),
    );
  }
}
