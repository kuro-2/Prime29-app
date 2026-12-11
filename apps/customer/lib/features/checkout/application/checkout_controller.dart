import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/features/auth/application/auth_controller.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/checkout/application/payment_gateway.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:uuid/uuid.dart';

/// Tip chips (DESIGN.md §8.6): four percentages and "Other".
const tipPercents = [1500, 1800, 2000, 2500];
const otherTipIndex = 4;
const defaultTipIndex = 1;

class CheckoutState {
  const new({
    required this.idempotencyKey,
    this.quote,
    this.token,
    this.loading = true,
    this.loadError,
    this.tipIndex = defaultTipIndex,
    this.customTipCents,
    this.placing = false,
  });

  final String idempotencyKey;
  final Quote? quote;
  final String? token;
  final bool loading;
  final String? loadError;
  final int tipIndex;
  final int? customTipCents;
  final bool placing;

  bool get canPlace =>
      !loading && !placing && token != null && (quote?.canPlace ?? false);

  CheckoutState copyWith({
    String? idempotencyKey,
    Quote? quote,
    String? Function()? token,
    bool? loading,
    String? Function()? loadError,
    int? tipIndex,
    int? Function()? customTipCents,
    bool? placing,
  }) => CheckoutState(
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    quote: quote ?? this.quote,
    token: token != null ? token() : this.token,
    loading: loading ?? this.loading,
    loadError: loadError != null ? loadError() : this.loadError,
    tipIndex: tipIndex ?? this.tipIndex,
    customTipCents: customTipCents != null
        ? customTipCents()
        : this.customTipCents,
    placing: placing ?? this.placing,
  );
}

/// Contact and hand-off details the guest types at checkout.
class CheckoutDetails {
  const new({
    required this.name,
    this.phone = '',
    this.instructions = '',
    this.vehicle = '',
    this.color = '',
  });

  final String name;
  final String phone;
  final String instructions;
  final String vehicle;
  final String color;
}

/// What happened when the guest tapped "Place order".
sealed class PlaceResult {
  const new();
}

final class Placed extends PlaceResult {
  const new({required this.orderId, required this.shortCode});
  final String orderId;
  final String shortCode;
}

final class NeedsReview extends PlaceResult {
  const new({required this.newTotalCents, this.previousTotalCents});
  final int? previousTotalCents;
  final int newTotalCents;
}

final class PlaceProblem extends PlaceResult {
  const new(this.message);
  final String message;
}

final class PaymentDismissed extends PlaceResult {
  const new();
}

/// Checkout: asks the server for the quote, then places and pays.
/// The client never computes the final total.
class CheckoutController extends Notifier<CheckoutState> {
  static const _uuid = Uuid();

  @override
  CheckoutState build() {
    // Re-quote whenever the cart or delivery details change.
    ref
      ..listen(cartControllerProvider, (_, _) => unawaited(refresh()))
      ..listen(fulfillmentProvider, (_, _) => unawaited(refresh()));
    unawaited(Future.microtask(refresh));
    final cart = ref.read(cartControllerProvider);
    if (cart != null && cart.lines.isNotEmpty) {
      ref.read(analyticsProvider).track(AnalyticsEvent.beginCheckout, {
        'restaurant_id': cart.restaurantId,
        'mode': cart.mode.name,
        'items': cart.lines.length,
      });
    }
    return CheckoutState(idempotencyKey: _uuid.v4());
  }

  QuoteRequest? _request() {
    final cart = ref.read(cartControllerProvider);
    if (cart == null || cart.lines.isEmpty) return null;
    final f = ref.read(fulfillmentProvider);
    return QuoteRequest(
      cart: cart.withFulfillment(
        mode: f.mode,
        scheduledFor: f.scheduledFor,
        asap: f.scheduledFor == null,
      ),
      address: f.address,
      tip: switch (state.tipIndex) {
        otherTipIndex => TipChoice.custom(state.customTipCents ?? 0),
        final i => TipChoice.percent(tipPercents[i]),
      },
    );
  }

  int _seq = 0;

  Future<void> refresh() async {
    final request = _request();
    if (request == null) return;
    final seq = ++_seq;
    state = state.copyWith(loading: true, loadError: () => null);
    final res = await ref.read(checkoutRepositoryProvider).quote(request);
    if (seq != _seq || !ref.mounted) return; // a newer quote is on its way
    state = switch (res) {
      Ok(:final value) => state.copyWith(
        quote: value.quote,
        token: () => value.token,
        loading: false,
      ),
      Err(:final failure) => state.copyWith(
        loading: false,
        token: () => null,
        loadError: () => failure.message,
      ),
    };
  }

  Future<void> setTip(int index, {int? customCents}) async {
    state = state.copyWith(
      tipIndex: index,
      customTipCents: () => index == otherTipIndex ? customCents : null,
    );
    await refresh();
  }

  /// Name from the signed-in profile, for prefilling.
  String defaultName() {
    final meta = ref.read(currentUserProvider)?.userMetadata;
    return (meta?['full_name'] ?? meta?['name'] ?? '') as String;
  }

  String? validate(CheckoutDetails d, FulfillmentMode mode) {
    if (d.name.trim().isEmpty) {
      return 'Add your name so the restaurant knows '
          "who it's for.";
    }
    if (d.phone.trim().isNotEmpty && toE164(d.phone) == null) {
      return 'Enter a 10-digit US phone number.';
    }
    if (mode == FulfillmentMode.curbside && d.vehicle.trim().isEmpty) {
      return 'Tell us about your car so we can bring your order out.';
    }
    return null;
  }

  void _trackPurchase(QuoteRequest request, String orderId) {
    final analytics = ref.read(analyticsProvider)
      ..track(AnalyticsEvent.purchase, {
        'order_id': orderId,
        'restaurant_id': request.cart.restaurantId,
        'mode': request.cart.mode.name,
        'value_cents': state.quote?.totalCents,
        'currency': 'USD',
      });
    if (request.cart.rewardId case final reward?) {
      analytics.track(AnalyticsEvent.rewardRedeemed, {
        'reward_id': reward,
        'order_id': orderId,
        'restaurant_id': request.cart.restaurantId,
      });
    }
  }

  Future<PlaceResult> place(CheckoutDetails d) async {
    final request = _request();
    final token = state.token;
    if (request == null || token == null || state.placing) {
      return const PlaceProblem('Please wait for your total to update.');
    }
    final invalid = validate(d, request.cart.mode);
    if (invalid != null) return PlaceProblem(invalid);

    state = state.copyWith(placing: true);
    try {
      final res = await ref
          .read(checkoutRepositoryProvider)
          .placeOrder(
            PlaceOrderRequest(
              quote: request,
              quoteToken: token,
              idempotencyKey: state.idempotencyKey,
              customerName: d.name.trim(),
              customerPhone: d.phone.trim().isEmpty ? null : toE164(d.phone),
              instructions: d.instructions,
              curbsideVehicle: request.cart.mode == FulfillmentMode.curbside
                  ? d.vehicle.trim()
                  : null,
              curbsideColor: d.color.trim().isEmpty ? null : d.color.trim(),
            ),
          );
      switch (res) {
        case Err(:final failure):
          return PlaceProblem(failure.message);
        case Ok(
          value: PriceChanged(
            :final quote,
            :final token,
            :final previousTotalCents,
          ),
        ):
          state = state.copyWith(quote: quote, token: () => token);
          return NeedsReview(
            previousTotalCents: previousTotalCents,
            newTotalCents: quote.totalCents,
          );
        case Ok(value: OrderBlocked(:final quote)):
          state = state.copyWith(quote: quote, token: () => null);
          return PlaceProblem(
            quote.blockers.firstOrNull?.message ??
                "This order can't be placed right now.",
          );
        case Ok(
          value: OrderCreated(:final orderId, :final shortCode, :final payment),
        ):
          final paid = await ref.read(paymentGatewayProvider).pay(payment);
          switch (paid) {
            case PaymentSucceeded():
              _trackPurchase(request, orderId);
              ref.read(cartControllerProvider.notifier).clear();
              state = state.copyWith(idempotencyKey: _uuid.v4());
              return Placed(orderId: orderId, shortCode: shortCode);
            case PaymentCancelled():
              return const PaymentDismissed();
            case PaymentFailed(:final message):
              return PlaceProblem(message);
          }
      }
    } finally {
      if (ref.mounted) state = state.copyWith(placing: false);
    }
  }
}

final NotifierProvider<CheckoutController, CheckoutState>
checkoutControllerProvider =
    NotifierProvider.autoDispose<CheckoutController, CheckoutState>(
      CheckoutController.new,
    );
