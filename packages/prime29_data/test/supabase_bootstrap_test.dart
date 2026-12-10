import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

void main() {
  test('initSupabase skips init when url or key is missing', () async {
    const config = AppConfig(
      env: AppEnv.dev,
      supabaseUrl: '',
      supabasePublishableKey: '',
      stripePublishableKey: '',
      googleMapsApiKey: '',
      sentryDsn: '',
      posthogKey: '',
    );
    expect(await initSupabase(config), isFalse);
  });
}
