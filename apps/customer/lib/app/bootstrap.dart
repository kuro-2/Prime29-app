import 'package:customer/app/providers.dart';
import 'package:customer/features/checkout/application/payment_gateway.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads config from `--dart-define-from-file`, starts Supabase and Sentry
/// (each only when configured) and runs the app inside a [ProviderScope].
Future<void> bootstrap(Widget Function() builder) async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  await initSupabase(config);
  await initStripe(config);
  final prefs = await SharedPreferences.getInstance();

  Widget root() => ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      prefsProvider.overrideWithValue(prefs),
      analyticsProvider.overrideWithValue(
        Analytics(
          apiKey: config.posthogKey,
          superProperties: {
            'app': 'customer',
            'env': config.env.name,
            'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
          },
        ),
      ),
    ],
    child: builder(),
  );

  if (!config.hasSentry) {
    runApp(root());
    return;
  }

  await SentryFlutter.init((options) {
    options
      ..dsn = config.sentryDsn
      ..environment = config.env.name
      ..tracesSampleRate = config.isProd ? 0.2 : 1.0
      ..sendDefaultPii = false;
  }, appRunner: () => runApp(SentryWidget(child: root())));
}

/// App-wide config. Overridden in [bootstrap]; tests can override it too.
final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);
