import 'dart:async';

import 'package:customer/features/orders/application/order_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

Widget _sheet(BuildContext context, List<Widget> children) => Padding(
  padding: EdgeInsets.fromLTRB(
    context.space.s4,
    0,
    context.space.s4,
    MediaQuery.viewInsetsOf(context).bottom + context.space.s6,
  ),
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final c in children)
        Padding(
          padding: EdgeInsets.only(bottom: context.space.s3),
          child: c,
        ),
    ],
  ),
);

void _toast(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

/// Curbside / pickup check-in with an optional parking spot.
Future<void> showArrivedSheet(
  BuildContext context,
  WidgetRef ref,
  Order order,
) async {
  final spot = TextEditingController();
  final send = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _sheet(context, [
      Text("Let them know you're here", style: context.text.titleL),
      if (order.mode == FulfillmentMode.curbside)
        Prime29TextField(
          label: 'Parking spot (optional)',
          controller: spot,
          hint: 'e.g. 3',
          keyboardType: TextInputType.text,
        ),
      PrimaryButton(
        label: "I'm here",
        onPressed: () => Navigator.pop(context, true),
      ),
    ]),
  );
  final value = spot.text;
  spot.dispose();
  if (send != true || !context.mounted) return;
  final error = await ref
      .read(orderActionsProvider)
      .arrived(order.id, spot: value);
  if (!context.mounted) return;
  if (error == null) {
    await HapticFeedback.mediumImpact();
  } else {
    _toast(context, error);
  }
}

/// "Need help?": pick what went wrong, add a note, open a ticket.
Future<void> showHelpSheet(
  BuildContext context,
  WidgetRef ref,
  String? orderId,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _HelpSheet(orderId: orderId),
);

class _HelpSheet extends ConsumerStatefulWidget {
  const new({required this.orderId});

  final String? orderId;

  @override
  ConsumerState<_HelpSheet> createState() => _HelpSheetState();
}

class _HelpSheetState extends ConsumerState<_HelpSheet> {
  TicketType _type = TicketType.missingItem;
  final _message = TextEditingController();
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await ref
        .read(orderActionsProvider)
        .help(widget.orderId, _type, _message.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _sending = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context);
    _toast(context, "Thanks — we've passed this to the restaurant.");
  }

  @override
  Widget build(BuildContext context) => _sheet(context, [
    Text('What went wrong?', style: context.text.titleL),
    for (final t in TicketType.values)
      RadioRow(
        label: t.label,
        selected: _type == t,
        onTap: () => setState(() => _type = t),
      ),
    Prime29TextField(
      label: 'Tell us more',
      controller: _message,
      maxLines: 3,
      error: _error,
      textCapitalization: TextCapitalization.sentences,
    ),
    PrimaryButton(
      label: 'Send',
      loading: _sending,
      onPressed: () => unawaited(_send()),
    ),
  ]);
}

/// Inline rating after a finished order: stars, driver thumb, comment.
class RatingCard extends ConsumerStatefulWidget {
  const new({required this.order, required this.isDelivery, super.key});

  final Order order;
  final bool isDelivery;

  @override
  ConsumerState<RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends ConsumerState<RatingCard> {
  int _stars = 0;
  bool? _thumb;
  final _comment = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _sending = true);
    final error = await ref
        .read(orderActionsProvider)
        .rate(
          widget.order,
          stars: _stars,
          thumb: widget.isDelivery ? _thumb : null,
          comment: _comment.text,
        );
    if (!mounted) return;
    setState(() => _sending = false);
    _toast(context, error ?? 'Thanks for rating!');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.tokens.surface,
        borderRadius: context.radius.rL,
      ),
      child: Padding(
        padding: EdgeInsets.all(s.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How was your food?', style: context.text.titleM),
            SizedBox(height: s.s2),
            RatingStars(
              rating: _stars.toDouble(),
              size: s.s8,
              onChanged: (v) => setState(() => _stars = v),
            ),
            if (widget.isDelivery) ...[
              SizedBox(height: s.s3),
              Text('And the delivery?', style: context.text.bodyM),
              SizedBox(height: s.s2),
              Wrap(
                spacing: s.s2,
                children: [
                  Prime29Chip(
                    label: 'Great',
                    icon: Prime29Icons.thumbsUp,
                    selected: _thumb ?? false,
                    onSelected: (_) => setState(() => _thumb = true),
                  ),
                  Prime29Chip(
                    label: 'Not great',
                    icon: Prime29Icons.thumbsDown,
                    selected: _thumb == false,
                    onSelected: (_) => setState(() => _thumb = false),
                  ),
                ],
              ),
            ],
            if (_stars > 0) ...[
              SizedBox(height: s.s3),
              Prime29TextField(
                label: 'Anything to add? (optional)',
                controller: _comment,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
              ),
              SizedBox(height: s.s3),
              PrimaryButton(
                label: 'Submit rating',
                loading: _sending,
                onPressed: () => unawaited(_submit()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
