import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/admin/presentation/admin_screen.dart';
import 'package:merchant/features/auth/presentation/sign_in_screen.dart';
import 'package:merchant/features/customers/presentation/customers_screen.dart';
import 'package:merchant/features/menu/presentation/menu_screen.dart';
import 'package:merchant/features/more/presentation/more_screen.dart';
import 'package:merchant/features/onboarding/presentation/onboarding_screen.dart';
import 'package:merchant/features/orders/presentation/board_screen.dart';
import 'package:merchant/features/reports/presentation/reports_screen.dart';
import 'package:merchant/features/shell/presentation/merchant_shell.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'router.g.dart';

/// Signed out → sign in. Signed in with no store (or a store without a
/// location yet) → setup wizard. Otherwise the board.
String? merchantRedirect({
  required String location,
  required bool signedIn,
  required AsyncValue<List<Object?>> places,
  required bool hasLocation,
  bool isAdmin = false,
}) {
  if (!signedIn) return location == '/sign-in' ? null : '/sign-in';
  // /admin checks the platform_admin claim itself (and SQL re-checks).
  if (location.startsWith('/admin')) return isAdmin ? null : '/orders';
  if (!places.hasValue) return null;
  if (isAdmin && places.value!.isEmpty && location == '/sign-in') {
    return '/admin';
  }
  final setup = places.value!.isEmpty || !hasLocation;
  if (setup && location != '/setup') return '/setup';
  if (location == '/sign-in' || location == '/') return '/orders';
  return null;
}

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final refresh = ValueNotifier(0);
  ref
    ..listen(currentUserProvider, (_, _) => refresh.value++)
    ..listen(workplacesProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);
  return GoRouter(
    initialLocation: '/orders',
    refreshListenable: refresh,
    routes: $appRoutes,
    redirect: (context, state) => merchantRedirect(
      location: state.matchedLocation,
      signedIn: ref.read(currentUserProvider) != null,
      places: ref.read(workplacesProvider),
      hasLocation: ref.read(workplaceProvider)?.locationId != null,
      isAdmin:
          ref.read(currentUserProvider) != null &&
          ref.read(adminRepositoryProvider).isPlatformAdmin,
    ),
  );
}

@TypedGoRoute<SignInRoute>(path: '/sign-in')
class SignInRoute extends GoRouteData with $SignInRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SignInScreen();
}

/// Restaurant onboarding wizard (PRD §5.2).
@TypedGoRoute<SetupRoute>(path: '/setup')
class SetupRoute extends GoRouteData with $SetupRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const OnboardingScreen();
}

@TypedStatefulShellRoute<MerchantShellRoute>(
  branches: [
    TypedStatefulShellBranch<OrdersBranch>(
      routes: [TypedGoRoute<OrdersRoute>(path: '/orders')],
    ),
    TypedStatefulShellBranch<MenuBranch>(
      routes: [TypedGoRoute<MenuRoute>(path: '/menu')],
    ),
    TypedStatefulShellBranch<CustomersBranch>(
      routes: [TypedGoRoute<CustomersRoute>(path: '/customers')],
    ),
    TypedStatefulShellBranch<ReportsBranch>(
      routes: [TypedGoRoute<ReportsRoute>(path: '/reports')],
    ),
    TypedStatefulShellBranch<MoreBranch>(
      routes: [TypedGoRoute<MoreRoute>(path: '/more')],
    ),
  ],
)
class MerchantShellRoute extends StatefulShellRouteData {
  const new();

  @override
  Widget builder(
    BuildContext context,
    GoRouterState state,
    StatefulNavigationShell navigationShell,
  ) => MerchantShell(shell: navigationShell);
}

class OrdersBranch extends StatefulShellBranchData {
  const new();
}

class MenuBranch extends StatefulShellBranchData {
  const new();
}

class CustomersBranch extends StatefulShellBranchData {
  const new();
}

class ReportsBranch extends StatefulShellBranchData {
  const new();
}

class MoreBranch extends StatefulShellBranchData {
  const new();
}

class OrdersRoute extends GoRouteData with $OrdersRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const BoardScreen();
}

class MenuRoute extends GoRouteData with $MenuRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) => const MenuScreen();
}

class MoreRoute extends GoRouteData with $MoreRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) => const MoreScreen();
}

class CustomersRoute extends GoRouteData with $CustomersRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const CustomersScreen();
}

class ReportsRoute extends GoRouteData with $ReportsRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ReportsScreen();
}

/// Prime29 platform admin (PRD §9).
@TypedGoRoute<AdminRoute>(path: '/admin')
class AdminRoute extends GoRouteData with $AdminRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const AdminScreen();
}
