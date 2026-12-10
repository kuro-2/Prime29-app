import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';

void main() {
  group('AppEnv.parse', () {
    test('parses known values case-insensitively', () {
      expect(AppEnv.parse('dev'), AppEnv.dev);
      expect(AppEnv.parse('Staging'), AppEnv.staging);
      expect(AppEnv.parse(' PROD '), AppEnv.prod);
    });

    test('falls back to dev for unknown or empty values', () {
      expect(AppEnv.parse(''), AppEnv.dev);
      expect(AppEnv.parse('qa'), AppEnv.dev);
    });
  });

  group('AppConfig', () {
    AppConfig build({String url = '', String key = '', String dsn = ''}) =>
        AppConfig(
          env: AppEnv.dev,
          supabaseUrl: url,
          supabasePublishableKey: key,
          stripePublishableKey: '',
          googleMapsApiKey: '',
          sentryDsn: dsn,
          posthogKey: '',
        );

    test('hasSupabase needs both url and key', () {
      expect(build().hasSupabase, isFalse);
      expect(build(url: 'https://x.supabase.co').hasSupabase, isFalse);
      expect(build(url: 'https://x.supabase.co', key: 'k').hasSupabase, isTrue);
    });

    test('hasSentry is false without a DSN', () {
      expect(build().hasSentry, isFalse);
      expect(build(dsn: 'https://a@b/1').hasSentry, isTrue);
    });

    test('fromEnvironment defaults to dev with no defines', () {
      expect(AppConfig.fromEnvironment().env, AppEnv.dev);
    });
  });
}
