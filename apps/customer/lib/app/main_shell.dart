import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// The five tabs of the design: Home, Reserve, Order, The Edit, The Cut.
class MainShell extends ConsumerWidget {
  const new({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(
      cartControllerProvider.select((c) => c?.itemCount ?? 0),
    );
    final member = ref.watch(isMemberProvider);
    final index = shell.currentIndex;
    return PopScope(
      // Android back on a tab returns Home before leaving the app.
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(0);
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: PcdNavBar(
          index: index,
          onSelect: (i) =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
          items: [
            const PcdNavItem(label: 'Home', icon: Prime29Icons.home),
            const PcdNavItem(label: 'Reserve', icon: Prime29Icons.calendar),
            PcdNavItem(
              label: 'Order',
              icon: Prime29Icons.bag,
              badge: count == 0 ? null : count,
            ),
            const PcdNavItem(label: 'The Edit', icon: Prime29Icons.note),
            PcdNavItem(
              label: 'The Cut',
              cutTile: true,
              trailingIcon: member ? Prime29Icons.diamondFill : null,
            ),
          ],
        ),
      ),
    );
  }
}
