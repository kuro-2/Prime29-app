import 'package:customer/app/router.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Where the fly-to-cart animation lands.
final GlobalKey<State<StatefulWidget>> cartBarKey = GlobalKey(
  debugLabel: 'cart-bar',
);

/// Bottom tabs — Home, Search, Orders, Rewards — with the floating cart bar
/// above them whenever the cart has items (DESIGN.md §8).
class MainShell extends ConsumerWidget {
  const new({required this.shell, super.key});

  final StatefulNavigationShell shell;

  static List<(IconData, IconData, String)> _tabs(AppLocalizations l) => [
    (Prime29Icons.home, Prime29Icons.homeFill, l.navHome),
    (Prime29Icons.search, Prime29Icons.searchFill, l.navSearch),
    (Prime29Icons.orders, Prime29Icons.ordersFill, l.navOrders),
    (Prime29Icons.rewards, Prime29Icons.rewardsFill, l.navRewards),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartControllerProvider);
    return Scaffold(
      body: shell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: context.motion.base.duration,
            curve: context.motion.base.curve,
            child: cart == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: EdgeInsets.fromLTRB(
                      context.space.s4,
                      context.space.s2,
                      context.space.s4,
                      context.space.s2,
                    ),
                    child: FloatingCartBar(
                      key: cartBarKey,
                      itemCount: cart.itemCount,
                      totalCents: cart.subtotalEstimateCents,
                      formatTotal: (c) => Money(c).format(),
                      onTap: () => const CartRoute().push<void>(context),
                    ),
                  ),
          ),
          NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (i) {
              Prime29Haptics.selection();
              shell.goBranch(i, initialLocation: i == shell.currentIndex);
            },
            destinations: [
              for (final (icon, selected, label) in _tabs(
                AppLocalizations.of(context),
              ))
                NavigationDestination(
                  icon: Icon(icon),
                  selectedIcon: Icon(selected),
                  label: label,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
