/// Runtime environment of the app, chosen by the env file passed with
/// `--dart-define-from-file=env/<env>.json`.
enum AppEnv {
  dev,
  staging,
  prod;

  /// Parses an `APP_ENV` value. Unknown or empty values fall back to [dev].
  static AppEnv parse(String value) => AppEnv.values.firstWhere(
    (e) => e.name == value.trim().toLowerCase(),
    orElse: () => AppEnv.dev,
  );
}

/// Public, client-safe configuration read from compile-time defines.
///
/// Only publishable values belong here. Secrets (Stripe secret key, Toast
/// credentials, DB password) live in Supabase Edge Function secrets only.
class AppConfig {
  const new({
    required this.env,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    required this.stripePublishableKey,
    required this.googleMapsApiKey,
    required this.sentryDsn,
    required this.posthogKey,
  });

  /// Reads every key listed in `env/example.json`.
  factory fromEnvironment() => AppConfig(
    env: AppEnv.parse(const String.fromEnvironment('APP_ENV')),
    supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
    supabasePublishableKey: const String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
    ),
    stripePublishableKey: const String.fromEnvironment(
      'STRIPE_PUBLISHABLE_KEY',
    ),
    googleMapsApiKey: const String.fromEnvironment('GOOGLE_MAPS_API_KEY'),
    sentryDsn: const String.fromEnvironment('SENTRY_DSN'),
    posthogKey: const String.fromEnvironment('POSTHOG_KEY'),
  );

  final AppEnv env;
  final String supabaseUrl;
  final String supabasePublishableKey;
  final String stripePublishableKey;
  final String googleMapsApiKey;
  final String sentryDsn;
  final String posthogKey;

  bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  bool get hasSentry => sentryDsn.isNotEmpty;

  bool get isProd => env == AppEnv.prod;
}
