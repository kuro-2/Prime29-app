import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/auth/presentation/pin_pad.dart';
import 'package:merchant/features/integrations/presentation/toast_page.dart';
import 'package:merchant/features/loyalty/presentation/loyalty_page.dart';
import 'package:merchant/features/onboarding/presentation/go_live_card.dart';
import 'package:merchant/features/orders/application/board_providers.dart';
import 'package:merchant/features/promotions/presentation/promotions_page.dart';
import 'package:merchant/features/reports/presentation/payouts_page.dart';
import 'package:merchant/features/settings/presentation/settings_pages.dart';
import 'package:merchant/features/settings/presentation/zones_page.dart';
import 'package:merchant/features/support/presentation/reviews_page.dart';
import 'package:merchant/features/support/presentation/support_page.dart';
import 'package:merchant/features/team/presentation/team_page.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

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
                if (canManage(role) && place?.locationId != null) ...[
                  const SectionHeader(title: 'Store'),
                  card([
                    for (final (icon, title, subtitle, page)
                        in <(IconData, String, String, Widget)>[
                          (
                            Prime29Icons.clock,
                            'Hours',
                            'Regular hours, holidays and special days',
                            const HoursSettings(),
                          ),
                          (
                            Prime29Icons.settings,
                            'Ordering',
                            'Delivery, pickup, prep time, busy limits, tips',
                            const OrderingSettings(),
                          ),
                          (
                            Prime29Icons.coins,
                            'Fees',
                            'Service, small-order and packaging fees',
                            const FeesSettings(),
                          ),
                          (
                            Prime29Icons.delivery,
                            'Delivery zones',
                            'Where you deliver, fees and courier service',
                            const ZonesSettings(),
                          ),
                          (
                            Prime29Icons.promotions,
                            'Promotions',
                            'Offer codes, automatic deals and results',
                            const PromotionsSettings(),
                          ),
                          (
                            Prime29Icons.rewards,
                            'Loyalty',
                            'Points, tiers, rewards, members',
                            const LoyaltySettings(),
                          ),
                          (
                            Prime29Icons.print,
                            'Toast POS',
                            'Send orders to Toast, menu sync, health',
                            const ToastSettings(),
                          ),
                        ])
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(icon),
                        title: Text(title),
                        subtitle: Text(subtitle),
                        trailing: const Icon(Prime29Icons.chevronRight),
                        onTap: () =>
                            unawaited(SettingsPage.push(context, title, page)),
                      ),
                  ]),
                ],
                if (canManage(role) && place != null) ...[
                  const SectionHeader(title: 'Guests & team'),
                  card([
                    for (final (icon, title, subtitle, page)
                        in <(IconData, String, String, Widget)>[
                          (
                            Prime29Icons.reviews,
                            'Reviews',
                            'Ratings and comments from guests',
                            const ReviewsPage(),
                          ),
                          (
                            Prime29Icons.support,
                            'Support requests',
                            'Missing or wrong items: refund, points, reply',
                            const SupportPage(),
                          ),
                          (
                            Prime29Icons.customers,
                            'Team & PINs',
                            'Invite staff, roles, locations, PINs',
                            const TeamPage(),
                          ),
                          (
                            Prime29Icons.note,
                            'Activity log',
                            'Refunds, price changes, points, team changes',
                            const ActivityLogPage(),
                          ),
                        ])
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(icon),
                        title: Text(title),
                        subtitle: Text(subtitle),
                        trailing: const Icon(Prime29Icons.chevronRight),
                        onTap: () =>
                            unawaited(SettingsPage.push(context, title, page)),
                      ),
                  ]),
                ],
                if (ref.watch(adminRepositoryProvider).isPlatformAdmin)
                  Padding(
                    padding: EdgeInsets.only(bottom: s.s4),
                    child: SecondaryButton(
                      label: 'Prime29 admin',
                      onPressed: () => context.go('/admin'),
                    ),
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
                      subtitle: const Text(
                        'Payout history and your Stripe account.',
                      ),
                      trailing: const Icon(Prime29Icons.chevronRight),
                      onTap: () => unawaited(
                        SettingsPage.push(
                          context,
                          'Payouts',
                          const PayoutsPage(),
                        ),
                      ),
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
