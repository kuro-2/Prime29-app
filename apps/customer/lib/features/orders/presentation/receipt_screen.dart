import 'package:customer/features/orders/application/order_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

String _money(int cents) => Money(cents).format();

/// A clean paper receipt (DESIGN.md §8.9) with the order code in mono.
class ReceiptScreen extends ConsumerWidget {
  const new({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(liveOrderProvider(orderId));
    return AppScaffold(
      title: 'Receipt',
      body: switch (async) {
        AsyncData(:final value) => _Paper(detail: value),
        AsyncError() => const EmptyState(
          icon: Prime29Icons.warning,
          title: "We couldn't load this receipt",
          message: 'Check your connection and try again.',
        ),
        _ => const Center(child: CircularProgressIndicator.adaptive()),
      },
    );
  }
}

class _Paper extends StatelessWidget {
  const new({required this.detail});

  final OrderDetail detail;

  @override
  Widget build(BuildContext context) {
    final o = detail.order;
    final s = context.space;
    final t = context.text;
    final c = context.tokens;
    final placed = o.createdAt.toLocal();
    final otherFees = o.serviceFeeCents + o.otherFeesCents;
    Widget row(String label, String amount, {bool bold = false}) => Padding(
      padding: EdgeInsets.symmetric(vertical: s.s1),
      child: Row(
        children: [
          Expanded(child: Text(label, style: bold ? t.titleS : t.bodyM)),
          Text(
            amount,
            style: (bold ? t.titleS : t.bodyM).copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    return ListView(
      padding: EdgeInsets.all(s.s4),
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: context.radius.rM,
            border: Border.all(color: c.line),
          ),
          child: Padding(
            padding: EdgeInsets.all(s.s5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(detail.place.restaurantName, style: t.titleL),
                Text(
                  '${detail.place.line1}, ${detail.place.city}',
                  style: t.bodyS.copyWith(color: c.inkMuted),
                ),
                SizedBox(height: s.s3),
                Text('ORDER #${o.shortCode}', style: t.mono),
                Text(
                  '${UsFormat.day(placed, now: DateTime.now())} · '
                  '${UsFormat.time(placed)}',
                  style: t.bodyS.copyWith(color: c.inkMuted),
                ),
                Divider(height: s.s6, color: c.line),
                for (final i in o.orderItems) ...[
                  row(
                    '${i.quantity}× ${i.nameSnapshot}',
                    _money(i.lineTotalCents),
                  ),
                  if (i.modifiers.isNotEmpty)
                    Text(
                      i.modifiers.map((m) => m.name).join(', '),
                      style: t.bodyS.copyWith(color: c.inkMuted),
                    ),
                ],
                Divider(height: s.s6, color: c.line),
                row('Subtotal', _money(o.subtotalCents)),
                if (o.discountCents > 0)
                  row('Discounts', '−${_money(o.discountCents)}'),
                if (o.mode == FulfillmentMode.delivery)
                  row('Delivery fee', _money(o.deliveryFeeCents)),
                if (otherFees > 0) row('Fees', _money(otherFees)),
                row('Tax', _money(o.taxCents)),
                if (o.tipCents > 0) row('Tip', _money(o.tipCents)),
                Divider(height: s.s4, color: c.line),
                row('Total', _money(o.totalCents), bold: true),
                if (o.refundedCents > 0)
                  row('Refunded', '−${_money(o.refundedCents)}'),
                if (o.pointsEarned > 0) ...[
                  SizedBox(height: s.s3),
                  Prime29Tag(
                    label: '${o.pointsEarned} points',
                    tone: Tone.rewards,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
