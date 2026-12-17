// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'router.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $mainShellRoute,
  $restaurantRoute,
  $cartRoute,
  $checkoutRoute,
  $orderRoute,
  $ordersRoute,
  $receiptRoute,
  $signInRoute,
  $accountRoute,
  $conciergeRoute,
  $walletRoute,
  $activateRoute,
  $bookRoute,
  $bookedRoute,
  $reservationsRoute,
  $socialsRoute,
  $privateEventsRoute,
];

RouteBase get $mainShellRoute => StatefulShellRouteData.$route(
  factory: $MainShellRouteExtension._fromState,
  branches: [
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/',
          hasOverriddenOnExit: false,
          factory: $HomeRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/reserve',
          hasOverriddenOnExit: false,
          factory: $ReserveRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/menu',
          hasOverriddenOnExit: false,
          factory: $OrderTabRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/edit',
          hasOverriddenOnExit: false,
          factory: $EditRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/cut',
          hasOverriddenOnExit: false,
          factory: $CutRoute._fromState,
        ),
      ],
    ),
  ],
);

extension $MainShellRouteExtension on MainShellRoute {
  static MainShellRoute _fromState(GoRouterState state) =>
      const MainShellRoute();
}

mixin $HomeRoute on GoRouteData {
  static HomeRoute _fromState(GoRouterState state) => const HomeRoute();

  @override
  String get location => GoRouteData.$location('/');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ReserveRoute on GoRouteData {
  static ReserveRoute _fromState(GoRouterState state) =>
      ReserveRoute(tab: state.uri.queryParameters['tab']);

  ReserveRoute get _self => this as ReserveRoute;

  @override
  String get location => GoRouteData.$location(
    '/reserve',
    queryParams: {if (_self.tab != null) 'tab': _self.tab},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $OrderTabRoute on GoRouteData {
  static OrderTabRoute _fromState(GoRouterState state) => OrderTabRoute(
    r: state.uri.queryParameters['r'],
    item: state.uri.queryParameters['item'],
    mode: state.uri.queryParameters['mode'],
  );

  OrderTabRoute get _self => this as OrderTabRoute;

  @override
  String get location => GoRouteData.$location(
    '/menu',
    queryParams: {
      if (_self.r != null) 'r': _self.r,
      if (_self.item != null) 'item': _self.item,
      if (_self.mode != null) 'mode': _self.mode,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $EditRoute on GoRouteData {
  static EditRoute _fromState(GoRouterState state) => const EditRoute();

  @override
  String get location => GoRouteData.$location('/edit');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CutRoute on GoRouteData {
  static CutRoute _fromState(GoRouterState state) => const CutRoute();

  @override
  String get location => GoRouteData.$location('/cut');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $restaurantRoute => GoRouteData.$route(
  path: '/r/:slug',
  hasOverriddenOnExit: false,
  factory: $RestaurantRoute._fromState,
);

mixin $RestaurantRoute on GoRouteData {
  static RestaurantRoute _fromState(GoRouterState state) => RestaurantRoute(
    slug: state.pathParameters['slug']!,
    item: state.uri.queryParameters['item'],
  );

  RestaurantRoute get _self => this as RestaurantRoute;

  @override
  String get location => GoRouteData.$location(
    '/r/${Uri.encodeComponent(_self.slug)}',
    queryParams: {if (_self.item != null) 'item': _self.item},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $cartRoute => GoRouteData.$route(
  path: '/cart',
  hasOverriddenOnExit: false,
  factory: $CartRoute._fromState,
);

mixin $CartRoute on GoRouteData {
  static CartRoute _fromState(GoRouterState state) => const CartRoute();

  @override
  String get location => GoRouteData.$location('/cart');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $checkoutRoute => GoRouteData.$route(
  path: '/checkout',
  hasOverriddenOnExit: false,
  factory: $CheckoutRoute._fromState,
);

mixin $CheckoutRoute on GoRouteData {
  static CheckoutRoute _fromState(GoRouterState state) => const CheckoutRoute();

  @override
  String get location => GoRouteData.$location('/checkout');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $orderRoute => GoRouteData.$route(
  path: '/order/:id',
  hasOverriddenOnExit: false,
  factory: $OrderRoute._fromState,
);

mixin $OrderRoute on GoRouteData {
  static OrderRoute _fromState(GoRouterState state) => OrderRoute(
    id: state.pathParameters['id']!,
    placed:
        _$convertMapValue(
          'placed',
          state.uri.queryParameters,
          _$boolConverter,
        ) ??
        false,
  );

  OrderRoute get _self => this as OrderRoute;

  @override
  String get location => GoRouteData.$location(
    '/order/${Uri.encodeComponent(_self.id)}',
    queryParams: {if (_self.placed != false) 'placed': _self.placed.toString()},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

T? _$convertMapValue<T>(
  String key,
  Map<String, String> map,
  T? Function(String) converter,
) {
  final value = map[key];
  return value == null ? null : converter(value);
}

bool _$boolConverter(String value) {
  switch (value) {
    case 'true':
      return true;
    case 'false':
      return false;
    default:
      throw UnsupportedError('Cannot convert "$value" into a bool.');
  }
}

RouteBase get $ordersRoute => GoRouteData.$route(
  path: '/orders',
  hasOverriddenOnExit: false,
  factory: $OrdersRoute._fromState,
);

mixin $OrdersRoute on GoRouteData {
  static OrdersRoute _fromState(GoRouterState state) => const OrdersRoute();

  @override
  String get location => GoRouteData.$location('/orders');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $receiptRoute => GoRouteData.$route(
  path: '/receipt/:id',
  hasOverriddenOnExit: false,
  factory: $ReceiptRoute._fromState,
);

mixin $ReceiptRoute on GoRouteData {
  static ReceiptRoute _fromState(GoRouterState state) =>
      ReceiptRoute(id: state.pathParameters['id']!);

  ReceiptRoute get _self => this as ReceiptRoute;

  @override
  String get location =>
      GoRouteData.$location('/receipt/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $signInRoute => GoRouteData.$route(
  path: '/sign-in',
  hasOverriddenOnExit: false,
  factory: $SignInRoute._fromState,
);

mixin $SignInRoute on GoRouteData {
  static SignInRoute _fromState(GoRouterState state) =>
      SignInRoute(reason: state.uri.queryParameters['reason']);

  SignInRoute get _self => this as SignInRoute;

  @override
  String get location => GoRouteData.$location(
    '/sign-in',
    queryParams: {if (_self.reason != null) 'reason': _self.reason},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $accountRoute => GoRouteData.$route(
  path: '/account',
  hasOverriddenOnExit: false,
  factory: $AccountRoute._fromState,
);

mixin $AccountRoute on GoRouteData {
  static AccountRoute _fromState(GoRouterState state) => const AccountRoute();

  @override
  String get location => GoRouteData.$location('/account');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $conciergeRoute => GoRouteData.$route(
  path: '/concierge',
  hasOverriddenOnExit: false,
  factory: $ConciergeRoute._fromState,
);

mixin $ConciergeRoute on GoRouteData {
  static ConciergeRoute _fromState(GoRouterState state) =>
      ConciergeRoute(ask: state.uri.queryParameters['ask']);

  ConciergeRoute get _self => this as ConciergeRoute;

  @override
  String get location => GoRouteData.$location(
    '/concierge',
    queryParams: {if (_self.ask != null) 'ask': _self.ask},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $walletRoute => GoRouteData.$route(
  path: '/wallet',
  hasOverriddenOnExit: false,
  factory: $WalletRoute._fromState,
);

mixin $WalletRoute on GoRouteData {
  static WalletRoute _fromState(GoRouterState state) => const WalletRoute();

  @override
  String get location => GoRouteData.$location('/wallet');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $activateRoute => GoRouteData.$route(
  path: '/activate',
  hasOverriddenOnExit: false,
  factory: $ActivateRoute._fromState,
);

mixin $ActivateRoute on GoRouteData {
  static ActivateRoute _fromState(GoRouterState state) => const ActivateRoute();

  @override
  String get location => GoRouteData.$location('/activate');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $bookRoute => GoRouteData.$route(
  path: '/book/:venue',
  hasOverriddenOnExit: false,
  factory: $BookRoute._fromState,
);

mixin $BookRoute on GoRouteData {
  static BookRoute _fromState(GoRouterState state) => BookRoute(
    venue: state.pathParameters['venue']!,
    party: state.uri.queryParameters['party'],
  );

  BookRoute get _self => this as BookRoute;

  @override
  String get location => GoRouteData.$location(
    '/book/${Uri.encodeComponent(_self.venue)}',
    queryParams: {if (_self.party != null) 'party': _self.party},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $bookedRoute => GoRouteData.$route(
  path: '/booked/:id',
  hasOverriddenOnExit: false,
  factory: $BookedRoute._fromState,
);

mixin $BookedRoute on GoRouteData {
  static BookedRoute _fromState(GoRouterState state) =>
      BookedRoute(id: state.pathParameters['id']!);

  BookedRoute get _self => this as BookedRoute;

  @override
  String get location =>
      GoRouteData.$location('/booked/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $reservationsRoute => GoRouteData.$route(
  path: '/reservations',
  hasOverriddenOnExit: false,
  factory: $ReservationsRoute._fromState,
);

mixin $ReservationsRoute on GoRouteData {
  static ReservationsRoute _fromState(GoRouterState state) =>
      const ReservationsRoute();

  @override
  String get location => GoRouteData.$location('/reservations');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $socialsRoute => GoRouteData.$route(
  path: '/socials',
  hasOverriddenOnExit: false,
  factory: $SocialsRoute._fromState,
);

mixin $SocialsRoute on GoRouteData {
  static SocialsRoute _fromState(GoRouterState state) => const SocialsRoute();

  @override
  String get location => GoRouteData.$location('/socials');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $privateEventsRoute => GoRouteData.$route(
  path: '/private-events',
  hasOverriddenOnExit: false,
  factory: $PrivateEventsRoute._fromState,
);

mixin $PrivateEventsRoute on GoRouteData {
  static PrivateEventsRoute _fromState(GoRouterState state) =>
      const PrivateEventsRoute();

  @override
  String get location => GoRouteData.$location('/private-events');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(router)
final routerProvider = RouterProvider._();

final class RouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  RouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routerHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return router(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$routerHash() => r'834fcb6fdb75a4a6850db80962e6b273f331dbbe';
