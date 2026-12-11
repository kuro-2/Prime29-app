import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/auth/presentation/pin_pad.dart';
import 'package:merchant/features/orders/application/board_providers.dart';
import 'package:merchant/features/orders/presentation/board_alarm.dart';
import 'package:merchant/features/orders/presentation/store_controls.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Signed-in frame (DESIGN §9): SideNav on tablet/web, bottom nav on
/// phones, top bar with location switcher, store status and who's using
/// the device.
class MerchantShell extends ConsumerWidget {
  const new({required this.shell, super.key});

  final StatefulNavigationShell shell;

  static const sideNavBreakpoint = 720.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= sideNavBreakpoint;
    final newCount = ref.watch(unacknowledgedProvider).length;
    final manager = canManage(ref.watch(effectiveRoleProvider));
    // (branch index, destination). Customers & Reports are manager+.
    final tabs = <(int, NavDestination)>[
      (
        0,
        NavDestination(
          label: 'Orders',
          icon: Prime29Icons.orders,
          badge: newCount == 0 ? null : newCount,
        ),
      ),
      (1, const NavDestination(label: 'Menu', icon: Prime29Icons.food)),
      if (manager) ...[
        (
          2,
          const NavDestination(
            label: 'Customers',
            icon: Prime29Icons.customers,
          ),
        ),
        (3, const NavDestination(label: 'Reports', icon: Prime29Icons.reports)),
      ],
      (4, const NavDestination(label: 'More', icon: Prime29Icons.settings)),
    ];
    final destinations = [for (final (_, d) in tabs) d];
    final selected = tabs
        .indexWhere((t) => t.$1 == shell.currentIndex)
        .clamp(0, tabs.length - 1);

    void goBranch(int branch) =>
        shell.goBranch(branch, initialLocation: branch == shell.currentIndex);
    void go(int i) => goBranch(tabs[i].$1);

    final body = BoardAlarm(
      onBoard: shell.currentIndex == 0,
      onView: (id) {
        ref.read(selectedOrderIdProvider.notifier).select(id);
        goBranch(0);
      },
      child: Column(
        children: [
          const _TopBar(),
          Expanded(child: shell),
        ],
      ),
    );

    if (wide) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              SideNav(
                destinations: destinations,
                selectedIndex: selected,
                onSelected: go,
                collapsed: width < 1100,
              ),
              Expanded(child: body),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(bottom: false, child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: go,
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: Badge(
                isLabelVisible: d.badge != null,
                label: Text('${d.badge ?? ''}'),
                child: Icon(d.icon),
              ),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final c = context.tokens;
    final places = ref.watch(workplacesProvider).value ?? const <WorkPlace>[];
    final current = ref.watch(workplaceProvider);
    final actingAs = ref.watch(actingAsProvider);
    final email = ref.watch(currentUserProvider)?.email ?? '';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: s.s4, vertical: s.s2),
        child: Row(
          children: [
            Flexible(
              child: places.length <= 1
                  ? Text(
                      _placeLabel(current),
                      style: context.text.titleS,
                      overflow: TextOverflow.ellipsis,
                    )
                  : PopupMenuButton<String>(
                      tooltip: 'Switch location',
                      onSelected: (id) => unawaited(
                        ref
                            .read(selectedLocationIdProvider.notifier)
                            .select(id),
                      ),
                      itemBuilder: (_) => [
                        for (final p in places)
                          if (p.locationId != null)
                            PopupMenuItem(
                              value: p.locationId,
                              child: Text(_placeLabel(p)),
                            ),
                      ],
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              _placeLabel(current),
                              style: context.text.titleS,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Prime29Icons.chevronDown),
                        ],
                      ),
                    ),
            ),
            SizedBox(width: s.s3),
            const StoreStatusButton(),
            const Spacer(),
            Tooltip(
              message: 'Switch user with a PIN',
              child: TextButton.icon(
                onPressed: () => unawaited(showPinSwitch(context, ref)),
                icon: const Icon(Prime29Icons.lock),
                label: Text(
                  actingAs?.name ?? (email.isEmpty ? 'Team' : email),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _placeLabel(WorkPlace? p) {
    if (p == null) return 'Prime29';
    final loc = p.locationName;
    return loc == null ? p.restaurantName : '${p.restaurantName} · $loc';
  }
}
