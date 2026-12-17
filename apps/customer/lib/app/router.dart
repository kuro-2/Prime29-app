import 'package:customer/app/main_shell.dart';
import 'package:customer/features/auth/presentation/sign_in_screen.dart';
import 'package:customer/features/cart/presentation/cart_screen.dart';
import 'package:customer/features/checkout/presentation/checkout_screen.dart';
import 'package:customer/features/concierge/presentation/concierge_screen.dart';
import 'package:customer/features/cut/presentation/activate_screen.dart';
import 'package:customer/features/cut/presentation/cut_screen.dart';
import 'package:customer/features/cut/presentation/profile_screen.dart';
import 'package:customer/features/cut/presentation/wallet_screen.dart';
import 'package:customer/features/edit/presentation/edit_screen.dart';
import 'package:customer/features/home/presentation/home_screen.dart';
import 'package:customer/features/order/presentation/order_tab_screen.dart';
import 'package:customer/features/orders/presentation/order_screen.dart';
import 'package:customer/features/orders/presentation/orders_screen.dart';
import 'package:customer/features/orders/presentation/receipt_screen.dart';
import 'package:customer/features/reserve/presentation/book_screen.dart';
import 'package:customer/features/reserve/presentation/booked_screen.dart';
import 'package:customer/features/reserve/presentation/private_events_screen.dart';
import 'package:customer/features/reserve/presentation/reservations_screen.dart';
import 'package:customer/features/reserve/presentation/reserve_screen.dart';
import 'package:customer/features/reserve/presentation/socials_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'router.g.dart';

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) =>
    GoRouter(initialLocation: const HomeRoute().location, routes: $appRoutes);

@TypedStatefulShellRoute<MainShellRoute>(
  branches: [
    TypedStatefulShellBranch<HomeBranch>(
      routes: [TypedGoRoute<HomeRoute>(path: '/')],
    ),
    TypedStatefulShellBranch<ReserveBranch>(
      routes: [TypedGoRoute<ReserveRoute>(path: '/reserve')],
    ),
    TypedStatefulShellBranch<OrderBranch>(
      routes: [TypedGoRoute<OrderTabRoute>(path: '/menu')],
    ),
    TypedStatefulShellBranch<EditBranch>(
      routes: [TypedGoRoute<EditRoute>(path: '/edit')],
    ),
    TypedStatefulShellBranch<CutBranch>(
      routes: [TypedGoRoute<CutRoute>(path: '/cut')],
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

class ReserveBranch extends StatefulShellBranchData {
  const new();
}

class OrderBranch extends StatefulShellBranchData {
  const new();
}

class EditBranch extends StatefulShellBranchData {
  const new();
}

class CutBranch extends StatefulShellBranchData {
  const new();
}

/// The home reel.
class HomeRoute extends GoRouteData with $HomeRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) => const HomeScreen();
}

/// Reserve: Tables, or Events when [tab] is `events`.
class ReserveRoute extends GoRouteData with $ReserveRoute {
  const new({this.tab});

  final String? tab;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ReserveScreen(events: tab == 'events');
}

/// Order: carry out, delivery or gift card. [r] preselects a restaurant by
/// slug; [item] opens that item's sheet on arrival.
class OrderTabRoute extends GoRouteData with $OrderTabRoute {
  const new({this.r, this.item, this.mode});

  final String? r;
  final String? item;

  /// `gift` opens the Gift Card mode.
  final String? mode;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      OrderTabScreen(slug: r, openItemId: item, giftCard: mode == 'gift');
}

class EditRoute extends GoRouteData with $EditRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) => const EditScreen();
}

class CutRoute extends GoRouteData with $CutRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) => const CutScreen();
}

/// Old restaurant links (push notifications, shared links) open the Order
/// tab with that restaurant chosen.
@TypedGoRoute<RestaurantRoute>(path: '/r/:slug')
class RestaurantRoute extends GoRouteData with $RestaurantRoute {
  const new({required this.slug, this.item});

  final String slug;
  final String? item;

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      OrderTabRoute(r: slug, item: item).location;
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

/// Order history.
@TypedGoRoute<OrdersRoute>(path: '/orders')
class OrdersRoute extends GoRouteData with $OrdersRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const OrdersScreen();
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

/// Profile: details, membership, family, preferences, privacy.
@TypedGoRoute<AccountRoute>(path: '/account')
class AccountRoute extends GoRouteData with $AccountRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ProfileScreen();
}

/// Prima, the AI concierge.
@TypedGoRoute<ConciergeRoute>(path: '/concierge')
class ConciergeRoute extends GoRouteData with $ConciergeRoute {
  const new({this.ask});

  /// A question to send on open.
  final String? ask;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      MaterialPage(fullscreenDialog: true, child: ConciergeScreen(ask: ask));
}

/// Scan & Pay wallet (member code, gift cards, credits).
@TypedGoRoute<WalletRoute>(path: '/wallet')
class WalletRoute extends GoRouteData with $WalletRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const WalletScreen();
}

/// Activate a Cut invitation.
@TypedGoRoute<ActivateRoute>(path: '/activate')
class ActivateRoute extends GoRouteData with $ActivateRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ActivateScreen();
}

/// Book a table at [venue].
@TypedGoRoute<BookRoute>(path: '/book/:venue')
class BookRoute extends GoRouteData with $BookRoute {
  const new({required this.venue, this.party});

  final String venue;
  final String? party;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      BookScreen(venueId: venue, party: party);
}

/// "You're booked."
@TypedGoRoute<BookedRoute>(path: '/booked/:id')
class BookedRoute extends GoRouteData with $BookedRoute {
  const new({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      BookedScreen(bookingId: id);
}

@TypedGoRoute<ReservationsRoute>(path: '/reservations')
class ReservationsRoute extends GoRouteData with $ReservationsRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ReservationsScreen();
}

/// The Cut. Socials RSVP.
@TypedGoRoute<SocialsRoute>(path: '/socials')
class SocialsRoute extends GoRouteData with $SocialsRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SocialsScreen();
}

@TypedGoRoute<PrivateEventsRoute>(path: '/private-events')
class PrivateEventsRoute extends GoRouteData with $PrivateEventsRoute {
  const new();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const PrivateEventsScreen();
}
