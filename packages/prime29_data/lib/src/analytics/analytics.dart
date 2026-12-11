import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

/// The product events we track (P10). Names match PostHog / GA4 e-commerce.
enum AnalyticsEvent {
  viewItem('view_item'),
  addToCart('add_to_cart'),
  beginCheckout('begin_checkout'),
  purchase('purchase'),
  rewardRedeemed('reward_redeemed');

  new(this.wire);

  final String wire;
}

/// Minimal PostHog client over the public capture API, so there is no
/// native SDK to configure. Without a key every call is a no-op.
///
/// Privacy: we only send the Supabase user id (after sign-in) or a random
/// per-install id, never names, emails, phone numbers or addresses.
class Analytics {
  new({
    required String apiKey,
    http.Client? client,
    this._host = 'https://us.i.posthog.com',
    String? anonymousId,
    Map<String, Object?> superProperties = const {},
  }) : _key = apiKey,
       _client = client ?? http.Client(),
       _anonymousId = anonymousId ?? _randomId(),
       _super = superProperties;

  final String _key;
  final http.Client _client;
  final String _host;
  final String _anonymousId;
  final Map<String, Object?> _super;
  String? _userId;

  bool get enabled => _key.isNotEmpty;

  String get distinctId => _userId ?? _anonymousId;

  /// Links later events to the signed-in user (by id only).
  void identify(String userId) {
    if (_userId == userId) return;
    final previous = distinctId;
    _userId = userId;
    _send(r'$identify', {r'$anon_distinct_id': previous});
  }

  /// On sign-out: back to the anonymous id.
  void reset() => _userId = null;

  void track(
    AnalyticsEvent event, [
    Map<String, Object?> properties = const {},
  ]) => _send(event.wire, properties);

  void _send(String event, Map<String, Object?> properties) {
    if (!enabled) return;
    final body = jsonEncode({
      'api_key': _key,
      'event': event,
      'distinct_id': distinctId,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'properties': {..._super, ...properties, r'$lib': 'prime29-dart'},
    });
    // Fire and forget: analytics must never slow down or break the app.
    unawaited(
      _client
          .post(
            Uri.parse('$_host/capture/'),
            headers: const {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 10))
          .then<void>((_) {}, onError: (Object _) {}),
    );
  }

  static String _randomId() {
    final r = Random.secure();
    return List.generate(
      16,
      (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
