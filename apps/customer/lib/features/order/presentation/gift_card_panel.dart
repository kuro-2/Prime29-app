import 'dart:async';

import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Gift Card: for me or someone else, an amount, and what you pay.
///
/// Gift card payment isn't live in the app yet (it needs its own Stripe
/// flow and a balance ledger), so the button says so plainly instead of
/// pretending to charge. See docs/DECISIONS.md.
class GiftCardPanel extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<GiftCardPanel> createState() => _GiftCardPanelState();
}

class _GiftCardPanelState extends ConsumerState<GiftCardPanel> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  bool _someoneElse = false;
  int _amount = giftAmounts[1];

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    super.dispose();
  }

  void _comingSoon() {
    final s = context.space;
    final c = context.tokens;
    final t = context.text;
    unawaited(
      showPrime29Sheet<void>(
        context,
        builder: (context) => Padding(
          padding: EdgeInsets.fromLTRB(s.s5, s.s2, s.s5, s.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PcdTitle('Coming soon', large: false),
              SizedBox(height: s.s3),
              Text(
                'Buying gift cards in the app is almost here. Until then, pick '
                'one up at any PCD restaurant, and it will work here too.',
                style: t.bodyM.copyWith(color: c.soft, height: 1.5),
              ),
              SizedBox(height: s.s3),
              Text(
                'You haven’t been charged.',
                style: t.bodyS.copyWith(color: c.inkMuted),
              ),
              SizedBox(height: s.s5),
              PrimaryButton(
                label: 'Got it',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    final member = ref.watch(isMemberProvider);
    final value = _amount * 100;
    final discount = member ? value ~/ 10 : 0;
    final pay = value - discount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CoverImage(
          'assets/pcd/gift_card.jpg',
          height: 190,
          radius: context.radius.rM,
          semanticLabel: 'Prime Concepts Detroit gift card',
        ),
        SizedBox(height: s.s3),
        Text(
          'Good at every Prime Concepts Detroit restaurant. Keep it in your '
          'Wallet or send it as a gift.',
          style: t.bodyS.copyWith(fontSize: 13, color: c.soft),
        ),
        SizedBox(height: s.s3),
        SegmentedSwitch<bool>(
          options: const [
            SegmentOption(value: false, label: 'For me'),
            SegmentOption(value: true, label: 'Someone else'),
          ],
          value: _someoneElse,
          onChanged: (v) => setState(() => _someoneElse = v),
        ),
        SizedBox(height: s.s3),
        Row(
          children: [
            for (final (i, a) in giftAmounts.indexed) ...[
              if (i > 0) SizedBox(width: s.s2),
              Expanded(
                child: ChoicePill(
                  label: '\$$a',
                  square: true,
                  height: 44,
                  selected: a == _amount,
                  onTap: () => setState(() => _amount = a),
                ),
              ),
            ],
          ],
        ),
        if (_someoneElse) ...[
          SizedBox(height: s.s3),
          PcdField(
            label: 'Recipient’s name',
            controller: _name,
            hint: 'Full name',
            textCapitalization: TextCapitalization.words,
          ),
          SizedBox(height: s.s3),
          PcdField(
            label: 'Phone or email',
            controller: _contact,
            hint: 'Where should we send it?',
          ),
        ],
        SizedBox(height: s.s3),
        PcdCard(
          radius: BorderRadius.circular(14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              DetailRow('Gift card value', Money(value).format()),
              if (member)
                DetailRow('Diamond member 10%', '−${Money(discount).format()}'),
              DetailRow(
                'You pay',
                Money(pay).format(),
                strong: true,
                last: true,
              ),
            ],
          ),
        ),
        SizedBox(height: s.s2 + 2),
        Text(
          _someoneElse
              ? 'They’ll get a text or email with their card. It never '
                    'expires.'
              : 'It goes straight to your Wallet. It never expires.',
          style: t.bodyS.copyWith(color: c.inkMuted, height: 1.5),
        ),
        SizedBox(height: s.s3),
        PrimaryButton(
          label: _someoneElse ? 'Send Gift Card' : 'Buy Gift Card',
          trailing: Money(pay).format(),
          onPressed: _comingSoon,
        ),
      ],
    );
  }
}
