import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

final FutureProviderFamily<Map<String, bool>, String> goLiveChecklistProvider =
    FutureProvider.autoDispose.family<Map<String, bool>, String>(
      (ref, restaurantId) async =>
          (await ref.watch(merchantRepositoryProvider).checklist(restaurantId))
              .orThrow,
    );

const _items = {
  'location': 'Store address',
  'hours': 'Opening hours',
  'delivery_or_pickup': 'Pickup, curbside or a delivery zone',
  'menu': 'At least one menu item',
  'payouts': 'Payouts connected (Stripe)',
};

/// Go-live checklist with "Submit for review" (owners). A Prime29 admin
/// approves, then the store appears to customers.
class GoLiveCard extends ConsumerStatefulWidget {
  const new({required this.restaurantId, super.key});

  final String restaurantId;

  @override
  ConsumerState<GoLiveCard> createState() => _GoLiveCardState();
}

class _GoLiveCardState extends ConsumerState<GoLiveCard> {
  bool _busy = false;

  Future<void> _submit() async {
    setState(() => _busy = true);
    final res = await ref
        .read(merchantRepositoryProvider)
        .submitForReview(widget.restaurantId);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.failureOrNull?.message ??
              "Submitted. We'll review your store within 1 business day.",
        ),
      ),
    );
    ref.invalidate(workplacesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final place = ref.watch(workplaceProvider);
    final pending = place?.restaurantStatus == 'pending';
    final checklist = ref.watch(goLiveChecklistProvider(widget.restaurantId));
    final values = checklist.value ?? const <String, bool>{};
    final required = values.entries.where((e) => e.key != 'payouts');
    final ready = required.isNotEmpty && required.every((e) => e.value);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: context.radius.rL,
        border: Border.all(color: c.line),
      ),
      child: Padding(
        padding: EdgeInsets.all(s.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              pending ? 'Waiting for review' : 'Go live checklist',
              style: context.text.titleM,
            ),
            SizedBox(height: s.s2),
            for (final e in _items.entries)
              Padding(
                padding: EdgeInsets.symmetric(vertical: s.s1),
                child: Row(
                  children: [
                    Icon(
                      values[e.key] ?? false
                          ? Prime29Icons.checkCircleFill
                          : Prime29Icons.checkCircle,
                      color: values[e.key] ?? false ? c.basil : c.inkSubtle,
                    ),
                    SizedBox(width: s.s3),
                    Expanded(child: Text(e.value, style: context.text.bodyL)),
                    if (e.key == 'payouts')
                      Text(
                        'Needed to take card payments',
                        style: context.text.bodyS.copyWith(color: c.inkMuted),
                      ),
                  ],
                ),
              ),
            if (!pending) ...[
              SizedBox(height: s.s3),
              PrimaryButton(
                label: 'Submit for review',
                loading: _busy,
                onPressed: ready && !_busy ? _submit : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
