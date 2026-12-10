import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/auth/presentation/pin_pad.dart';
import 'package:merchant/features/onboarding/presentation/go_live_card.dart';
import 'package:merchant/features/orders/application/board_providers.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Device + account settings and the go-live checklist.
class MoreScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final place = ref.watch(workplaceProvider);
    final role = ref.watch(effectiveRoleProvider);
    final prefs = ref.watch(boardPrefsProvider);
    final notifier = ref.read(boardPrefsProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);

    Widget card(List<Widget> children) => Padding(
      padding: EdgeInsets.only(bottom: s.s4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.tokens.surface,
          borderRadius: context.radius.rL,
          border: Border.all(color: context.tokens.line),
        ),
        child: Padding(
          padding: EdgeInsets.all(s.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );

    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: s.maxContentWidth / 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (place != null &&
                    place.restaurantStatus != 'live' &&
                    role == MemberRole.owner)
                  Padding(
                    padding: EdgeInsets.only(bottom: s.s4),
                    child: GoLiveCard(restaurantId: place.restaurantId),
                  ),
                const SectionHeader(title: 'This device'),
                card([
                  ToggleRow(
                    label: 'New-order chime',
                    help: 'Repeats until someone opens the order.',
                    value: prefs.sound,
                    onChanged: (v) => unawaited(notifier.update(sound: v)),
                  ),
                  if (prefs.sound)
                    Row(
                      children: [
                        const Icon(Prime29Icons.sound),
                        Expanded(
                          child: Slider.adaptive(
                            value: prefs.volume,
                            onChanged: (v) =>
                                unawaited(notifier.update(volume: v)),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final chime = ref.read(chimeProvider);
                            await chime.start(volume: prefs.volume);
                            await Future<void>.delayed(
                              const Duration(seconds: 2),
                            );
                            await chime.stop();
                          },
                          child: const Text('Test'),
                        ),
                      ],
                    ),
                  ToggleRow(
                    label: 'Keep screen awake',
                    help: 'Stops the tablet sleeping during service.',
                    value: prefs.keepAwake,
                    onChanged: (v) => unawaited(notifier.update(keepAwake: v)),
                  ),
                ]),
                const SectionHeader(title: 'You'),
                card([
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Prime29Icons.lock),
                    title: const Text('Set my PIN'),
                    subtitle: const Text(
                      'Switch to yourself on a shared tablet.',
                    ),
                    onTap: () => unawaited(showSetPin(context, ref)),
                  ),
                  if (role == MemberRole.owner && place != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Prime29Icons.coins),
                      title: const Text('Payouts'),
                      subtitle: const Text('Open your Stripe Express account.'),
                      onTap: () async {
                        final res = await ref
                            .read(merchantRepositoryProvider)
                            .payoutsLink(place.restaurantId, dashboard: true);
                        final url = res.valueOrNull;
                        if (url == null) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                res.failureOrNull?.message ??
                                    "We couldn't open payouts.",
                              ),
                            ),
                          );
                          return;
                        }
                        await launchUrl(
                          Uri.parse(url),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                    ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Prime29Icons.signOut),
                    title: const Text('Sign out'),
                    onTap: () async {
                      ref.read(actingAsProvider.notifier).set(null);
                      await ref.read(authRepositoryProvider).signOut();
                    },
                  ),
                ]),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
