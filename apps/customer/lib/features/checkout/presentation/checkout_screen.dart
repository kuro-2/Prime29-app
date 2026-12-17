import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoDialogAction;
import 'package:customer/app/router.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/checkout/application/checkout_controller.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/location/presentation/address_sheet.dart';
import 'package:customer/features/location/presentation/time_sheet.dart';
import 'package:customer/features/rewards/presentation/reward_picker.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

String _money(int cents) => Money(cents).format();

/// Checkout (DESIGN.md §8.6): one scroll of grouped sections, tip chips,
/// payment row, and a sticky total + "Place order".
class CheckoutScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _instructions = TextEditingController();
  final _vehicle = TextEditingController();
  final _color = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _name.text = ref.read(checkoutControllerProvider.notifier).defaultName();
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _instructions, _vehicle, _color]) {
      c.dispose();
    }
    super.dispose();
  }

  CheckoutDetails get _details => CheckoutDetails(
    name: _name.text,
    phone: _phone.text,
    instructions: _instructions.text,
    vehicle: _vehicle.text,
    color: _color.text,
  );

  Future<void> _place() async {
    setState(() => _error = null);
    final controller = ref.read(checkoutControllerProvider.notifier);
    final result = await controller.place(_details);
    if (!mounted) return;
    switch (result) {
      case Placed(:final orderId):
        await HapticFeedback.mediumImpact();
        if (!mounted) return;
        OrderRoute(id: orderId, placed: true).go(context);
      case NeedsReview(:final previousTotalCents, :final newTotalCents):
        final ok = await _priceChangedDialog(previousTotalCents, newTotalCents);
        if (ok && mounted) await _place();
      case PlaceProblem(:final message):
        setState(() => _error = message);
      case PaymentDismissed():
        break;
    }
  }

  Future<bool> _priceChangedDialog(int? before, int after) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: const Text('Your total changed'),
        content: Text(
          before == null
              ? 'Prices were updated. Your new total is ${_money(after)}.'
              : 'Prices were updated since you started checkout.\n\n'
                    '${_money(before)}  →  ${_money(after)}',
        ),
        actions: [
          _DialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Review order'),
          ),
          _DialogAction(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Pay ${_money(after)}'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _customTip() async {
    final controller = TextEditingController();
    final cents = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          context.space.s4,
          0,
          context.space.s4,
          MediaQuery.viewInsetsOf(context).bottom + context.space.s4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Custom tip', style: context.text.titleL),
            SizedBox(height: context.space.s3),
            Prime29TextField(
              label: 'Tip amount',
              controller: controller,
              prefix: const Text(r'$'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.done,
            ),
            SizedBox(height: context.space.s4),
            PrimaryButton(
              label: 'Save tip',
              onPressed: () => Navigator.pop(
                context,
                Money.tryParse(controller.text)?.cents ?? 0,
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (cents == null) return;
    await ref
        .read(checkoutControllerProvider.notifier)
        .setTip(otherTipIndex, customCents: cents.clamp(0, 100000));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(checkoutControllerProvider);
    final cart = ref.watch(cartControllerProvider);
    final f = ref.watch(fulfillmentProvider);
    final s = context.space;
    final quote = state.quote;

    if (cart == null || cart.lines.isEmpty) {
      return const AppScaffold(
        title: 'Checkout',
        body: EmptyState(
          icon: Prime29Icons.bag,
          title: 'Your order is empty',
          message: 'Add something tasty, then check out.',
        ),
      );
    }

    final isDelivery = f.mode == FulfillmentMode.delivery;
    final now = DateTime.now();
    final eta = quote == null ? '' : UsFormat.eta(quote.etaMin, quote.etaMax);
    final whenLabel = f.scheduledFor == null
        ? (eta.isEmpty ? 'ASAP' : 'ASAP · $eta')
        : UsFormat.dayTime(f.scheduledFor!, now: now);

    return AppScaffold(
      title: 'Checkout',
      body: RefreshIndicator.adaptive(
        onRefresh: ref.read(checkoutControllerProvider.notifier).refresh,
        child: ListView(
          padding: EdgeInsets.fromLTRB(s.s4, s.s2, s.s4, s.s8),
          children: [
            if (state.loadError != null)
              InfoBanner(
                tone: Tone.error,
                message: state.loadError!,
                actionLabel: 'Try again',
                onAction: () => unawaited(
                  ref.read(checkoutControllerProvider.notifier).refresh(),
                ),
              ),
            for (final b in quote?.blockers ?? const <QuoteBlocker>[])
              Padding(
                padding: EdgeInsets.only(bottom: s.s2),
                child: InfoBanner(tone: Tone.warning, message: b.message),
              ),
            for (final n in quote?.notices ?? const <String>[])
              Padding(
                padding: EdgeInsets.only(bottom: s.s2),
                child: InfoBanner(message: n),
              ),
            _Section(
              title: isDelivery
                  ? 'Delivery'
                  : f.mode == FulfillmentMode.curbside
                  ? 'Curbside pickup'
                  : 'Pickup',
              onEdit: () => unawaited(showTimeSheet(context)),
              children: [
                _InfoRow(icon: Prime29Icons.clock, text: whenLabel),
                if (isDelivery)
                  _InfoRow(
                    icon: Prime29Icons.location,
                    text: f.address?.line1 ?? 'Add a delivery address',
                    onTap: () => unawaited(showAddressSheet(context)),
                  )
                else
                  _InfoRow(icon: Prime29Icons.store, text: cart.restaurantName),
                if (isDelivery)
                  Prime29TextField(
                    label: 'Drop-off instructions (optional)',
                    controller: _instructions,
                    hint: 'Gate code, floor, leave at door…',
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                if (f.mode == FulfillmentMode.curbside) ...[
                  Prime29TextField(
                    label: 'Car make & model',
                    controller: _vehicle,
                    hint: 'Honda Civic',
                    textCapitalization: TextCapitalization.words,
                  ),
                  Prime29TextField(
                    label: 'Color (optional)',
                    controller: _color,
                    textCapitalization: TextCapitalization.words,
                  ),
                ],
              ],
            ),
            _Section(
              title: 'Contact',
              children: [
                Prime29TextField(
                  label: 'Name',
                  controller: _name,
                  autofillHints: const [AutofillHints.name],
                  textCapitalization: TextCapitalization.words,
                ),
                PhoneField(
                  controller: _phone,
                  label: 'Phone (optional)',
                  helper: 'For order updates from the restaurant or driver.',
                ),
              ],
            ),
            _Section(
              title: 'Your order · ${cart.restaurantName}',
              onEdit: () => context.pop(),
              children: [
                for (final l in quote?.lines ?? const <QuoteLine>[])
                  _ItemRow(line: l),
                if (quote == null)
                  for (final l in cart.lines)
                    Text('${l.quantity}× ${l.name}', style: context.text.bodyM),
              ],
            ),
            if (quote?.tippingAllowed ?? isDelivery)
              _Section(
                title: isDelivery ? 'Tip your driver' : 'Tip the team',
                subtitle: isDelivery
                    ? '100% of your tip goes to your driver.'
                    : '100% of your tip goes to the restaurant team.',
                children: [
                  TipSelector(
                    selectedIndex: state.tipIndex,
                    onSelected: (i) => i == otherTipIndex
                        ? unawaited(_customTip())
                        : unawaited(
                            ref
                                .read(checkoutControllerProvider.notifier)
                                .setTip(i),
                          ),
                    options: [
                      for (final p in tipPercents)
                        TipOption(
                          label: '${p ~/ 100}%',
                          percentBps: p,
                          amountLabel: quote == null
                              ? '—'
                              : _money(
                                  (quote.tipBaseCents * p + 5000) ~/ 10000,
                                ),
                        ),
                      TipOption(
                        label: 'Other',
                        amountLabel: state.tipIndex == otherTipIndex
                            ? _money(state.customTipCents ?? 0)
                            : 'Custom',
                      ),
                    ],
                  ),
                ],
              ),
            const _Section(
              title: 'Rewards',
              children: [CheckoutRewardPicker()],
            ),
            _Section(
              title: 'Payment',
              children: [
                _InfoRow(
                  icon: Prime29Icons.lock,
                  text: switch (defaultTargetPlatform) {
                    TargetPlatform.iOS => 'Apple Pay or card',
                    TargetPlatform.android => 'Google Pay or card',
                    _ => 'Card',
                  },
                ),
              ],
            ),
            if (quote != null) ...[
              _Section(
                title: 'Summary',
                children: [
                  PriceBreakdown(
                    lines: [
                      PriceLine(
                        label: 'Subtotal',
                        amount: _money(quote.subtotalCents),
                      ),
                      if (quote.promoDiscountCents > 0)
                        PriceLine(
                          label: quote.promotionName ?? 'Promotion',
                          amount: '−${_money(quote.promoDiscountCents)}',
                          tone: Tone.success,
                        ),
                      if (quote.rewardDiscountCents > 0)
                        PriceLine(
                          label: quote.rewardName ?? 'Reward',
                          amount: '−${_money(quote.rewardDiscountCents)}',
                          tone: Tone.rewards,
                        ),
                      if (isDelivery)
                        PriceLine(
                          label: 'Delivery fee',
                          amount: quote.deliveryFeeCents == 0
                              ? 'Free'
                              : _money(quote.deliveryFeeCents),
                          info: 'Set by the restaurant for your delivery area.',
                        ),
                      if (quote.serviceFeeCents > 0)
                        PriceLine(
                          label: 'Service fee',
                          amount: _money(quote.serviceFeeCents),
                          info:
                              'Helps run ordering, support and payments. '
                              'It is not a tip.',
                        ),
                      if (quote.smallOrderFeeCents > 0)
                        PriceLine(
                          label: 'Small order fee',
                          amount: _money(quote.smallOrderFeeCents),
                          info:
                              'Applies to small orders. Add a little more '
                              'to remove it.',
                        ),
                      if (quote.otherFeesCents - quote.smallOrderFeeCents > 0)
                        PriceLine(
                          label: 'Packaging',
                          amount: _money(
                            quote.otherFeesCents - quote.smallOrderFeeCents,
                          ),
                        ),
                      PriceLine(
                        label: quote.taxIsEstimate ? 'Estimated tax' : 'Tax',
                        amount: _money(quote.taxCents),
                        info:
                            'Sales tax for your area, calculated at '
                            'checkout.',
                      ),
                      if (quote.tippingAllowed)
                        PriceLine(label: 'Tip', amount: _money(quote.tipCents)),
                      PriceLine(
                        label: 'Total',
                        amount: _money(quote.totalCents),
                        semanticAmount: Money(quote.totalCents).semanticLabel,
                        emphasis: true,
                      ),
                    ],
                    onInfo: (line) => unawaited(_explain(line)),
                  ),
                  if (quote.pointsToEarn > 0)
                    Prime29Tag(
                      label: "You'll earn ${quote.pointsToEarn} points",
                      tone: Tone.rewards,
                    ),
                ],
              ),
            ] else if (state.loading)
              Skeleton(height: s.s8 * 4),
            Text(
              'By placing your order, you agree to our Terms and Privacy '
              'Policy. Prices may differ from in-store.',
              style: context.text.bodyS,
            ),
          ],
        ),
      ),
      bottomBar: StickyBottomBar(
        leading: _error == null
            ? null
            : Text(
                _error!,
                style: context.text.bodyS.copyWith(color: context.tokens.chili),
              ),
        child: PrimaryButton(
          label: state.placing ? 'Placing order…' : 'Place order',
          trailing: quote == null || state.loading
              ? null
              : _money(quote.totalCents),
          loading: state.placing,
          onPressed: state.canPlace ? () => unawaited(_place()) : null,
        ),
      ),
    );
  }

  Future<void> _explain(PriceLine line) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(
        context.space.s4,
        0,
        context.space.s4,
        context.space.s6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(line.label, style: context.text.titleL),
          SizedBox(height: context.space.s2),
          Text(line.info ?? '', style: context.text.bodyM),
        ],
      ),
    ),
  );
}

/// A titled surface card with an optional quiet "Edit" action.
class _Section extends StatelessWidget {
  const new({
    required this.title,
    required this.children,
    this.subtitle,
    this.onEdit,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onEdit;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Padding(
      padding: EdgeInsets.only(bottom: s.s3),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.tokens.surface,
          borderRadius: context.radius.rM,
          border: Border.all(color: context.tokens.line),
          boxShadow: context.elevation.e1,
        ),
        child: Padding(
          padding: EdgeInsets.all(s.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                title: title,
                subtitle: subtitle,
                actionLabel: onEdit == null ? null : 'Edit',
                onAction: onEdit,
              ),
              for (final c in children)
                Padding(
                  padding: EdgeInsets.only(top: s.s2),
                  child: c,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const new({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: context.radius.rS,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: context.space.touchTarget),
      child: Row(
        children: [
          Icon(icon, color: context.tokens.inkMuted),
          SizedBox(width: context.space.s3),
          Expanded(child: Text(text, style: context.text.bodyL)),
          if (onTap != null)
            Icon(Prime29Icons.chevronRight, color: context.tokens.inkSubtle),
        ],
      ),
    ),
  );
}

class _ItemRow extends StatelessWidget {
  const new({required this.line});

  final QuoteLine line;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('${line.quantity}×', style: context.text.titleS),
      SizedBox(width: context.space.s3),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(line.name, style: context.text.titleS),
            if (line.modifierSummary.isNotEmpty)
              Text(
                line.modifierSummary,
                style: context.text.bodyS.copyWith(
                  color: context.tokens.inkMuted,
                ),
              ),
          ],
        ),
      ),
      Text(_money(line.lineTotalCents), style: context.text.bodyM),
    ],
  );
}

/// Dialog action that looks native on iOS and Material elsewhere.
class _DialogAction extends StatelessWidget {
  const new({required this.onPressed, required this.child});

  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Theme.of(context).platform == TargetPlatform.iOS
      ? CupertinoDialogAction(onPressed: onPressed, child: child)
      : TextButton(onPressed: onPressed, child: child);
}
