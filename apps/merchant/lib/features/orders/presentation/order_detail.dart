import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/integrations/application/toast_controller.dart';
import 'package:merchant/features/orders/application/board_providers.dart';
import 'package:merchant/features/orders/domain/board.dart';
import 'package:merchant/features/orders/presentation/order_dialogs.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Status colour/icon for an order on the board.
BoardStatus boardStatusOf(Order o, DateTime now) {
  if (Board.isLate(o, now)) return BoardStatus.late;
  return switch (o.status) {
    OrderStatus.placed when o.scheduledFor != null => BoardStatus.scheduled,
    OrderStatus.placed => BoardStatus.newOrder,
    OrderStatus.accepted || OrderStatus.preparing => BoardStatus.preparing,
    OrderStatus.ready || OrderStatus.outForDelivery => BoardStatus.ready,
    _ => BoardStatus.completed,
  };
}

IconData modeIcon(FulfillmentMode m) => switch (m) {
  FulfillmentMode.delivery => Prime29Icons.delivery,
  FulfillmentMode.pickup => Prime29Icons.bag,
  FulfillmentMode.curbside => Prime29Icons.car,
};

String statusLabel(Order o) => switch (o.status) {
  OrderStatus.placed => 'New',
  OrderStatus.accepted => 'Accepted',
  OrderStatus.preparing => 'Preparing',
  OrderStatus.ready =>
    o.mode == FulfillmentMode.delivery ? 'Waiting for driver' : 'Ready',
  OrderStatus.outForDelivery => 'Out for delivery',
  OrderStatus.pickedUp => 'Picked up',
  OrderStatus.delivered => 'Delivered',
  OrderStatus.rejected => 'Rejected',
  OrderStatus.refunded => 'Refunded',
  OrderStatus.paymentFailed => 'Payment failed',
  OrderStatus.pendingPayment => 'Awaiting payment',
  _ => 'Cancelled',
};

/// Order detail: large readable items, highlighted notes/allergies and one
/// primary action that follows the status (DESIGN §9.1).
class OrderDetailView extends ConsumerStatefulWidget {
  const new({required this.order, this.onClose, super.key});

  final Order order;

  /// Shown as a close button on the tablet panel.
  final VoidCallback? onClose;

  @override
  ConsumerState<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends ConsumerState<OrderDetailView> {
  int? _prep;
  bool _busy = false;

  Order get o => widget.order;

  Future<void> _run(Future<String?> Function() action) async {
    setState(() => _busy = true);
    final error = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final t = context.text;
    final now = ref.watch(boardNowProvider).value ?? DateTime.now();
    final store = ref.watch(storeStateProvider).value;
    final role = ref.watch(effectiveRoleProvider);
    final actions = ref.read(boardActionsProvider);
    final step = Board.nextStep(o);
    final style = boardStyle(context, boardStatusOf(o, now));
    final phone = o.customerSnapshot?['phone'] as String?;
    final prep =
        _prep ??
        ((store?.defaultPrepMinutes ?? 20) + (store?.busyExtraMinutes ?? 0));
    final managerOnly = canManage(role);
    final canCancel =
        o.status.isActive && (o.status == OrderStatus.placed || managerOnly);
    final canAdjust =
        managerOnly &&
        (o.paymentStatus == 'succeeded' ||
            o.paymentStatus == 'partially_refunded') &&
        o.refundedCents < o.totalCents;

    return ColoredBox(
      color: c.surface,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.all(s.s5),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '#${o.shortCode}',
                            style: t.mono.copyWith(
                              fontSize: t.titleL.fontSize,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: s.s1),
                          Text(
                            o.customerSnapshot?['name'] as String? ?? 'Guest',
                            style: t.titleM,
                          ),
                        ],
                      ),
                    ),
                    if (widget.onClose != null)
                      Prime29IconButton(
                        icon: Prime29Icons.close,
                        semanticLabel: 'Close order',
                        onPressed: widget.onClose,
                      ),
                  ],
                ),
                SizedBox(height: s.s3),
                Wrap(
                  spacing: s.s2,
                  runSpacing: s.s2,
                  children: [
                    StatusPill(
                      label: statusLabel(o),
                      icon: style.icon,
                      color: style.color,
                      tint: style.tint,
                    ),
                    Prime29Tag(
                      label: Board.modeLabel(o.mode),
                      icon: modeIcon(o.mode),
                    ),
                    if (o.loyaltyAccountId != null)
                      const Prime29Tag(
                        label: 'Member',
                        icon: Prime29Icons.crown,
                        tone: Tone.rewards,
                      ),
                  ],
                ),
                SizedBox(height: s.s3),
                Text(
                  Board.dueLabel(o, now),
                  style: t.bodyL.copyWith(
                    color: Board.isLate(o, now) ? c.chili : c.inkMuted,
                  ),
                ),
                if (o.arrivedAt != null && o.status.isActive) ...[
                  SizedBox(height: s.s3),
                  InfoBanner(
                    tone: Tone.accent,
                    title: 'Guest is here',
                    message: _carLine(o.curbsideDetails),
                  ),
                ],
                if (o.mode == FulfillmentMode.delivery &&
                    o.addressSnapshot != null) ...[
                  SizedBox(height: s.s3),
                  _Line(
                    icon: Prime29Icons.location,
                    text: _address(o.addressSnapshot!),
                  ),
                ],
                if (o.posSyncStatus == 'failed') ...[
                  SizedBox(height: s.s3),
                  InfoBanner(
                    tone: Tone.error,
                    title: 'This order is not in Toast',
                    message:
                        'Ring it into Toast by hand, or retry from More → '
                        'Toast POS.',
                    actionLabel: 'Retry now',
                    onAction: () async {
                      final error = await ref
                          .read(toastControllerProvider)
                          .retry(o.id);
                      if (!context.mounted) return;
                      showPrime29Snackbar(
                        context,
                        error ?? 'Sending to Toast…',
                      );
                    },
                  ),
                ],
                if (o.deliveryStatus == 'failed' && o.status.isActive) ...[
                  SizedBox(height: s.s3),
                  InfoBanner(
                    tone: Tone.error,
                    title: 'Courier request failed',
                    message: 'Try again, or deliver it with your own driver.',
                    actionLabel: 'Request again',
                    onAction: () async {
                      final res = await ref
                          .read(merchantRepositoryProvider)
                          .requestCourier(o.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            res.failureOrNull?.message ?? 'Courier requested',
                          ),
                        ),
                      );
                    },
                  ),
                ] else if (courierLabel(o) case final courier?)
                  _Line(icon: Prime29Icons.truck, text: courier)
                else if (o.driverSnapshot?['name'] != null)
                  _Line(
                    icon: Prime29Icons.truck,
                    text: 'Driver: ${o.driverSnapshot!['name']}',
                  ),
                if (phone != null && phone.isNotEmpty)
                  _Line(
                    icon: Prime29Icons.phone,
                    text: phone,
                    onTap: () => unawaited(launchUrl(Uri.parse('tel:$phone'))),
                  ),
                if (o.instructions?.trim().isNotEmpty ?? false) ...[
                  SizedBox(height: s.s3),
                  _Note(
                    text: o.instructions!,
                    allergy: Board.mentionsAllergy(o.instructions),
                  ),
                ],
                SizedBox(height: s.s5),
                for (final item in o.orderItems) _ItemBlock(item: item),
                SizedBox(height: s.s4),
                const Divider(),
                _Money(label: 'Subtotal', cents: o.subtotalCents),
                if (o.discountCents > 0)
                  _Money(label: 'Discounts', cents: -o.discountCents),
                if (o.tipCents > 0) _Money(label: 'Tip', cents: o.tipCents),
                _Money(label: 'Total', cents: o.totalCents, strong: true),
                if (o.refundedCents > 0)
                  _Money(label: 'Refunded', cents: -o.refundedCents),
                if (o.cancelReason != null) ...[
                  SizedBox(height: s.s3),
                  Text(
                    'Reason: ${o.cancelReason}',
                    style: t.bodyM.copyWith(color: c.inkMuted),
                  ),
                ],
                SizedBox(height: s.s4),
                Wrap(
                  spacing: s.s2,
                  runSpacing: s.s2,
                  children: [
                    if (canAdjust)
                      SecondaryButton(
                        label: 'Adjust',
                        icon: Prime29Icons.edit,
                        expand: false,
                        onPressed: _busy
                            ? null
                            : () async {
                                final adj = await showAdjustSheet(context, o);
                                if (adj == null) return;
                                await _run(
                                  () => actions.act(
                                    o,
                                    MerchantAction.refund,
                                    amountCents: adj.amountCents,
                                    reason: adj.reason,
                                  ),
                                );
                              },
                      ),
                    if (canCancel && o.status != OrderStatus.placed)
                      DestructiveButton(
                        label: 'Cancel & refund',
                        expand: false,
                        onPressed: _busy
                            ? null
                            : () async {
                                final reason = await showReasonSheet(
                                  context,
                                  title: 'Cancel this order?',
                                  confirm: 'Cancel & refund',
                                  reasons: const [
                                    'Item unavailable',
                                    'Kitchen issue',
                                    'Customer asked',
                                    'Other',
                                  ],
                                );
                                if (reason == null) return;
                                await _run(
                                  () => actions.act(
                                    o,
                                    MerchantAction.cancel,
                                    reason: reason,
                                  ),
                                );
                              },
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (step != null)
            _ActionBar(
              step: step,
              busy: _busy,
              prep: prep,
              onPrep: (v) => setState(() => _prep = v),
              onPrimary: () => _run(
                () => actions.next(
                  o,
                  step,
                  prepMinutes: step == NextStep.accept ? prep : null,
                ),
              ),
              onReject: step == NextStep.accept
                  ? () async {
                      final reason = await showReasonSheet(
                        context,
                        title: 'Reject this order?',
                        confirm: 'Reject & refund',
                        reasons: rejectReasons,
                      );
                      if (reason == null) return;
                      await _run(
                        () => actions.act(
                          o,
                          MerchantAction.reject,
                          reason: reason,
                        ),
                      );
                    }
                  : null,
            ),
        ],
      ),
    );
  }

  static String _address(Map<String, dynamic> a) => [
    a['line1'],
    a['line2'],
    a['city'],
  ].whereType<String>().where((s) => s.isNotEmpty).join(', ');

  static String _carLine(Map<String, dynamic>? car) {
    if (car == null) return 'Bring the order out.';
    final parts = [
      car['color'],
      car['make'] ?? car['vehicle'],
      if (car['spot'] != null) 'spot ${car['spot']}',
    ].whereType<String>().where((s) => s.isNotEmpty);
    return parts.isEmpty ? 'Bring the order out.' : parts.join(' · ');
  }
}

class _ActionBar extends StatelessWidget {
  const new({
    required this.step,
    required this.busy,
    required this.prep,
    required this.onPrep,
    required this.onPrimary,
    this.onReject,
  });

  final NextStep step;
  final bool busy;
  final int prep;
  final ValueChanged<int> onPrep;
  final VoidCallback onPrimary;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.tokens.surface,
        border: Border(top: BorderSide(color: context.tokens.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.all(s.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (step == NextStep.accept) ...[
                Text('Ready in', style: context.text.label),
                SizedBox(height: s.s2),
                PrepTimePicker(value: prep, onChanged: onPrep),
                SizedBox(height: s.s3),
              ],
              Row(
                children: [
                  if (onReject != null) ...[
                    Expanded(
                      child: SizedBox(
                        height: s.merchantAction,
                        child: SecondaryButton(
                          label: 'Reject',
                          onPressed: busy ? null : onReject,
                        ),
                      ),
                    ),
                    SizedBox(width: s.s3),
                  ],
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: s.merchantAction,
                      child: PrimaryButton(
                        label: step == NextStep.accept
                            ? 'Accept · $prep min'
                            : step.label,
                        loading: busy,
                        onPressed: busy ? null : onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemBlock extends StatelessWidget {
  const new({required this.item});

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final t = context.text;
    final c = context.tokens;
    return Padding(
      padding: EdgeInsets.only(bottom: s.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: s.s10,
                child: Text('${item.quantity}×', style: t.titleM),
              ),
              Expanded(child: Text(item.nameSnapshot, style: t.titleM)),
              Text(Money(item.lineTotalCents).format(), style: t.bodyL),
            ],
          ),
          for (final m in item.modifiers)
            Padding(
              padding: EdgeInsets.only(left: s.s10, top: s.s1),
              child: Text(
                Board.modifierLine(m),
                style: t.bodyL.copyWith(color: c.inkMuted),
              ),
            ),
          if (item.notes?.trim().isNotEmpty ?? false)
            Padding(
              padding: EdgeInsets.only(left: s.s10, top: s.s2),
              child: _Note(
                text: item.notes!,
                allergy: Board.mentionsAllergy(item.notes),
              ),
            ),
        ],
      ),
    );
  }
}

/// Notes in saffron tint; allergy notes in chili tint (DESIGN §9.1).
class _Note extends StatelessWidget {
  const new({required this.text, required this.allergy});

  final String text;
  final bool allergy;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: allergy ? c.chiliTint : c.saffronTint,
        borderRadius: context.radius.rM,
      ),
      child: Padding(
        padding: EdgeInsets.all(s.s3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              allergy ? Prime29Icons.allergen : Prime29Icons.note,
              color: allergy ? c.chili : c.ink,
            ),
            SizedBox(width: s.s2),
            Expanded(
              child: Text(
                allergy ? 'Allergy: $text' : text,
                style: context.text.bodyL.copyWith(color: c.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const new({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return InkWell(
      onTap: onTap,
      borderRadius: context.radius.rS,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: s.s2),
        child: Row(
          children: [
            Icon(icon, color: context.tokens.inkMuted),
            SizedBox(width: s.s3),
            Expanded(child: Text(text, style: context.text.bodyL)),
          ],
        ),
      ),
    );
  }
}

class _Money extends StatelessWidget {
  const new({required this.label, required this.cents, this.strong = false});

  final String label;
  final int cents;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = strong ? context.text.titleS : context.text.bodyM;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.space.s1),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(Money(cents).format(), style: style),
        ],
      ),
    );
  }
}
