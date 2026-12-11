import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/export.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/reports/application/ops_providers.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Recent Stripe payouts plus a link to the Express dashboard (owners).
class PayoutsPage extends ConsumerWidget {
  const new({super.key});

  String _status(String s) => switch (s) {
    'paid' => 'Paid',
    'in_transit' => 'On the way',
    'pending' => 'Pending',
    'failed' => 'Failed',
    'canceled' => 'Canceled',
    _ => s,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final place = ref.watch(workplaceProvider);
    if (ref.watch(effectiveRoleProvider) != MemberRole.owner || place == null) {
      return Padding(
        padding: EdgeInsets.all(s.s5),
        child: const EmptyState(
          title: 'Owners only',
          message: 'Ask the owner to check payouts.',
          icon: Prime29Icons.lock,
        ),
      );
    }
    final now = ref.watch(clockProvider)();
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        SecondaryButton(
          label: 'Open Stripe dashboard',
          onPressed: () async {
            final res = await ref
                .read(merchantRepositoryProvider)
                .payoutsLink(place.restaurantId, dashboard: true);
            if (res.valueOrNull case final url?) {
              await launchUrl(
                Uri.parse(url),
                mode: LaunchMode.externalApplication,
              );
            } else if (context.mounted) {
              showPrime29Snackbar(
                context,
                res.failureOrNull?.message ?? "We couldn't open Stripe.",
              );
            }
          },
        ),
        SizedBox(height: s.s4),
        asyncBody(
          context,
          ref.watch(payoutsProvider),
          onRetry: () => ref.invalidate(payoutsProvider),
          data: (list) => list.isEmpty
              ? const EmptyState(
                  title: 'No payouts yet',
                  message:
                      'Stripe pays out to your bank on a rolling schedule '
                      'once you have sales.',
                  icon: Prime29Icons.coins,
                )
              : Column(
                  children: [
                    for (final p in list)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(Money(p.amountCents).format()),
                        subtitle: Text(
                          'Arrives ${UsFormat.day(p.arrivalDate, now: now)}',
                        ),
                        trailing: Prime29Tag(
                          label: _status(p.status),
                          tone: switch (p.status) {
                            'paid' => Tone.success,
                            'failed' || 'canceled' => Tone.error,
                            _ => Tone.info,
                          },
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
