import 'package:customer/app/bootstrap.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

/// Result of presenting the payment UI.
sealed class PaymentResult {
  const new();
}

final class PaymentSucceeded extends PaymentResult {
  const new();
}

final class PaymentCancelled extends PaymentResult {
  const new();
}

final class PaymentFailed extends PaymentResult {
  const new(this.message);
  final String message;
}

/// Collects payment for an order. Stripe in the app, a fake in tests.
abstract interface class PaymentGateway {
  Future<PaymentResult> pay(PaymentParams params);
}

/// Stripe PaymentSheet with Apple Pay / Google Pay first.
class StripePaymentGateway implements PaymentGateway {
  const new(this.config);

  final AppConfig config;

  @override
  Future<PaymentResult> pay(PaymentParams params) async {
    if (!params.needsPaymentSheet) return const PaymentSucceeded();
    if (config.stripePublishableKey.isEmpty) {
      return const PaymentFailed(
        "Payments aren't set up in this build. Please try again later.",
      );
    }
    try {
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: params.clientSecret,
          customerId: params.customerId,
          customerSessionClientSecret: params.customerSessionClientSecret,
          merchantDisplayName: params.merchantDisplayName,
          applePay: const PaymentSheetApplePay(merchantCountryCode: 'US'),
          googlePay: PaymentSheetGooglePay(
            merchantCountryCode: 'US',
            currencyCode: 'USD',
            testEnv: !config.isProd,
          ),
          returnURL: 'prime29://stripe-redirect',
        ),
      );
      await Stripe.instance.presentPaymentSheet();
      return const PaymentSucceeded();
    } on StripeException catch (e) {
      if (e.error.code == FailureCode.Canceled) return const PaymentCancelled();
      return PaymentFailed(
        e.error.localizedMessage ??
            "Your payment didn't go through. Try another card.",
      );
    } on Object {
      return const PaymentFailed(
        "Your payment didn't go through. Please try again.",
      );
    }
  }
}

/// Sets the publishable key once at startup (no-op when unconfigured).
Future<void> initStripe(AppConfig config) async {
  if (config.stripePublishableKey.isEmpty) return;
  Stripe.publishableKey = config.stripePublishableKey;
  Stripe.merchantIdentifier = 'merchant.com.prime29';
  Stripe.urlScheme = 'prime29';
  await Stripe.instance.applySettings();
}

final paymentGatewayProvider = Provider<PaymentGateway>(
  (ref) => StripePaymentGateway(ref.watch(appConfigProvider)),
);
