import 'package:customer/app/providers.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/location/presentation/address_sheet.dart';
import 'package:customer/features/location/presentation/time_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Delivery | Pickup switch, "Deliver to Home · 214 Oak St ▾" and the time
/// pill (DESIGN.md §8.2 #1, PRD §4.2).
class FulfillmentHeader extends ConsumerWidget {
  const new({this.compact = false, super.key});

  /// Collapsed form (address row only) once Home has scrolled.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(fulfillmentProvider);
    final now = ref.watch(clockProvider)();
    final s = context.space;
    final c = context.tokens;
    final where = f.address == null
        ? 'Choose an address'
        : [?f.addressLabel, f.address!.shortLine].join(' · ');
    final prefix = f.isDelivery ? 'Deliver to ' : 'Pick up near ';
    final when = f.scheduledFor == null
        ? 'ASAP'
        : UsFormat.dayTime(f.scheduledFor!, now: now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!compact) ...[
          SegmentedSwitch<FulfillmentMode>(
            options: const [
              SegmentOption(
                value: FulfillmentMode.delivery,
                label: 'Delivery',
                icon: Prime29Icons.delivery,
              ),
              SegmentOption(
                value: FulfillmentMode.pickup,
                label: 'Pickup',
                icon: Prime29Icons.bag,
              ),
            ],
            value: f.mode == FulfillmentMode.curbside
                ? FulfillmentMode.pickup
                : f.mode,
            onChanged: ref.read(fulfillmentProvider.notifier).setMode,
          ),
          SizedBox(height: s.s3),
        ],
        Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: '$prefix$where. Change address',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: context.radius.rS,
                  onTap: () => showAddressSheet(context),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: s.touchTarget),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text.rich(
                            TextSpan(
                              text: prefix,
                              style: context.text.bodyM.copyWith(
                                color: c.inkMuted,
                              ),
                              children: [
                                TextSpan(
                                  text: where,
                                  style: context.text.label.copyWith(
                                    color: c.ink,
                                  ),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(Prime29Icons.chevronDown, size: s.s4),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: s.s2),
            Semantics(
              button: true,
              label: 'Order time: $when. Change',
              excludeSemantics: true,
              child: ActionChip(
                avatar: Icon(Prime29Icons.clock, size: s.s4),
                label: Text('$when ▾'),
                onPressed: () => showTimeSheet(context),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
