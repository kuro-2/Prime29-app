import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/repositories/places_client.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A tip choice: a percentage of the pre-discount subtotal or a custom amount.
class TipChoice {
  const new percent(int this.percentBps) : customCents = null;
  const new custom(int this.customCents) : percentBps = null;
  const new none() : percentBps = 0, customCents = null;

  final int? percentBps;
  final int? customCents;

  Map<String, Object?> toJson() => {
    'percent_bps': ?percentBps,
    'custom_cents': ?customCents,
  };
}

/// Everything the server needs to price a cart.
class QuoteRequest {
  const new({required this.cart, this.address, this.tip});

  final Cart cart;
  final ResolvedAddress? address;
  final TipChoice? tip;

  Map<String, Object?> toJson() => {
    'location_id': cart.locationId,
    'mode': cart.mode.name,
    if (cart.mode == FulfillmentMode.delivery && address != null)
      'address': {
        'line1': address!.line1,
        if (address!.line2 != null && address!.line2!.isNotEmpty)
          'line2': address!.line2,
        'city': address!.city,
        'state': address!.state,
        'zip': address!.zip,
        'lat': address!.lat,
        'lng': address!.lng,
      },
    if (cart.scheduledFor != null)
      'scheduled_for': cart.scheduledFor!.toUtc().toIso8601String(),
    'lines': [
      for (final l in cart.lines.where((l) => !l.unavailable))
        {
          'item_id': l.itemId,
          'quantity': l.quantity,
          if (l.notes != null && l.notes!.trim().isNotEmpty) 'notes': l.notes,
          'modifiers': [
            for (final m in l.modifiers)
              {'modifier_id': m.modifierId, 'placement': m.placement.name},
          ],
        },
    ],
    if (cart.promoCode != null && cart.promoCode!.isNotEmpty)
      'promo_code': cart.promoCode,
    'reward_id': ?cart.rewardId,
    if (tip != null) 'tip': tip!.toJson(),
  };
}

/// Something that stops checkout (closed, out of zone, sold out…).
class QuoteBlocker {
  const new({required this.code, required this.message, this.line});

  factory fromJson(Map<String, dynamic> j) => QuoteBlocker(
    code: j['code'] as String,
    message: j['message'] as String,
    line: j['line'] as int?,
  );

  final String code;
  final String message;
  final int? line;
}

class QuoteLine {
  const new({
    required this.itemId,
    required this.name,
    required this.quantity,
    required this.unitPriceCents,
    required this.lineTotalCents,
    required this.modifierSummary,
  });

  factory fromJson(Map<String, dynamic> j) => QuoteLine(
    itemId: j['item_id'] as String,
    name: j['name'] as String,
    quantity: j['quantity'] as int,
    unitPriceCents: j['unit_price_cents'] as int,
    lineTotalCents: j['line_total_cents'] as int,
    modifierSummary: [
      for (final m in (j['modifiers'] as List).cast<Map<String, dynamic>>())
        switch (m['placement']) {
          'left' => 'Left half: ${m['name']}',
          'right' => 'Right half: ${m['name']}',
          _ => m['name'] as String,
        },
    ].join(', '),
  );

  final String itemId;
  final String name;
  final int quantity;
  final int unitPriceCents;
  final int lineTotalCents;
  final String modifierSummary;
}

/// The server's authoritative price for a cart.
class Quote {
  const new({
    required this.lines,
    required this.blockers,
    required this.notices,
    required this.subtotalCents,
    required this.discountCents,
    required this.promoDiscountCents,
    required this.rewardDiscountCents,
    required this.deliveryFeeCents,
    required this.serviceFeeCents,
    required this.smallOrderFeeCents,
    required this.otherFeesCents,
    required this.taxCents,
    required this.tipCents,
    required this.totalCents,
    required this.tipBaseCents,
    required this.tippingAllowed,
    required this.pointsToEarn,
    required this.etaMin,
    required this.etaMax,
    required this.promisedAt,
    required this.taxIsEstimate,
    this.promotionName,
    this.rewardName,
  });

  factory fromJson(Map<String, dynamic> j) => Quote(
    lines: [
      for (final l in (j['lines'] as List).cast<Map<String, dynamic>>())
        QuoteLine.fromJson(l),
    ],
    blockers: [
      for (final b in (j['blockers'] as List).cast<Map<String, dynamic>>())
        QuoteBlocker.fromJson(b),
    ],
    notices: (j['notices'] as List).cast<String>(),
    subtotalCents: j['subtotal_cents'] as int,
    discountCents: j['discount_cents'] as int,
    promoDiscountCents: j['promo_discount_cents'] as int,
    rewardDiscountCents: j['reward_discount_cents'] as int,
    deliveryFeeCents: j['delivery_fee_cents'] as int,
    serviceFeeCents: j['service_fee_cents'] as int,
    smallOrderFeeCents: j['small_order_fee_cents'] as int,
    otherFeesCents: j['other_fees_cents'] as int,
    taxCents: j['tax_cents'] as int,
    tipCents: j['tip_cents'] as int,
    totalCents: j['total_cents'] as int,
    tipBaseCents: j['tip_base_cents'] as int,
    tippingAllowed: j['tipping_allowed'] as bool,
    pointsToEarn: j['points_to_earn'] as int,
    etaMin: (j['eta'] as Map)['min'] as int,
    etaMax: (j['eta'] as Map)['max'] as int,
    promisedAt: DateTime.parse(j['promised_at'] as String).toLocal(),
    taxIsEstimate: j['tax_source'] == 'estimate',
    promotionName: (j['promotion'] as Map?)?['name'] as String?,
    rewardName: (j['reward'] as Map?)?['name'] as String?,
  );

  final List<QuoteLine> lines;
  final List<QuoteBlocker> blockers;
  final List<String> notices;
  final int subtotalCents;
  final int discountCents;
  final int promoDiscountCents;
  final int rewardDiscountCents;
  final int deliveryFeeCents;
  final int serviceFeeCents;
  final int smallOrderFeeCents;
  final int otherFeesCents;
  final int taxCents;
  final int tipCents;
  final int totalCents;
  final int tipBaseCents;
  final bool tippingAllowed;
  final int pointsToEarn;
  final int etaMin;
  final int etaMax;
  final DateTime promisedAt;
  final bool taxIsEstimate;
  final String? promotionName;
  final String? rewardName;

  /// Service + small-order + packaging fees.
  int get feesCents => serviceFeeCents + otherFeesCents;
  bool get canPlace => blockers.isEmpty;
}

/// A quote plus the signed token that lets it be placed (null if blocked).
class QuoteResponse {
  const new(this.quote, this.token);
  final Quote quote;
  final String? token;
}

/// Stripe PaymentSheet parameters, or a simulated (dev) payment.
class PaymentParams {
  const new({
    this.clientSecret,
    this.customerId,
    this.customerSessionClientSecret,
    this.merchantDisplayName = 'Prime29',
    this.simulated = false,
    this.alreadyPaid = false,
  });

  factory fromJson(Map<String, dynamic> j) => PaymentParams(
    clientSecret: j['client_secret'] as String?,
    customerId: j['customer_id'] as String?,
    customerSessionClientSecret: j['customer_session_client_secret'] as String?,
    merchantDisplayName: j['merchant_display_name'] as String? ?? 'Prime29',
    simulated: j['simulated'] == true,
    alreadyPaid: j['already_paid'] == true,
  );

  final String? clientSecret;
  final String? customerId;
  final String? customerSessionClientSecret;
  final String merchantDisplayName;
  final bool simulated;
  final bool alreadyPaid;

  bool get needsPaymentSheet => !simulated && !alreadyPaid;
}

/// Outcome of placing an order.
sealed class PlaceOutcome {
  const new();
}

final class OrderCreated extends PlaceOutcome {
  const new({
    required this.orderId,
    required this.shortCode,
    required this.payment,
  });
  final String orderId;
  final String shortCode;
  final PaymentParams payment;
}

/// Prices moved since the guest saw them: show the diff, then re-confirm.
final class PriceChanged extends PlaceOutcome {
  const new({
    required this.quote,
    required this.token,
    this.previousTotalCents,
  });
  final Quote quote;
  final String token;
  final int? previousTotalCents;
}

/// Something now blocks the order (e.g. the store just closed).
final class OrderBlocked extends PlaceOutcome {
  const new(this.quote);
  final Quote quote;
}

/// Guest-facing details for placing an order.
class PlaceOrderRequest {
  const new({
    required this.quote,
    required this.quoteToken,
    required this.idempotencyKey,
    required this.customerName,
    this.customerPhone,
    this.instructions,
    this.curbsideVehicle,
    this.curbsideColor,
  });

  final QuoteRequest quote;
  final String quoteToken;
  final String idempotencyKey;
  final String customerName;
  final String? customerPhone;
  final String? instructions;
  final String? curbsideVehicle;
  final String? curbsideColor;

  Map<String, Object?> toJson() => {
    'quote': quote.toJson(),
    'quote_token': quoteToken,
    'idempotency_key': idempotencyKey,
    'customer': {'name': customerName, 'phone': ?customerPhone},
    if (instructions != null && instructions!.trim().isNotEmpty)
      'instructions': instructions!.trim(),
    if (curbsideVehicle != null)
      'curbside': {'vehicle': curbsideVehicle, 'color': ?curbsideColor},
  };
}

/// Calls the `quote_order` / `place_order` Edge Functions — the only source
/// of real prices. The app never computes final totals itself.
class CheckoutRepository {
  new(this._client);

  final SupabaseClient _client;

  Future<Result<QuoteResponse>> quote(QuoteRequest request) => guard(() async {
    final res = await _invoke('quote_order', request.toJson());
    return QuoteResponse(
      Quote.fromJson(res['quote'] as Map<String, dynamic>),
      res['quote_token'] as String?,
    );
  });

  Future<Result<PlaceOutcome>> placeOrder(PlaceOrderRequest request) =>
      guard(() async {
        try {
          final res = await _invoke('place_order', request.toJson());
          return OrderCreated(
            orderId: res['order_id'] as String,
            shortCode: res['short_code'] as String,
            payment: PaymentParams.fromJson(
              res['payment'] as Map<String, dynamic>,
            ),
          );
        } on FunctionException catch (e) {
          final details = _errorDetails(e);
          final quote = details?['quote'] as Map<String, dynamic>?;
          if (e.status == 409 && quote != null) {
            return PriceChanged(
              quote: Quote.fromJson(quote),
              token: details!['quote_token'] as String,
              previousTotalCents: details['previous_total_cents'] as int?,
            );
          }
          if (e.status == 422 && quote != null) {
            return OrderBlocked(Quote.fromJson(quote));
          }
          rethrow;
        }
      });

  Future<Map<String, dynamic>> _invoke(
    String fn,
    Map<String, Object?> body,
  ) async {
    try {
      final res = await _client.functions.invoke(fn, body: body);
      return (res.data as Map).cast<String, dynamic>();
    } on FunctionException catch (e) {
      if (e.status >= 500 || e.status == 400 || e.status == 401) {
        final message =
            (_error(e)?['message'] as String?) ??
            'Something went wrong. Please try again.';
        if (e.status == 401) throw AuthFailure(message, cause: e);
        if (e.status == 400) throw ValidationFailure(message);
        throw UnknownFailure(cause: e);
      }
      rethrow;
    }
  }

  static Map<String, dynamic>? _error(FunctionException e) {
    final d = e.details;
    if (d is Map && d['error'] is Map) {
      return (d['error'] as Map).cast<String, dynamic>();
    }
    return null;
  }

  static Map<String, dynamic>? _errorDetails(FunctionException e) {
    final details = _error(e)?['details'];
    return details is Map ? details.cast<String, dynamic>() : null;
  }
}
