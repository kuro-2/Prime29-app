import 'dart:async';

import 'package:customer/app/router.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/discovery/application/discovery_providers.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Where the fly-to-bag animation lands (the shell's bag bar).
final GlobalKey<State<StatefulWidget>> cartBarKey = GlobalKey(
  debugLabel: 'cart-bar',
);

/// The bag bar on pushed menu pages, which sit above the shell.
final GlobalKey<State<StatefulWidget>> menuBagKey = GlobalKey(
  debugLabel: 'menu-bag',
);

/// Bottom tabs from the design: Menu, Bag, Orders, Rewards, Account, with
/// the plum bag bar above them whenever the bag has items.
///
/// Shell branches are Home (0), Search (1), Orders (2), Rewards (3); Bag
/// and Account are pushed screens, so their tabs push instead of switching.
class MainShell extends ConsumerWidget {
  const new({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cart = ref.watch(cartControllerProvider);
    final c = context.tokens;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final selected = switch (shell.currentIndex) {
      2 => 2,
      3 => 3,
      _ => 0,
    };
    final count = cart?.itemCount ?? 0;

    void onTap(int i) {
      Prime29Haptics.selection();
      switch (i) {
        case 0:
          shell.goBranch(0, initialLocation: shell.currentIndex == 0);
        case 1:
          unawaited(const CartRoute().push<void>(context));
        case 2:
          shell.goBranch(2, initialLocation: shell.currentIndex == 2);
        case 3:
          shell.goBranch(3, initialLocation: shell.currentIndex == 3);
        case 4:
          unawaited(const AccountRoute().push<void>(context));
      }
    }

    return Scaffold(
      body: shell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: context.reduceMotion
                ? Duration.zero
                : context.motion.base.duration,
            curve: context.motion.base.curve,
            child: cart == null || cart.isEmpty
                ? const SizedBox(width: double.infinity)
                : AppBagBar(cart: cart, barKey: cartBarKey),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: onTap,
              // iOS: tinted icon only; Android: blush pill behind it.
              indicatorColor: ios ? Colors.transparent : c.blush,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Prime29Icons.menu),
                  label: l.navHome,
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: count > 0,
                    backgroundColor: c.magenta,
                    textColor: c.onMagenta,
                    label: Text('$count'),
                    child: const Icon(Prime29Icons.bag),
                  ),
                  label: l.navBag,
                ),
                NavigationDestination(
                  icon: const Icon(Prime29Icons.orders),
                  label: l.navOrders,
                ),
                NavigationDestination(
                  icon: const Icon(Prime29Icons.rewards),
                  label: l.navRewards,
                ),
                NavigationDestination(
                  icon: const Icon(Prime29Icons.account),
                  label: l.navAccount,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bag bar with a nudge toward the restaurant's next offer threshold
/// ("Add $3.01 to unlock Free fries"). The amounts are estimates; the
/// server decides what applies at checkout.
class AppBagBar extends ConsumerWidget {
  const new({required this.cart, required this.barKey, super.key});

  final Cart cart;
  final GlobalKey barKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtotal = cart.subtotalEstimateCents;
    final offers = ref.watch(activeOffersProvider).value ?? const [];
    final next =
        offers
            .where(
              (o) =>
                  o.restaurantId == cart.restaurantId &&
                  o.minSubtotalCents > subtotal,
            )
            .toList()
          ..sort((a, b) => a.minSubtotalCents.compareTo(b.minSubtotalCents));
    final goal = next.isEmpty ? null : next.first;
    final items = '${cart.itemCount} item${cart.itemCount == 1 ? '' : 's'}';
    return BagBar(
      barKey: barKey,
      total: Money(subtotal).format(),
      message: goal == null
          ? '$items from ${cart.restaurantName}'
          : 'Add ${Money(goal.minSubtotalCents - subtotal).format()} '
                'to unlock ${goal.name}',
      progress: goal == null ? null : subtotal / goal.minSubtotalCents,
      onTap: () => const CartRoute().push<void>(context),
    );
  }
}
