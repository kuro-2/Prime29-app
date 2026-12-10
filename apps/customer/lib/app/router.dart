import 'package:customer/app/main_shell.dart';
import 'package:customer/features/account/presentation/account_screen.dart';
import 'package:customer/features/auth/presentation/sign_in_screen.dart';
import 'package:customer/features/cart/presentation/cart_screen.dart';
import 'package:customer/features/checkout/presentation/checkout_screen.dart';
import 'package:customer/features/home/presentation/home_screen.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/location/presentation/welcome_screen.dart';
import 'package:customer/features/orders/presentation/order_screen.dart';
import 'package:customer/features/orders/presentation/orders_screen.dart';
import 'package:customer/features/orders/presentation/receipt_screen.dart';
import 'package:customer/features/restaurant/presentation/restaurant_screen.dart';
import 'package:customer/features/rewards/presentation/rewards_screen.dart';
import 'package:customer/features/search/presentation/search_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'router.g.dart';

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  // First run: no address yet → welcome. Never a sign-up wall.
  final hasAddress = ref.read(fulfillmentProvider).hasAddress;
  return GoRouter(
    initialLocation: hasAddress ? const HomeRoute().location : '/welcome',
    routes: $appRoutes,
  );
}

@TypedGoRoute<WelcomeRoute>(path: '/welcome')
class WelcomeRoute extends GoRouteData with $WelcomeRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const WelcomeScreen();
}

@TypedStatefulShellRoute<MainShellRoute>(
  branches: [
    TypedStatefulShellBranch<HomeBranch>(
      routes: [TypedGoRoute<HomeRoute>(path: '/')],
    ),
    TypedStatefulShellBranch<SearchBranch>(
      routes: [TypedGoRoute<SearchRoute>(path: '/search')],
    ),
    TypedStatefulShellBranch<OrdersBranch>(
      routes: [TypedGoRoute<OrdersRoute>(path: '/orders')],
    ),
    TypedStatefulShellBranch<RewardsBranch>(
      routes: [TypedGoRoute<RewardsRoute>(path: '/rewards')],
    ),
  ],
)
class MainShellRoute extends StatefulShellRouteData {
  const new();

  @override
  Widget builder(
    BuildContext context,
    GoRouterState state,
    StatefulNavigationShell navigationShell,
  ) => MainShell(shell: navigationShell);
}

class HomeBranch extends StatefulShellBranchData {
  const new();
}

class SearchBranch extends StatefulShellBranchData {
  const new();
}

class OrdersBranch extends StatefulShellBranchData {
  const new();
}

class RewardsBranch extends StatefulShellBranchData {
  const new();
}

class HomeRoute extends GoRouteData with $HomeRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) => const HomeScreen();
}

class SearchRoute extends GoRouteData with $SearchRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SearchScreen();
}

class OrdersRoute extends GoRouteData with $OrdersRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const OrdersScreen();
}

class RewardsRoute extends GoRouteData with $RewardsRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const RewardsScreen();
}

/// Restaurant page; `item` opens that item's sheet on arrival (search).
@TypedGoRoute<RestaurantRoute>(path: '/r/:slug')
class RestaurantRoute extends GoRouteData with $RestaurantRoute {
  const new({required this.slug, this.item});

  final String slug;
  final String? item;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      RestaurantScreen(slug: slug, openItemId: item);
}

/// Cart: full-screen sheet (slides up on iOS and Android).
@TypedGoRoute<CartRoute>(path: '/cart')
class CartRoute extends GoRouteData with $CartRoute {
  const new();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      const MaterialPage(fullscreenDialog: true, child: CartScreen());
}

@TypedGoRoute<CheckoutRoute>(path: '/checkout')
class CheckoutRoute extends GoRouteData with $CheckoutRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const CheckoutScreen();
}

/// One order: confirmation and live tracking.
@TypedGoRoute<OrderRoute>(path: '/order/:id')
class OrderRoute extends GoRouteData with $OrderRoute {
  const new({required this.id, this.placed = false});

  final String id;

  /// True right after checkout (plays the confirmation moment).
  final bool placed;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      OrderScreen(orderId: id, justPlaced: placed);
}

/// A paper-style receipt for an order.
@TypedGoRoute<ReceiptRoute>(path: '/receipt/:id')
class ReceiptRoute extends GoRouteData with $ReceiptRoute {
  const new({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ReceiptScreen(orderId: id);
}

/// Sign in; returns `true` to the caller on success.
@TypedGoRoute<SignInRoute>(path: '/sign-in')
class SignInRoute extends GoRouteData with $SignInRoute {
  const new({this.reason});

  /// Shown under the title, e.g. "Sign in to check out".
  final String? reason;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      MaterialPage(fullscreenDialog: true, child: SignInScreen(reason: reason));
}

@TypedGoRoute<AccountRoute>(path: '/account')
class AccountRoute extends GoRouteData with $AccountRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const AccountScreen();
}
